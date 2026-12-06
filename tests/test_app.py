from html.parser import HTMLParser
import json
import re
from urllib.parse import parse_qs, urlsplit

import pytest

from app import APP_ROOT, create_app, format_amount


@pytest.fixture
def client():
    return create_app().test_client()


def _result_slugs(page):
    results = page.split('<section id="recipes"', 1)[1]
    return set(re.findall(r'data-recipe-slug="([^"]+)"', results))


class Links(HTMLParser):
    def __init__(self, page):
        super().__init__()
        self.hrefs = []
        self.feed(page)

    def handle_starttag(self, tag, attrs):
        if tag == "a":
            self.hrefs.append(dict(attrs).get("href", ""))


def test_catalogue_renders_all_recipes_from_another_directory(tmp_path, monkeypatch):
    monkeypatch.chdir(tmp_path)
    response = create_app().test_client().get("/")

    assert response.status_code == 200
    assert response.mimetype == "text/html"
    html = response.get_data(as_text=True)
    assert "Great recipes." in html
    assert "Exact portions." in html
    assert "Explore by cuisine" in html
    assert "Meal prep favourites" in html
    assert "Recipe collections" in html
    assert "54 recipes" in html
    assert len(_result_slugs(html)) == 54
    assert {"lemon-and-herb-chickpea-salad", "ginger-and-sesame-tofu-rice-bowls"} <= _result_slugs(html)


@pytest.mark.parametrize(
    ("params", "expected"),
    [
        ({"q": "  fUdGe   BrOwNiEs "}, {"classic-fudge-brownies"}),
        ({"q": "PeNnE"}, {"cajun-chicken-pasta"}),
        ({"q": " PeNnE ", "cuisine": "American", "collection": "meal-prep"},
         {"cajun-chicken-pasta"}),
        ({"q": "penne", "cuisine": "British", "collection": "meal-prep"}, set()),
    ],
)
def test_search_matches_titles_and_ingredients_with_combined_filters(client, params, expected):
    response = client.get("/", query_string=params)
    assert response.status_code == 200
    assert _result_slugs(response.get_data(as_text=True)) == expected


def test_cuisine_and_collection_filter_and_clear_links(client):
    cuisine_html = client.get("/", query_string={"cuisine": "Italian"}).get_data(as_text=True)
    assert len(_result_slugs(cuisine_html)) == 6
    assert '<option value="Italian" selected>' in cuisine_html

    collection_html = client.get("/", query_string={"collection": "dessert"}).get_data(as_text=True)
    assert len(_result_slugs(collection_html)) == 9
    assert '<option value="dessert" selected>' in collection_html
    assert "Clear all filters" in collection_html
    assert "/#recipes" in Links(collection_html).hrefs

    invalid = client.get("/", query_string={"cuisine": "unknown", "collection": "unknown"})
    assert len(_result_slugs(invalid.get_data(as_text=True))) == 54


def test_empty_state_escapes_search_text_and_offers_reset(client):
    response = client.get("/", query_string={"q": "<script>impossible</script>"})
    html = response.get_data(as_text=True)
    assert "No recipes match" in html
    assert "Browse all recipes" in html
    assert "&lt;script&gt;impossible&lt;/script&gt;" in html
    assert "<script>impossible</script>" not in html


def test_recipe_back_link_preserves_valid_catalogue_state(client):
    state = {"q": "PeNnE", "cuisine": "American", "collection": "meal-prep"}
    filtered = client.get("/", query_string=state).get_data(as_text=True)
    card_link = next(href for href in Links(filtered).hrefs if href.startswith("/recipes/cajun"))
    path = urlsplit(card_link)
    assert parse_qs(path.query) == {key: [value] for key, value in state.items()}

    detail = client.get(card_link).get_data(as_text=True)
    back_link = next(href for href in Links(detail).hrefs if href.startswith("/?"))
    back = urlsplit(back_link)
    assert back.path == "/"
    assert back.fragment == "recipes"
    assert parse_qs(back.query) == parse_qs(path.query)


def test_all_recipe_slugs_have_dedicated_pages(client):
    recipes = json.loads((APP_ROOT / "data" / "recipes.json").read_text(encoding="utf-8"))
    for recipe in recipes:
        response = client.get(f'/recipes/{recipe["slug"]}')
        html = response.get_data(as_text=True)
        assert response.status_code == 200, recipe["slug"]
        assert f'<h1>{recipe["title"]}</h1>' in html
        assert recipe["image"]["path"] in html


def test_detail_has_recipe_metadata_instructions_and_meal_prep_guide(client):
    html = client.get("/recipes/cajun-chicken-pasta").get_data(as_text=True)
    for text in (
        "Preparation", "Cooking", "10 min", "20 min", "Easy", "Default servings",
        "600 g", "Chopped", "Verify halal suitability", "Cooking instructions",
        "Meal Prep Guide", "Storage", "Reheating", "Scaling", "Prep ahead",
    ):
        assert text in html
    assert '<ol class="cooking-steps"' in html
    assert 'type="checkbox"' not in html
    assert "Custom servings" not in html


def test_detail_preserves_fraction_and_unmeasured_note_and_omits_missing_guide_field(client):
    html = client.get("/recipes/lemon-and-herb-chickpea-salad").get_data(as_text=True)
    assert "1/2 tsp" in html
    assert "To taste" in html
    assert "<dt>Reheating</dt>" not in html
    assert format_amount({"numerator": 3, "denominator": 2}) == "1 1/2"
    assert format_amount({"numerator": 16, "denominator": 8}) == "2"


@pytest.mark.parametrize("path", ["/recipes/unknown-recipe", "/unknown-page"])
def test_unknown_page_has_branded_404_and_catalogue_link(client, path):
    response = client.get(path)
    assert response.status_code == 404
    assert "Page not found | ExactaPrep" in response.get_data(as_text=True)
    assert "/#recipes" in Links(response.get_data(as_text=True)).hrefs


def test_health_returns_exact_json_response(client):
    response = client.get("/health")

    assert response.status_code == 200
    assert response.headers["Content-Type"] == "application/json"
    assert response.get_data(as_text=True) == '{"status":"ok"}'
    assert response.get_json() == {"status": "ok"}
