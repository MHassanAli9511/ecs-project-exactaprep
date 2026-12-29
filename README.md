# ExactaPrep

**Great recipes. Exact portions.**

ExactaPrep is a digital cookbook and meal prep companion with 54 halal-friendly recipes across nine cuisines. Search by title or ingredient, filter by cuisine or collection, and scale a recipe for 1–50 servings. Each recipe includes a photo, an ingredient checklist, cooking instructions and its available Meal Prep Guide notes.

## My Recipes

Open **My Recipes** and choose **Create recipe**. Use a positive decimal quantity for each ingredient, leave the unit blank for counts and write one instruction per line. Choose any relevant collections. Quick meals take up to 30 minutes in total. Save to open the recipe, adjust servings from 1 to 50, edit it or confirm deletion. Custom cards have a green **My recipe** cover and appear alongside the 54 read-only originals. Search matches names and ingredients. Scaling uses the saved quantities and rounds to three decimal places for display.

Custom recipes require JavaScript and localStorage. Each recipe belongs to the current site address (including port) and browser profile. Anyone sharing that profile can see it. Links require the same local data. Clearing site data or closing a private session can erase recipes. There is no backup or device sync. If a save fails, keep the form open while checking available space and site permissions.

## Favourites

Select the heart on any original or custom recipe card or detail view. A filled heart marks a favourite. Select it again to remove it. Open **Favourites** to search your saved recipes or narrow them by cuisine. Keyboard users can Tab to the heart and press Space or Enter. Favourites use the same browser storage as My Recipes. Editing a custom recipe keeps its favourite status and deleting it removes its heart entry.

## Stack and architecture

Python 3.12 and Flask load the bundled JSON catalogue and validate its recipe and image data when the app starts. Jinja renders the catalogue and recipe pages. CSS handles the responsive layout, and plain JavaScript manages custom servings and the ingredient checklist interface. Gunicorn runs the same Flask application factory in production. pytest verifies the application, catalogue data and API.

The browser sends search filters in the URL and requests scaled ingredients through a same-origin GET endpoint. Python uses exact fractions and formats quantities for display. The browser keeps serving and checklist selections on the open page. Each Gunicorn instance can serve the same requests from its own copy of the release, with no database, application credentials, session store or sticky routing.

| Path | Purpose |
|---|---|
| `app.py` | Flask factory, page routes, ingredient API and health endpoint. |
| `catalogue.py`, `portions.py` | Catalogue validation and filtering, plus exact ingredient scaling and formatting. |
| `data/recipes.json`, `data/image-credits.json` | Recipe data and image provenance. Both are validated at startup. |
| `templates/`, `static/` | Jinja templates, CSS, JavaScript and 54 local WebP photos. |
| `requirements.txt` | Runtime package pins. |
| `requirements-dev.txt`, `tests/` | Development package pins and pytest suite. |
| `PLAN.md`, `AGENTS.md`, `design/references/` | Project guidance and visual references. |

## Local development

Run from the project root on Linux or Ubuntu in WSL. Use Python 3.12 with pip and virtual environment support. If Ubuntu reports that `ensurepip` is missing, install the distro's `python3.12-venv` package before creating the environment.

```bash
python3.12 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements-dev.txt
python -m pip check
python -m pytest -q
python -m flask --app 'app:create_app()' run
```

Open `http://127.0.0.1:5000/`. The tests exercise catalogue validation, all recipe routes, image delivery, search, filtering, exact scaling and the health contract.

To review the browser flows independently:

1. Use **Explore Recipes** and confirm 54 unfiltered results. Search for `PeNnE` with **American** and **Meal prep** selected. Open Cajun Chicken Pasta, review its guide and use **Back to recipes** to confirm the filters are restored. Clear the filters and test a query with no matches.
2. Open `/recipes/lemon-and-herb-chickpea-salad`. Check an ingredient and use **Custom servings** to apply **6**. Chickpeas should change from **480 g** to **720 g**, cumin from **1/2 tsp** to **3/4 tsp**, and salt should still read **To taste**. The recipe default remains four. Check that **See scaling notes** takes you to the guide.
3. Copy and paste the ingredient list, then reset the portions. The list should contain all current quantities and notes. Reset should restore the default quantities while keeping the checkbox selected.
4. Use the keyboard to open and tab through the dialog, then press Escape to dismiss it. Submit `2.5` to check validation. After loading the page, select **Offline** in the browser Network panel and apply a valid count. The displayed quantities should survive the failure and reset should still work.
5. Use a narrow browser viewport to check the recipe, dialog and catalogue. Visit `/recipes/unknown-recipe` for the branded 404.

