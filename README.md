# ExactaPrep

**Great recipes. Exact portions.**

ExactaPrep is a digital cookbook and meal prep companion. The application serves 54 recipes across nine cuisines and a health endpoint.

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

Open `http://127.0.0.1:5000/` to see the catalogue. In a second terminal, check the health endpoint:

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

The tests use Flask's test client to check catalogue rendering, local WebP delivery and the exact health response. Catalogue validation tests also check the recipe schema and coverage. The catalogue test changes the working directory before creating the app to verify that data and templates are located relative to the application file.

## Verify the cookbook interface

- Open `http://127.0.0.1:5000/` and use **Explore Recipes**. The unfiltered catalogue contains 54 recipes.
- Search for `PeNnE` with **American** and **Meal prep** selected. Open Cajun Chicken Pasta and use **Back to recipes** to return with those selections. Use **Clear all filters** to restore the full catalogue.
- On Cajun Chicken Pasta, check the default servings, ingredient quantities, numbered instructions and all four Meal Prep Guide headings. On Lemon and Herb Chickpea Salad, check that ingredient fractions and unmeasured notes appear and that the guide omits reheating.
- Visit `/recipes/unknown-recipe` to check the HTTP 404 page. At a narrow viewport width, tab through the navigation, form and cards and check that content and focus indicators stay visible.

## Verify the portion calculator

1. Open `/recipes/lemon-and-herb-chickpea-salad`. The calculator starts at the recipe default of four servings. Check an ingredient, open **Custom servings**, and enter **6**. Choose **Apply servings**.
2. Check that chickpeas change from **480 g** to **720 g**, cumin from **1/2 tsp** to **3/4 tsp**, and salt still reads **To taste**. Check that the default remains four and the cooking times and Meal Prep Guide are still available.
3. Choose **Copy ingredient list**, then paste into a text editor to check the quantities and notes. Choose **Reset to default servings** to restore the initial counts and amounts. The ingredient checkbox should stay checked throughout.
4. Use the keyboard to open the dialog, tab through its controls and cancel with Escape. Submit an invalid value such as `2.5` and check the error. Switch the browser network panel to Offline while the page is open and try a valid count. The previous quantities should remain visible. Cancel and reset while offline to check that reset is local.

To inspect the exact API response and error responses from a second terminal:

```bash
curl -i 'http://127.0.0.1:5000/api/recipes/lemon-and-herb-chickpea-salad/ingredients?servings=6'
curl -i 'http://127.0.0.1:5000/api/recipes/lemon-and-herb-chickpea-salad/ingredients?servings=51'
curl -i 'http://127.0.0.1:5000/api/recipes/unknown-recipe/ingredients?servings=6'
```

Expect HTTP 200, 400 and 404 respectively. The 200 response preserves each exact fraction separately from the formatted display amount. A quantity with no numeric measure has a null quantity and display amount.

## Catalogue data and editorial sources

Each entry in `data/recipes.json` stores measured ingredients as an exact numerator and denominator, plus the original unit and any preparation note. Unmeasured amounts use a null quantity and a display note. Optional storage, reheating, scaling and prep-ahead fields are available for the future recipe pages.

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
