from fractions import Fraction
from pathlib import Path

from flask import Flask, abort, render_template, request, url_for

from catalogue import CUISINES, filter_recipes, load_catalogue

APP_ROOT = Path(__file__).resolve().parent
COLLECTIONS = {
    "breakfast": "Breakfasts",
    "main-course": "Main courses",
    "dessert": "Desserts",
    "high-protein": "High protein",
    "quick-meal": "Quick meals",
    "meal-prep": "Meal prep",
}
CUISINE_FEATURES = (
    ("Middle Eastern", "baked-falafel-with-tahini"),
    ("Italian", "spinach-and-ricotta-stuffed-shells"),
    ("South Asian", "chicken-tikka-rice-bowls"),
    ("Southeast Asian", "thai-basil-chicken"),
    ("North African", "moroccan-chicken-and-preserved-lemon-tagine"),
    ("Mediterranean", "greek-lemon-chicken-and-potatoes"),
    ("Latin American", "beef-burrito-bowls"),
    ("British", "beef-cottage-pie"),
    ("American", "cajun-chicken-pasta"),
)


def catalogue_params() -> dict[str, str]:
    query = " ".join(request.args.get("q", "")[:120].split())
    cuisine = request.args.get("cuisine", "")
    collection = request.args.get("collection", "")
    return {
        key: value
        for key, value in (
            ("q", query),
            ("cuisine", cuisine if cuisine in CUISINES else ""),
            ("collection", collection if collection in COLLECTIONS else ""),
        )
        if value
    }


def format_amount(quantity: dict | None) -> str:
    if quantity is None:
        return ""
    amount = Fraction(quantity["numerator"], quantity["denominator"])
    whole, remainder = divmod(amount.numerator, amount.denominator)
    if remainder == 0:
        return str(whole)
    fraction = f"{remainder}/{amount.denominator}"
    return f"{whole} {fraction}" if whole else fraction


def create_app() -> Flask:
    app = Flask(__name__, template_folder=str(APP_ROOT / "templates"))
    app.add_template_filter(format_amount, "ingredient_amount")

    recipes = load_catalogue(APP_ROOT / "data", APP_ROOT / "static")
    recipes_by_slug = {recipe["slug"]: recipe for recipe in recipes}
    hero_recipe = recipes_by_slug["chicken-shawarma-rice-bowls"]
    cuisine_features = [
        (cuisine, recipes_by_slug[slug]) for cuisine, slug in CUISINE_FEATURES
    ]
    favourites = [
        recipes_by_slug[slug] for slug in ("cajun-chicken-pasta", "beef-burrito-bowls")
    ]

    @app.get("/")
    def catalogue_page():
        params = catalogue_params()
        return render_template(
            "catalogue.html",
            recipes=filter_recipes(recipes, **params),
            catalogue_size=len(recipes),
            params=params,
            cuisines=CUISINES,
            collections=COLLECTIONS,
            hero_recipe=hero_recipe,
            cuisine_features=cuisine_features,
            favourites=favourites,
        )

    @app.get("/recipes/<slug>")
    def recipe_page(slug):
        recipe = recipes_by_slug.get(slug)
        if recipe is None:
            abort(404)
        return render_template(
            "recipe.html",
            recipe=recipe,
            catalogue_url=url_for("catalogue_page", _anchor="recipes", **catalogue_params()),
        )

    @app.errorhandler(404)
    def page_not_found(error):
        return render_template("404.html"), 404

    @app.get("/health")
    def health():
        return app.response_class('{"status":"ok"}', mimetype="application/json")

    return app
