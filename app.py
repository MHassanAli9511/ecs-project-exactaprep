import json
from pathlib import Path

from flask import Flask, render_template

APP_ROOT = Path(__file__).resolve().parent


def create_app() -> Flask:
    app = Flask(__name__, template_folder=str(APP_ROOT / "templates"))

    with (APP_ROOT / "data" / "recipes.json").open(encoding="utf-8") as catalogue:
        recipes = json.load(catalogue)

    @app.get("/")
    def catalogue_page():
        return render_template("catalogue.html", recipes=recipes)

    @app.get("/health")
    def health():
        return app.response_class('{"status":"ok"}', mimetype="application/json")

    return app
