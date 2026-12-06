import json
import re
from pathlib import Path

CUISINES = (
    "Middle Eastern",
    "South Asian",
    "Southeast Asian",
    "North African",
    "Mediterranean",
    "Latin American",
    "Italian",
    "British",
    "American",
)
COLLECTION_TAGS = {
    "breakfast", "main-course", "dessert", "high-protein", "quick-meal", "meal-prep",
}
MEAL_PREP_FIELDS = (
    "storage_notes", "reheating_notes", "scaling_notes", "meal_prep_notes",
)
SLUG_PATTERN = re.compile(r"[a-z0-9]+(?:-[a-z0-9]+)*")


def load_catalogue(data_dir: Path, static_dir: Path) -> list[dict]:
    recipes = json.loads((data_dir / "recipes.json").read_text(encoding="utf-8"))
    credits = json.loads((data_dir / "image-credits.json").read_text(encoding="utf-8"))
    validate_catalogue(recipes, credits, static_dir)
    return recipes


def _has_text(value) -> bool:
    return isinstance(value, str) and bool(value.strip())


def _validate_ingredient(ingredient: dict, location: str) -> None:
    fields = {"name", "quantity", "unit", "note"}
    if not isinstance(ingredient, dict) or ingredient.keys() != fields:
        raise ValueError(f"{location}: expected ingredient fields {sorted(fields)}")
    if not _has_text(ingredient["name"]):
        raise ValueError(f"{location}: ingredient name is missing")
    for field in ("unit", "note"):
        if ingredient[field] is not None and not _has_text(ingredient[field]):
            raise ValueError(f"{location}: invalid ingredient {field}")

    quantity = ingredient["quantity"]
    if quantity is None:
        if ingredient["unit"] is not None or not _has_text(ingredient["note"]):
            raise ValueError(f"{location}: an unmeasured amount needs a note and no unit")
        return

    if (
        not isinstance(quantity, dict)
        or quantity.keys() != {"numerator", "denominator"}
        or any(type(value) is not int or value <= 0 for value in quantity.values())
    ):
        raise ValueError(f"{location}: quantity must be a positive integer fraction")


def _validate_recipe(recipe: dict, slug: str, credit, static_dir: Path) -> None:
    for field in ("title", "description"):
        if not _has_text(recipe.get(field)):
            raise ValueError(f"{slug}: missing {field}")
    if recipe.get("cuisine") not in CUISINES:
        raise ValueError(f"{slug}: invalid cuisine")
    if recipe.get("difficulty") not in ("easy", "medium", "hard"):
        raise ValueError(f"{slug}: invalid difficulty")
    for field in ("prep_minutes", "cook_minutes"):
        minutes = recipe.get(field)
        if type(minutes) is not int or minutes < 0:
            raise ValueError(f"{slug}: invalid {field}")
    servings = recipe.get("default_servings")
    if type(servings) is not int or not 1 <= servings <= 50:
        raise ValueError(f"{slug}: default servings must be a whole number from 1 to 50")

    tags = recipe.get("collection_tags")
    if (
        not isinstance(tags, list)
        or not tags
        or any(not isinstance(tag, str) or tag not in COLLECTION_TAGS for tag in tags)
        or len(set(tags)) != len(tags)
    ):
        raise ValueError(f"{slug}: invalid collection tags")
    if "quick-meal" in tags and recipe["prep_minutes"] + recipe["cook_minutes"] > 30:
        raise ValueError(f"{slug}: quick meals must take 30 minutes or less")

    ingredients = recipe.get("ingredients")
    if not isinstance(ingredients, list) or not ingredients:
        raise ValueError(f"{slug}: ingredients must be a non-empty list")
    for index, ingredient in enumerate(ingredients, start=1):
        _validate_ingredient(ingredient, f"{slug}, ingredient {index}")

    steps = recipe.get("steps")
    if not isinstance(steps, list) or not steps or not all(map(_has_text, steps)):
        raise ValueError(f"{slug}: steps must be a non-empty list of instructions")
    for field in MEAL_PREP_FIELDS:
        if field in recipe and not _has_text(recipe[field]):
            raise ValueError(f"{slug}: {field} must be non-empty text when provided")

    image = recipe.get("image")
    expected_path = f"images/recipes/{slug}.webp"
    if (
        not isinstance(image, dict)
        or image.get("path") != expected_path
        or not _has_text(image.get("alt"))
        or not (static_dir / expected_path).is_file()
    ):
        raise ValueError(f"{slug}: invalid or missing local image")

    if (
        not isinstance(credit, dict)
        or credit.get("path") != expected_path
        or credit.get("alt") != image["alt"]
        or not all(_has_text(credit.get(field)) for field in ("origin", "generator", "generated_on"))
    ):
        raise ValueError(f"{slug}: invalid or missing image provenance")


def validate_catalogue(recipes: list, credits: dict, static_dir: Path) -> None:
    if not isinstance(recipes, list) or not recipes or not isinstance(credits, dict):
        raise ValueError("Expected a non-empty recipe list and image provenance by slug")

    seen_slugs = set()
    for index, recipe in enumerate(recipes, start=1):
        slug = recipe.get("slug") if isinstance(recipe, dict) else None
        if not isinstance(slug, str) or not SLUG_PATTERN.fullmatch(slug):
            raise ValueError(f"Recipe {index}: invalid slug")
        if slug in seen_slugs:
            raise ValueError(f"{slug}: duplicate slug")
        _validate_recipe(recipe, slug, credits.get(slug), static_dir)
        seen_slugs.add(slug)

    if credits.keys() != seen_slugs:
        raise ValueError("Image provenance contains slugs outside the catalogue")

def filter_recipes(
    recipes: list[dict], q: str = "", cuisine: str = "", collection: str = "",
) -> list[dict]:
    query = q.casefold()
    return [
        recipe
        for recipe in recipes
        if (not cuisine or recipe["cuisine"] == cuisine)
        and (not collection or collection in recipe["collection_tags"])
        and (
            not query
            or query in recipe["title"].casefold()
            or any(query in ingredient["name"].casefold() for ingredient in recipe["ingredients"])
        )
    ]
