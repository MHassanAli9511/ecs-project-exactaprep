(() => {
  const $ = selector => document.querySelector(selector);
  const prefix = "exactaprep.recipe.v1.";
  const dialog = $("#personal");
  const form = $("#personal-form");
  const rows = $("#rows");
  const scale = $("#scale");
  const recipes = new Map();

  const title = $("#personal-title");
  const error = $("#personal-error");
  let current = null;

  function text(value, limit) {
    return typeof value === "string" && value.trim() && value.length <= limit;
  }

  function integer(value, min, max) {
    return Number.isInteger(value) && value >= min && value <= max;
  }

  function valid(recipe) {
    const fields = form.elements;
    return text(recipe?.title, 120) && text(recipe.description, 1500)
      && text(recipe.steps, 8000)
      && Array.from(fields.cuisine.options).some(option => option.value === recipe.cuisine)
      && Array.from(fields.difficulty.options).some(option => option.value === recipe.difficulty)
      && integer(recipe.prep, 0, 1440) && integer(recipe.cook, 0, 1440)
      && integer(recipe.servings, 1, 50)
      && Array.isArray(recipe.tags)
      && recipe.tags.every(tag => Array.from(fields.tags).some(box => box.value === tag))
      && (!recipe.tags.includes("quick-meal") || recipe.prep + recipe.cook <= 30)
      && Array.isArray(recipe.ingredients) && recipe.ingredients.length > 0
      && recipe.ingredients.every(item => text(item?.name, 120)
        && typeof item.unit === "string" && item.unit.length <= 25
        && Number.isFinite(item.quantity) && item.quantity >= 0.001 && item.quantity <= 1000000);
  }

  function load() {
    const storage = localStorage;
    for (const key of Object.keys(storage)) {
      if (!key.startsWith(prefix)) continue;
      const id = key.slice(prefix.length);
      const raw = storage.getItem(key);
      try {
        const recipe = JSON.parse(raw);
        if (!/^[a-f0-9]{32}$/.test(id) || !valid(recipe)) throw new Error();
        recipes.set(id, {recipe, raw});
      } catch {
        $("#storage-error").textContent = "Some saved recipes could not be read. Their data was kept.";
      }
    }
  }

  function card(id, recipe) {
    const node = $("#personal-card").content.firstElementChild.cloneNode(true);
    node.querySelector(".card-cuisine").textContent = recipe.cuisine;
    const link = node.querySelector("a");
    link.textContent = recipe.title;
    link.href = "#mine-" + id;
    const facts = node.querySelectorAll("li");
    facts[0].textContent = (recipe.prep + recipe.cook) + " min";
    facts[1].textContent = recipe.difficulty;
    facts[2].textContent = recipe.servings + " servings";
    node.append(Favourites.button("mine." + id, recipe.title));
    return node;
  }

  function render() {
    const query = $("#recipe-search").defaultValue.toLowerCase();
    const cuisine = $("#cuisine-filter").value;
    const collection = $("#recipes").dataset.collection;
    const results = $("#recipes");
    let grid = results.querySelector(".recipe-grid");
    if (!grid) {
      grid = document.createElement("div");
      grid.className = "recipe-grid";
      results.append(grid);
    }
    if (collection === "favourites") {
      $("#recipes-title").textContent = "Favourites";
      grid.hidden = false;
      for (const node of grid.querySelectorAll("[data-recipe-slug]")) {
        if (!Favourites.has("original." + node.dataset.recipeSlug)) node.remove();
      }
    }
    const cards = [];
    for (const [id, {recipe}] of recipes) {
      if (cuisine && cuisine !== recipe.cuisine) continue;
      if (collection === "favourites") {
        if (!Favourites.has("mine." + id)) continue;
      } else if (collection && collection !== "mine" && !recipe.tags.includes(collection)) continue;
      const names = [recipe.title, ...recipe.ingredients.map(item => item.name)];
      if (names.some(name => name.toLowerCase().includes(query))) cards.push(card(id, recipe));
    }
    grid.prepend(...cards);
    const empty = results.querySelector(".empty-state");
    if (empty) {
      empty.hidden = grid.children.length > 0;
      if (collection === "mine" && !recipes.size) {
        empty.querySelector("h3").textContent = "No saved recipes yet";
        empty.querySelector("p").textContent = "Create your first recipe in this browser.";
      }
    }
    if (collection === "mine") $("#recipes-title").textContent = "My Recipes";
    const count = results.querySelector(".result-count");
    const total = Number(count.dataset.size) + recipes.size;
    const filtered = query || collection || cuisine;
    const noun = (filtered ? total : grid.children.length) === 1 ? " recipe" : " recipes";
    count.textContent = grid.children.length + (filtered ? " of " + total : "") + noun;
  }

  function list(selector, items) {
    $(selector).replaceChildren(...items.map(value => {
      const li = document.createElement("li");
      li.textContent = value;
      return li;
    }));
  }

  function updateAmounts() {
    if (!scale.validity.valid) {
      $("#amounts").replaceChildren();
      return;
    }
    const recipe = current.recipe;
    list("#amounts", recipe.ingredients.map(item => {
      const amount = item.quantity * scale.valueAsNumber / recipe.servings;
      const display = amount < 0.001 ? "<0.001" : Number(amount.toFixed(3));
      return [display, item.unit, item.name].filter(Boolean).join(" ");
    }));
  }

  function showDetails() {
    const id = location.hash.slice(6);
    const entry = recipes.get(id);
    if (!entry) {
      if (dialog.open) dialog.close();
      if (location.hash.startsWith("#mine-")) {
        $("#storage-error").textContent = "Recipe unavailable in this browser.";
      }
      return;
    }
    current = {id, ...entry};
    const {recipe} = current;
    form.hidden = true;
    $("#personal-details").hidden = false;
    $("#personal-details .heart")?.remove();
    $("#personal-details").prepend(Favourites.button("mine." + id, recipe.title));
    title.textContent = recipe.title;
    error.textContent = "";
    $("#facts").textContent = [recipe.cuisine, recipe.difficulty,
      recipe.prep + " min prep", recipe.cook + " min cooking"].join(" / ");
    $("#summary").textContent = recipe.description;
    scale.value = recipe.servings;
    updateAmounts();
    list("#method", recipe.steps.split(/\n/).filter(step => step.trim()));
    dialog.showModal();
    dialog.scrollTop = 0;
  }

  function addRow(item) {
    const row = $("#ingredient-row").content.firstElementChild.cloneNode(true);
    const [quantity, unit, name] = row.querySelectorAll("input");
    if (item) {
      quantity.value = item.quantity;
      unit.value = item.unit;
      name.value = item.name;
    }
    row.querySelector("button").onclick = () => {
      if (rows.childElementCount > 1) rows.removeChild(row);
      rows.querySelector("input").focus();
    };
    rows.append(row);
    return quantity;
  }

  function edit(recipe) {
    form.reset();
    rows.replaceChildren();
    if (recipe) {
      for (const key of ["title", "description", "cuisine", "difficulty", "prep", "cook", "servings", "steps"]) {
        form.elements[key].value = recipe[key];
      }
      for (const box of form.elements.tags) box.checked = recipe.tags.includes(box.value);
      recipe.ingredients.forEach(addRow);
    } else {
      current = null;
      addRow();
    }
    error.textContent = "";
    title.textContent = recipe ? "Edit recipe" : "Create recipe";
    $("#personal-details").hidden = true;
    form.hidden = false;
    dialog.showModal();
    form.elements.title.focus();
    dialog.scrollTop = 0;
  }

  function persist(recipe) {
    try {
      const id = current?.id || Array.from(crypto.getRandomValues(new Uint8Array(16)),
        byte => byte.toString(16).padStart(2, "0")).join("");
      const key = prefix + id;
      if (localStorage.getItem(key) !== (current?.raw ?? null)) {
        error.textContent = "This recipe changed in another tab. Reload before trying again.";
        return;
      }
      if (recipe) localStorage.setItem(key, JSON.stringify(recipe));
      else {
        Favourites.remove("mine." + id);
        localStorage.removeItem(key);
      }
      const url = new URL(location.href);
      if (recipe) url.search = "?collection=mine";
      url.hash = recipe ? "mine-" + id : "recipes";
      history.replaceState(null, "", url);
      location.reload();
    } catch {
      error.textContent = "Could not update this browser. Check site storage permissions and free space.";
    }
  }

  form.onsubmit = event => {
    event.preventDefault();
    const data = new FormData(form);
    const recipe = {
      title: data.get("title").trim(),
      description: data.get("description").trim(),
      steps: data.get("steps").trim(),
      prep: Number(data.get("prep")),
      cook: Number(data.get("cook")),
      servings: Number(data.get("servings")),
      cuisine: data.get("cuisine"),
      difficulty: data.get("difficulty"),
      tags: data.getAll("tags"),
      ingredients: Array.from(rows.children, row => {
        const [quantity, unit, name] = row.querySelectorAll("input");
        return {quantity: quantity.valueAsNumber, unit: unit.value.trim(), name: name.value.trim()};
      }),
    };
    if (!valid(recipe)) {
      error.textContent = recipe.tags.includes("quick-meal") && recipe.prep + recipe.cook > 30
        ? "Quick meals must take 30 minutes or less." : "Fill in all required text fields, including ingredient names.";
      dialog.scrollTop = 0;
      return;
    }
    persist(recipe);
  };

  $("#create-recipe").onclick = () => edit(null);
  $("#edit-personal").onclick = () => edit(current.recipe);
  $("#delete-personal").onclick = () => {
    if (confirm("Delete this recipe from this browser?")) persist(null);
  };
  $("#add-row").onclick = () => addRow().focus();
  $("#close-personal").onclick = () => dialog.close();
  dialog.onclose = () => {
    if (location.hash.startsWith("#mine-")) {
      history.replaceState(null, "", location.pathname + location.search + "#recipes");
      $("#recipes").scrollIntoView();
    }
  };
  scale.oninput = updateAmounts;
  window.addEventListener("hashchange", showDetails);
  try {
    load();
    $("#create-recipe").hidden = false;
  } catch {
    $("#storage-error").textContent = "Enable browser storage to use My Recipes.";
  }
  render();
  showDetails();
})();
