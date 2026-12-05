# ExactaPrep implementation plan

## Application identity

**Great recipes. Exact portions.**

ExactaPrep is a comprehensive digital cookbook. Its distinguishing feature is a meal prep portion calculator that automatically scales ingredient quantities for a chosen serving count.

## Architecture and ownership

Python and Flask load a bundled JSON recipe catalogue, render pages with Jinja and expose a same-origin API for ingredient scaling. CSS provides responsive layouts. Plain JavaScript requests scaled quantities from Flask and updates the ingredients without reloading the page. Gunicorn serves the app on Linux and pytest covers the Flask routes and scaling API. The app is stateless, ships with its recipe data and photographs, and is deployable as a single container.

The assistant will support application development and testing. The project owner will implement Docker, AWS ClickOps, Terraform and GitHub Actions, with guidance as requested. Local acceptance checks must pass before containerisation.

Establish `AGENTS.md` before application implementation. Incorporate the project owner's forthcoming design context before implementing the interface. This revision authorises planning only.

## Application development and testing

### 1. Local Flask application

Set up Flask, Jinja templates, JSON catalogue loading and pytest. Use the same Flask application for local development and Gunicorn.

**Acceptance criteria**

- Documented commands start the application locally, and the catalogue route renders with sample recipes.
- `GET /health` requires no login and returns HTTP 200 with content type `application/json` and body `{"status":"ok"}`.
- pytest covers catalogue rendering and the exact health status and payload.

### 2. Recipe catalogue and photography

Aim for 54 recipes across nine cuisines: Middle Eastern, South Asian, Southeast Asian, North African, Mediterranean, Latin American, Italian, British and American. Use collection tags to cover breakfasts, main courses, desserts, high-protein meals, quick meals and meal prep recipes.

Exclude pork, pork-derived ingredients and alcoholic ingredients, including cooking wine. Specify halal-certified meat and poultry. Flag packaged ingredients such as stocks, sauces and cheeses where formulations or sourcing vary.

Give each recipe a title, description, unique URL slug, cuisine, collection tags, preparation time, cooking time, difficulty, default serving count, photograph, structured ingredients and ordered instructions. Store ingredient names, quantities, units and preparation notes separately.

Use high-quality original or appropriately licensed food photographs. Prefer locally stored, optimised WebP files. Record the actual provenance of each image and the verified licence and attribution requirements for third-party assets. Use only assets with an established basis for use.

**Acceptance criteria**

- The catalogue targets 54 recipes, represents all nine cuisines and includes all six collection types.
- Every recipe has complete metadata, ingredients, instructions and a working photograph, and follows the halal-friendly standard.
- Every photograph has documented provenance and, where applicable, a verified licence with required attribution displayed.
- Catalogue tests catch missing required fields and duplicate slugs.

### 3. Cookbook interface, search and recipe pages

Create a premium, photo-led cookbook inspired by contemporary food and meal planning apps. Use bold modern sans-serif typography, rounded components, clean spacing, prominent food photography and a clear visual hierarchy. Keep the layout focused on browsing and cooking, with restrained navigation and content density. Refine the visual details using the forthcoming design context.

| Emerald Dark token | Colour |
|---|---|
| Main background | `#101211` |
| Card and secondary backgrounds | `#1C211E` |
| Primary emerald accent | `#32D583` |
| Primary text | `#F8FAF9` |
| Secondary text | `#A8B5AD` |
| Borders and dividers | `#303A34` |

**Homepage.** Use minimal ExactaPrep navigation and a large hero with the tagline, a short description, food photography and an **Explore Recipes** button. Follow it with prominent recipe search, **Explore by cuisine**, meal prep favourites and recipe collections with responsive cards.

**Recipe pages.** Show a large photograph, title, description, preparation time, cooking time and difficulty. Place the portion calculator and default serving count prominently near the ingredient checklist. Include **Custom servings**, **Copy ingredient list**, **Reset to default servings** and numbered cooking instructions.

**Acceptance criteria**

- The homepage includes the specified sections, uses the Emerald Dark palette and takes users to recipe browsing through **Explore Recipes**.
- Search matches recipe titles and ingredient names case-insensitively. Search and cuisine filters work together, can be cleared and show an empty state when no recipes match.
- Each recipe card opens its dedicated page with the specified content and controls. An unknown recipe slug returns HTTP 404.
- Desktop and mobile layouts keep content readable, controls usable and imagery prominent without unintended horizontal scrolling.

### 4. Portion calculator API and ingredient tools