### Custom recipe browser tests

From the project root with the virtual environment active, run `python tests/browser_check.py` and open `http://127.0.0.1:5147/check` in a fresh private browser window. The page expects an empty test collection and reports PASS after creating, scaling, editing, searching for and deleting a test recipe. It also checks validation, storage errors, literal HTML text, focus, layout widths, mixed favourites, reloads and deletion cleanup. Stop the test server with Ctrl+C. Run `python -m pytest -q` for the Flask regression suite.

## API and health

| Request | Contract |
|---|---|
| `GET /api/recipes/<slug>/ingredients?servings=<count>` | `200` JSON with `servings`, `default_servings` and the ordered `ingredients` list. Each ingredient has its `index`, `name`, exact `quantity` as a numerator and denominator, `display_amount`, `unit` and `note`. Unmeasured ingredients use null for both amounts. |
| Invalid or missing serving count | `400` JSON error with code `invalid_servings`. Supply one integer from 1 to 50. |
| Unknown recipe slug in the API | `404` JSON error with code `recipe_not_found`. |
| `GET /health` | `200`, `Content-Type: application/json`, and the exact response body `{"status":"ok"}`. The factory validates the catalogue before serving requests. |

```bash
curl -i 'http://127.0.0.1:5000/api/recipes/lemon-and-herb-chickpea-salad/ingredients?servings=6'
curl -i 'http://127.0.0.1:5000/api/recipes/lemon-and-herb-chickpea-salad/ingredients?servings=51'
curl -i 'http://127.0.0.1:5000/api/recipes/unknown-recipe/ingredients?servings=6'
curl -i 'http://127.0.0.1:5000/health'
```

## Production startup

Use a fresh Linux Python 3.12 environment with only `requirements.txt` installed. The tested runtime pins are Flask 3.1.3, Gunicorn 27.0.1, Jinja2 3.1.6, Werkzeug 3.1.9, MarkupSafe 3.0.4, Click 8.5.1, Blinker 1.9.0 and itsdangerous 2.2.0.

```bash
runtime_dir=$(mktemp -d)
python3.12 -m venv "$runtime_dir/venv"
source "$runtime_dir/venv/bin/activate"
python -m pip install -r requirements.txt
python -m pip check

FLASK_DEBUG=0 PYTHONDONTWRITEBYTECODE=1 python -m gunicorn \
  --bind 0.0.0.0:8000 \
  --workers 1 --worker-class sync \
  --access-logfile - --error-logfile - \
  --worker-tmp-dir /tmp --no-control-socket \
  'app:create_app()'
```

From another terminal, check the catalogue, a representative recipe, the API and the exact health response:

```bash
curl -fsS -o /dev/null 'http://127.0.0.1:8000/'
curl -fsS -o /dev/null 'http://127.0.0.1:8000/recipes/cajun-chicken-pasta'
curl -fsS 'http://127.0.0.1:8000/api/recipes/cajun-chicken-pasta/ingredients?servings=6'
curl -i 'http://127.0.0.1:8000/health'
```

`0.0.0.0` binds to all IPv4 interfaces. Use `127.0.0.1` for a loopback-only local run. Run from the directory containing `app.py` so Gunicorn can import it. The application locates its data and templates relative to that file.

