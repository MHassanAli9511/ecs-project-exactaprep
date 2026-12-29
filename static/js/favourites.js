const Favourites = (() => {
  const prefix = "exactaprep.favourite.v1.";

  function has(id) {
    try {
      return localStorage.getItem(prefix + id) === "1";
    } catch {
      return false;
    }
  }

  function remove(id) {
    localStorage.removeItem(prefix + id);
  }

  function refresh() {
    for (const heart of document.querySelectorAll(".heart")) {
      heart.setAttribute("aria-pressed", String(has(heart.dataset.id)));
    }
    if (document.querySelector("#recipes")?.dataset.collection !== "favourites") return;
    const grid = document.querySelector("#recipes .recipe-grid");
    for (const card of grid.children) {
      if (!has(card.querySelector(".heart").dataset.id)) card.remove();
    }
    document.querySelector("#recipes .empty-state").hidden = grid.childElementCount > 0;
    const count = document.querySelector(".result-count");
    count.textContent = count.textContent.replace(/^\d+/, String(grid.childElementCount));
  }

  function button(id, name) {
    const heart = document.createElement("button");
    heart.type = "button";
    heart.className = "heart";
    heart.dataset.id = id;
    heart.setAttribute("aria-label", "Favourite " + name);
    heart.setAttribute("aria-pressed", String(has(id)));
    heart.onclick = () => {
      try {
        if (id.startsWith("mine.") && !localStorage.getItem("exactaprep.recipe.v1." + id.slice(5))) {
          throw new Error("Missing recipe");
        }
        if (has(id)) remove(id);
        else localStorage.setItem(prefix + id, "1");
        refresh();
        if (!heart.isConnected) document.querySelector("#recipes-title").focus();
      } catch {
        window.alert("Could not update favourites. Reload and check browser storage permissions and free space.");
      }
    };
    return heart;
  }

  for (const card of document.querySelectorAll("[data-recipe-slug]")) {
    card.append(button("original." + card.dataset.recipeSlug, card.querySelector("h3").textContent));
  }
  const detail = document.querySelector("[data-original]");
  if (detail) detail.append(button("original." + detail.dataset.original, document.querySelector("h1").textContent));
  window.addEventListener("pageshow", event => {
    if (event.persisted && document.querySelector("#recipes")?.dataset.collection === "favourites") {
      location.reload();
    } else {
      refresh();
    }
  });
  return {button, has, remove};
})();
