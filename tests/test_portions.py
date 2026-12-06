from fractions import Fraction
import json

import pytest

from app import APP_ROOT, create_app
from portions import display_ingredient_amount, format_amount


SALAD = "lemon-and-herb-chickpea-salad"
PASTA = "cajun-chicken-pasta"
COOKIES = "date-and-tahini-cookies"


@pytest.fixture(scope="module")
def client():
    return create_app().test_client()


@pytest.fixture(scope="module")
def recipes():
    data = json.loads((APP_ROOT / "data" / "recipes.json").read_text(encoding="utf-8"))
    return {recipe["slug"]: recipe for recipe in data}


def fetch_ingredients(client, slug, servings):
    return client.get(f"/api/recipes/{slug}/ingredients", query_string={"servings": servings})


def test_default_api_matches_initial_page(client, recipes):
    recipe = recipes[SALAD]
    response = fetch_ingredients(client, SALAD, recipe["default_servings"])
    page = client.get(f"/recipes/{SALAD}").get_data(as_text=True)

    assert response.status_code == 200
    assert response.mimetype == "application/json"
    assert response.json["servings"] == response.json["default_servings"] == 4
    for index, (original, actual) in enumerate(zip(recipe["ingredients"], response.json["ingredients"], strict=True)):
        assert actual == {
            **original,
            "index": index,
            "display_amount": display_ingredient_amount(original["quantity"], original["unit"]),
        }
        if actual["display_amount"]:
            assert f'id="ingredient-amount-{index}">{actual["display_amount"]}</span>' in page


@pytest.mark.parametrize("slug", [SALAD, PASTA, COOKIES])
def test_full_serving_range_for_representative_recipes(client, recipes, slug):
    recipe = recipes[slug]
    for servings in range(1, 51):
        response = fetch_ingredients(client, slug, servings)
        assert response.status_code == 200
        assert response.json["servings"] == servings
        assert response.json["default_servings"] == recipe["default_servings"]
        for index, (original, scaled) in enumerate(zip(recipe["ingredients"], response.json["ingredients"], strict=True)):
            assert scaled["index"] == index
            for field in ("name", "unit", "note"):
                assert scaled[field] == original[field]

            if original["quantity"] is None:
                assert scaled["quantity"] is None
                assert scaled["display_amount"] is None
            else:
                quantity = original["quantity"]
                expected = Fraction(quantity["numerator"] * servings, quantity["denominator"] * recipe["default_servings"])
                assert scaled["quantity"] == {
                    "numerator": expected.numerator,
                    "denominator": expected.denominator,
                }


def test_both_serving_boundaries_for_every_recipe(client, recipes):
    for slug, recipe in recipes.items():
        for count in (1, 50):
            response = fetch_ingredients(client, slug, count)
            assert response.status_code == 200, slug
            assert response.json["servings"] == count
            assert len(response.json["ingredients"]) == len(recipe["ingredients"])


def test_repeated_requests_have_no_drift_and_keep_unmeasured_amounts(client):
    initial, larger, smaller, larger_again, restored = [
        fetch_ingredients(client, SALAD, count).json for count in (4, 6, 3, 6, 4)
    ]
    assert initial == restored
    assert larger == larger_again
    assert larger["ingredients"][0]["display_amount"] == "720 g"
    assert larger["ingredients"][7]["quantity"] == {"numerator": 3, "denominator": 4}
    assert larger["ingredients"][7]["display_amount"] == "3/4 tsp"
    assert smaller["ingredients"][0]["display_amount"] == "360 g"
    assert smaller["ingredients"][7]["display_amount"] == "3/8 tsp"
    assert larger["ingredients"][8]["note"] == "To taste"
    assert larger["ingredients"][8]["quantity"] is None


@pytest.mark.parametrize(
    ("numerator", "denominator", "display"),
    [
        (3, 2, "1 1/2"),
        (16, 8, "2"),
        (3, 8, "3/8"),
        (3, 7, "≈0.43"),
        (201, 200, "≈1.01"),
        (15, 100, "0.15"),
        (299, 150, "≈1.99"),
        (499, 250, "≈2"),
        (1, 100, "0.01"),
        (1, 800, "<0.01"),
    ],
)
def test_quantity_display(numerator, denominator, display):
    assert format_amount({"numerator": numerator, "denominator": denominator}) == display


@pytest.mark.parametrize("query", [
    "", "?servings=", "?servings=0", "?servings=-2", "?servings=51",
    "?servings=2.0", "?servings=1.5", "?servings=1e1", "?servings=word",
    "?servings=2&servings=3", "?servings=02", "?servings=%2B2", "?servings=99999999",
    "?servings=%D9%A2", "?servings=%202",
])
def test_invalid_servings_return_json_400(client, query):
    response = client.get(f"/api/recipes/{SALAD}/ingredients{query}")
    assert response.status_code == 400
    assert response.mimetype == "application/json"
    assert response.json == {
        "error": {"code": "invalid_servings", "message": "Enter a whole number from 1 to 50."},
    }


def test_unknown_recipe_returns_json_404(client):
    response = fetch_ingredients(client, "missing-recipe", 3)
    assert response.status_code == 404
    assert response.mimetype == "application/json"
    assert response.json == {
        "error": {"code": "recipe_not_found", "message": "Recipe not found."},
    }