Gunicorn access logs go to stdout. Gunicorn and Flask application logs go to stderr in the tested configuration. Keep the process in the foreground so the container runtime can collect both streams for future ECS logging. The default access log can include catalogue search terms in request URLs. Consider path-only access logging if the deployment should omit those terms. See [Gunicorn settings](https://gunicorn.org/reference/settings/).

### Runtime inventory for containerisation

- Use Linux and Python 3.12. Install the runtime pins from `requirements.txt`. If copying a virtual environment from a build stage, keep its absolute path and use compatible Python, architecture and system libraries in both stages.
- Copy `app.py`, `catalogue.py`, `portions.py`, both JSON files in `data/`, all files in `templates/`, and the CSS, JavaScript and recipe photos under `static/`. Keep the directory layout intact. The image provenance file is required for catalogue validation.
- Run as an unprivileged user. The application tree needs read access. Gunicorn needs a writable temporary directory for worker heartbeat files. The example uses `/tmp` and disables the optional control socket, so it does not depend on a login user's runtime directory.
- Keep `requirements-dev.txt`, `tests/`, design references, local virtual environments, caches and Git metadata outside the runtime image. Photo optimisation tools and audit tools are only needed for verification work.
- Match the container listener, task port and target group port. Use `GET /health` for health checks. Run the same application build and catalogue on each instance behind the load balancer. Each instance can handle the next page or API request independently.
- The one-worker configuration is the measured local baseline. Choose worker count and task CPU and memory using deployment measurements under your expected traffic. Direct clipboard access requires a secure browser context. The app offers manual copying when clipboard access is unavailable.

## Phase 5 verification record

Verified in Ubuntu under WSL with Python 3.12.3 and Gunicorn 27.0.1. Separate fresh environments installed the runtime and development pins. Both passed `pip check`. The full suite passed **64 tests**. This WSL installation lacked bundled `ensurepip`, so the verification environments used the PyPA pip zipapp to install the same pins.

| Check | Result |
|---|---|
| Recipe routes, guides and photos | All 54 pages and their matching WebP files were served by Gunicorn. Optional guide sections matched the data, and Edge decoded all 54 photos. |
| Catalogue and portion flows | All nine cuisine and six collection filters were checked against the data. Search, navigation, API boundaries and errors, exact scaling, clipboard and fallback, checklist, offline reset and malformed or stale responses passed. |
| Browser and accessibility | Edge passed at 1440, 768, 390 and 320 px. Keyboard focus, Escape dismissal, visible modal bounds and the live status role were checked. |
| Runtime and logging | Two independent Gunicorn instances returned byte-identical catalogue, recipe, API and health responses without a session cookie. The application ran as UID 1000 from a read-only application tree. The exact startup command ran on port 8000 with debug and reload disabled. An isolated Flask log probe confirmed stdout for access logs and stderr for application logs. |
| Secret scan | Gitleaks 8.30.1 reported zero findings on the 81-file tracked snapshot and the five commits reachable through local Git refs. |
| Dependency vulnerabilities | pip-audit 2.10.1 reported zero known vulnerabilities and zero skipped packages for eight runtime pins and five development-only pins through both PyPI and OSV. No dependency remediation was identified by those feeds. |

The application review checked input bounds, allowlisted filters, recipe lookup, Jinja escaping, same-origin API calls, safe text updates and the absence of request-controlled file paths. No application vulnerability was confirmed in that review. Query strings in default Gunicorn access logs remain a deployment privacy consideration.

To repeat the dependency audit with pip-audit installed in a separate environment, run each command and repeat with `-s osv` to check the second feed:

```bash
pip-audit --no-deps --disable-pip -s pypi -r requirements.txt
pip-audit --no-deps --disable-pip -s pypi -r requirements-dev.txt
gitleaks git --redact=100 --log-opts=--all .
snapshot_dir=$(mktemp -d)
git archive HEAD | tar -xf - -C "$snapshot_dir"
gitleaks dir --redact=100 "$snapshot_dir"
```

Run the snapshot scan from a clean checkout so HEAD represents the tracked tree. The two manifests were checked separately so the directly listed development-only pins and the runtime pins were both covered. These are point-in-time checks. Audit the actual base image and recheck Python advisories when building the image.

### Startup and memory observations

Two starts took **0.128 s** and **0.130 s** from spawning Gunicorn to the first exact healthy response, polling on local loopback at roughly 10 ms intervals. These timings cover an already installed environment and local startup.

Each instance used one synchronous worker. Linux `/proc/<pid>/smaps_rollup` was read for the primary instance's master and worker while the second instance was running. Measurements are aggregates for the primary instance only.

| Snapshot | Combined PSS | Combined RSS |
|---|---:|---:|
| After the first health request | 31.4 MiB | 54.2 MiB |
| After serial requests across the catalogue, pages, photos and API | 33.0 MiB | 55.6 MiB |

PSS allocates each process its share of shared memory pages. Summed RSS can count shared pages more than once. To inspect a running instance, run `pgrep -af gunicorn` to locate the master, use `pgrep -P <master-pid>` to find the worker, and run `awk '/^(Rss|Pss):/ {print}' /proc/<pid>/smaps_rollup` for each. These WSL snapshots are observations under light local traffic. Peak and deployment resource usage still need measurement.

### Known limitations

- Serving and checklist selections live on the current page. Small display approximations are labelled and the API retains the exact fractions. Cooking times and cookware should be reviewed separately when scaling.
- Browser verification used Edge and simulated viewport sizes. A physical mobile device and a screen-reader session remain unverified.
- Verification covered the Python packages and application behaviour. Container base image contents, container startup, ECS, load balancing, production TLS and capacity under load remain for the deployment stages.
- The catalogue is editorially reviewed. See the notes below for the food preparation and nutrition evidence used.

## Catalogue data and editorial sources

Each entry in `data/recipes.json` stores measured ingredients as an exact numerator and denominator, plus the original unit and any preparation note. Unmeasured amounts use a null quantity and a display note. Optional storage, reheating, scaling and prep-ahead fields appear in the Meal Prep Guide when present.

The recipe text has had an editorial review. The recipes have not been kitchen-tested. Meat and poultry entries specify halal-certified products. Check the notes for packaged foods whose ingredients or processing can vary.

Storage and reheating guidance uses the UK Food Standards Agency recommendations on cooling, refrigeration, freezing and reheating. Rice dishes use the separate rice guidance. Defrost frozen portions fully in the fridge before reheating, and follow an earlier use-by date where applicable.

- [Food Standards Agency guidance on chilling, freezing and defrosting](https://www.food.gov.uk/safety-hygiene/chilling)
- [Food Standards Agency guidance on cooking and reheating leftovers](https://www.food.gov.uk/safety-hygiene/cooking-your-food)
- [Food Standards Agency guidance on storing and reheating cooked rice](https://www.food.gov.uk/print/pdf/node/4286#page=2)

### High-protein collection

The editorial threshold is at least 20% of recipe energy from protein. The estimates below count only the chicken's protein, at 4 kcal per gram, and use rounded energy estimates and allowances for smaller ingredients. They apply to the recipes as written, without additional sides or toppings, and are not measured nutrition declarations.

| Recipe | Batch protein counted | Batch energy estimate with allowances | Estimated share from counted protein |
|---|---:|---|---:|
| Chicken Tikka Rice Bowls | 135 g | 720 kcal chicken + 843 rice + 119 yoghurt + 28 cucumber + 50 for aromatics and spices = 1,760 kcal | 30.7% |
| Lemongrass Chicken and Rice Noodle Bowls | 123.75 g | 660 kcal chicken + 874 noodles + 21 cucumber + 65 carrot + 135 oil + 60 for dressing and aromatics = 1,815 kcal | 27.3% |
| Smoky BBQ Chicken and Sweet Potato Bowls | 135 g | 720 kcal chicken + 566 sweet potato + 58 cabbage + 84 BBQ sauce + 180 oil + 30 for lime and seasoning = 1,638 kcal | 33.0% |

Protein and energy for raw skinless chicken breast use USDA SR28 entry 05062 (22.5 g and 120 kcal per 100 g). Dry rice noodles use USDA entry 20133 (364 kcal per 100 g). Other main energy values are based on CoFID 2021, including entries 11-857 (dry basmati), 12-184 (plain whole-milk yoghurt), 13-523 (cucumber), 13-463 (raw sweet potato), 13-509 (white cabbage), 17-705 (barbecue sauce) and 17-686 (vegetable oil).

- [Great Britain nutrition claims guidance](https://www.gov.uk/government/publications/nutrition-and-health-claims-guidance-to-compliance-with-regulation-ec-1924-2006-on-nutrition-and-health-claims-made-on-foods/nutrition-and-health-claims-guidance-to-compliance-with-regulation-ec-1924-2006)
- [CoFID 2021](https://www.gov.uk/government/publications/composition-of-foods-integrated-dataset-cofid)
- [USDA raw chicken breast](https://www.ars.usda.gov/ARSUserFiles/80400535/Data/SR/SR28/reports/sr28fg05.pdf#page=22) and [dry rice noodles](https://www.ars.usda.gov/ARSUserFiles/80400535/Data/SR/SR28/reports/sr28fg20.pdf#page=274)

### Recipe images

Original AI-generated recipe images are stored in `static/images/recipes/` as local 1200 × 900 WebPs. `data/image-credits.json` records the asset path, descriptive alt text, generation tool and date for each slug.
