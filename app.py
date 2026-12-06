from pathlib import Path

from flask import Flask, render_template

from catalogue import load_catalogue

APP_ROOT = Path(__file__).resolve().parent


def create_app() -> Flask:
    app = Flask(__name__, template_folder=str(APP_ROOT / "templates"))

    recipes = load_catalogue(APP_ROOT / "data", APP_ROOT / "static")

    @app.get("/")
    def catalogue_page():
        return render_template("catalogue.html", recipes=recipes)

    @app.get("/health")
    def health():
        return app.response_class('{"status":"ok"}', mimetype="application/json")

    return app
