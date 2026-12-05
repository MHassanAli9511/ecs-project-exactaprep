from app import create_app


def test_catalogue_renders_sample_recipes_from_another_directory(tmp_path, monkeypatch):
    monkeypatch.chdir(tmp_path)
    client = create_app().test_client()

    response = client.get("/")

    assert response.status_code == 200
    assert response.mimetype == "text/html"
    html = response.get_data(as_text=True)
    assert "<h2>Lemon and Herb Chickpea Salad</h2>" in html
    assert "<h2>Ginger and Sesame Tofu Rice Bowl</h2>" in html


def test_health_returns_exact_json_response():
    client = create_app().test_client()

    response = client.get("/health")

    assert response.status_code == 200
    assert response.headers["Content-Type"] == "application/json"
    assert response.get_data(as_text=True) == '{"status":"ok"}'
    assert response.get_json() == {"status": "ok"}
