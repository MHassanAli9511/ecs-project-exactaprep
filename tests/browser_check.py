"""Serve the browser checks on a dedicated local origin. Run from the project root."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from app import create_app

app = create_app()


@app.get("/check")
def check():
    return Path(__file__).with_name("personal.html").read_text(encoding="utf-8")


if __name__ == "__main__":
    app.run(port=5147)
