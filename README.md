# ExactaPrep

**Great recipes. Exact portions.**

ExactaPrep is a digital cookbook and meal prep companion. The Phase 1 application serves a small sample catalogue and a health endpoint.

## Local setup

Run these commands from the project root in Ubuntu or WSL. Use Python 3.12 with virtual environment support. On Ubuntu, if creating the virtual environment reports that `ensurepip` is unavailable, install the `python3.12-venv` system package first.

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements-dev.txt
```

`requirements.txt` contains the runtime packages. `requirements-dev.txt` includes those packages and adds the test tools. Both files pin versions for Python 3.12 on Linux.

## Start the application

```bash
python -m flask --app 'app:create_app()' run
```

Open `http://127.0.0.1:5000/` to see the sample catalogue. In a second terminal, check the health endpoint:

```bash
curl -i http://127.0.0.1:5000/health
```

Expect HTTP 200, `Content-Type: application/json` and the body `{"status":"ok"}`.

To run the same application factory with Gunicorn from the activated environment:

```bash
gunicorn --bind 127.0.0.1:8000 'app:create_app()'
```

Open `http://127.0.0.1:8000/` and run `curl -i http://127.0.0.1:8000/health` to repeat the checks.

## Run the tests

With the virtual environment active, run from the project root:

```bash
python -m pytest -q
```

The tests use Flask's test client to check catalogue rendering and the exact health response. The catalogue test changes the working directory before creating the app to verify that data and templates are located relative to the application file.