Implement `GET /api/recipes/<slug>/ingredients?servings=<count>`. Flask validates that the count is a whole number from 1 to 50 inclusive, then returns the serving count and scaled ingredients as JSON. Calculate each numeric amount from **original quantity × desired servings ÷ default servings**. Keep the original units and round only for display.

**Custom servings** opens an accessible modal with a serving-count input and confirmation control. After valid confirmation, JavaScript requests the scaled list and updates the ingredients and serving count in place. Keep checklist selections during updates and reset. The copy button copies the full ingredient list at the currently displayed quantities, regardless of checklist selections.

**Acceptance criteria**

- The modal has an accessible name and labelled input, supports keyboard operation and Escape dismissal, keeps focus within the open modal, and returns focus to the trigger on close.
- Valid confirmation updates the serving count and quantities without a reload. Invalid input or a failed API request shows a clear error and preserves the last successful display.
- Repeated adjustments use the original quantities. For a four-serving recipe, 200 g of rice and 1 teaspoon of cumin become 300 g and 1½ teaspoons at six servings. Non-numeric amounts such as “to taste” and preparation and cooking times retain their wording.
- Users can check and uncheck ingredients. Checklist state survives scaling and reset while the recipe page remains open. Reset restores the default count and original quantities.
- **Copy ingredient list** copies the currently displayed quantities and provides feedback on success or failure.
- pytest verifies scaling up and down, fractional and non-numeric quantities, both range boundaries, HTTP 400 for missing or invalid counts and HTTP 404 for unknown recipes.

### 5. Local verification and handoff

Run pytest and desktop and mobile browser checks. Verify startup under Gunicorn on Linux or WSL and document the setup, run and test commands in the README.

**Acceptance criteria**

- pytest passes for catalogue validation, routes, search, cuisine filtering, the ingredient scaling API and the health response.
- Browser checks cover recipe navigation, combined search and filtering, modal keyboard interaction, input validation, scaling, checklist behaviour, copying and reset.
- Gunicorn serves the catalogue, ingredient scaling API and `/health` locally. The README identifies the runtime entry point and provides reproducible instructions for the containerisation handoff.

## DevOps stages implemented by the project owner

| Stage | Completion checkpoint |
|---|---|
| 1. Containerise locally | Use a multi-stage Dockerfile and `.dockerignore` to produce a small runtime image. Run Gunicorn as a non-root user, record the image size and verify the cookbook and `/health` from outside the container. |
| 2. Publish to Amazon ECR | Push the tested image with a version or commit SHA tag and reference that tag in the ECS task definition. |
| 3. Deploy manually in the AWS Console | Configure networking and security groups, deploy ECS Fargate behind an Application Load Balancer, and configure ACM and Route 53 for HTTPS on a custom domain. Verify the public cookbook, target health and HTTPS `/health` response. Capture deployment evidence before teardown. |
| 4. Destroy the manual deployment | Remove the manually provisioned deployment infrastructure in dependency order and verify teardown before recreating it with Terraform. Exclude shared resources such as an existing hosted zone or domain registration. Confirm whether ECR will be retained as a build dependency or recreated and repopulated. |
| 5. Recreate with modular Terraform | Create modules for networking, security, load balancing, ECS Fargate, and certificate and DNS configuration as appropriate. Restore HTTPS and verify the app and health endpoint on the custom domain. |
| 6. Automate with GitHub Actions | Use `workflow_dispatch` for manual runs and GitHub OIDC for temporary AWS credentials. Build and publish a versioned or commit-tagged image, deploy it through Terraform and fail the workflow if the post-deployment HTTPS health check returns anything other than HTTP 200 and `{"status":"ok"}`. |
| 7. Document the deployment | Extend the README with container commands, the manual deployment and teardown sequence, Terraform and workflow instructions, and an architecture diagram. Include evidence from both deployments, such as the image tag, ECS service and ALB target health, HTTPS health response and successful workflow run. |

## AWS decisions deferred until deployment

Confirm the AWS region, custom domain or subdomain, existing Route 53 hosted zone and ECR retention during the deployment stages.

## Implementation notes

- Add recipe guidance where scaling creates awkward quantities or calls for different cookware. Write cooking steps that still make sense when displayed ingredient quantities change.
- In the container, bind Gunicorn to all interfaces and align its port with the ECS task and target group. Use IP targets for Fargate, configure the ALB health check to use `/health`, and send task logs to CloudWatch.
- Pass the selected image tag into Terraform so later infrastructure updates preserve the intended ECS task definition revision.
- Review each phase against its acceptance criteria before moving to the next.
