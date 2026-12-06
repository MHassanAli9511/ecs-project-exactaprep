from collections import Counter
from copy import deepcopy
import json

import pytest

from app import APP_ROOT, create_app
from catalogue import COLLECTION_TAGS, CUISINES, MEAL_PREP_FIELDS, validate_catalogue


@pytest.fixture(scope="module")
def catalogue():
    data_dir = APP_ROOT / "data"
    return (
        json.loads((data_dir / "recipes.json").read_text(encoding="utf-8")),
        json.loads((data_dir / "image-credits.json").read_text(encoding="utf-8")),
    )


def test_catalogue_has_required_coverage(catalogue):
    recipes, credits = catalogue
    validate_catalogue(recipes, credits, APP_ROOT / "static")
    assert len(recipes) == 54
    assert Counter(recipe["cuisine"] for recipe in recipes) == dict.fromkeys(CUISINES, 6)
    assert {tag for recipe in recipes for tag in recipe["collection_tags"]} == COLLECTION_TAGS
    assert {field for recipe in recipes for field in MEAL_PREP_FIELDS if field in recipe} == set(MEAL_PREP_FIELDS)
    assert any(
        ingredient["quantity"] is None for recipe in recipes for ingredient in recipe["ingredients"]
    )
    assert any(
        ingredient["quantity"] and ingredient["quantity"]["denominator"] > 1
        for recipe in recipes for ingredient in recipe["ingredients"]
    )


def test_every_photo_is_served_as_local_webp(catalogue):
    recipes, credits = catalogue
    client = create_app().test_client()

    for recipe in recipes:
        image = recipe["image"]
        response = client.get(f'/static/{image["path"]}')
        assert response.status_code == 200, recipe["slug"]
        assert response.mimetype == "image/webp"
        assert response.data[:4] == b"RIFF"
        assert int.from_bytes(response.data[4:8], "little") == len(response.data) - 8, recipe["slug"]
        assert response.data[8:12] == b"WEBP"
        assert credits[recipe["slug"]]["origin"] == "AI-generated for ExactaPrep"


@pytest.mark.parametrize(
    ("change", "error"),
    [
        ({"slug": "../bad"}, "invalid slug"),
        ({"title": ""}, "missing title"),
        ({"default_servings": True}, "default servings"),
        ({"default_servings": 51}, "default servings"),
        ({"collection_tags": ["unknown"]}, "invalid collection tags"),
        ({"steps": []}, "instructions"),
        ({"image": {"path": "/remote.webp", "alt": "Food"}}, "local image"),
        ({"storage_notes": ""}, "storage_notes"),
        ({"reheating_notes": 1}, "reheating_notes"),
        ({"scaling_notes": None}, "scaling_notes"),
        ({"meal_prep_notes": ["Keep chilled"]}, "meal_prep_notes"),
    ],
)
def test_rejects_invalid_recipe_fields(catalogue, change, error):
    recipes, credits = catalogue
    updated = [{**recipes[0], **change}, *recipes[1:]]
    with pytest.raises(ValueError, match=error):
        validate_catalogue(updated, credits, APP_ROOT / "static")


@pytest.mark.parametrize("quantity", [0.5, {"numerator": 1, "denominator": 0}, {"numerator": True, "denominator": 1}])
def test_rejects_invalid_fraction(catalogue, quantity):
    recipes, credits = catalogue
    recipe = deepcopy(recipes[0])
    recipe["ingredients"][0]["quantity"] = quantity
    with pytest.raises(ValueError, match="positive integer fraction"):
        validate_catalogue([recipe, *recipes[1:]], credits, APP_ROOT / "static")


def test_rejects_duplicate_slug(catalogue):
    recipes, credits = catalogue
    with pytest.raises(ValueError, match="duplicate slug"):
        validate_catalogue([*recipes, recipes[0]], credits, APP_ROOT / "static")


def test_rejects_missing_credit(catalogue):
    recipes, credits = catalogue
    updated = {slug: credit for slug, credit in credits.items() if slug != recipes[0]["slug"]}
    with pytest.raises(ValueError, match="image provenance"):
        validate_catalogue(recipes, updated, APP_ROOT / "static")
