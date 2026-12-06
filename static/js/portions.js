(() => {
  const calculator = document.querySelector("[data-portion-calculator]");
  if (!calculator) return;

  const dialog = calculator.querySelector("[data-servings-dialog]");
  if (typeof dialog.showModal !== "function") return;

  const openButton = calculator.querySelector("[data-custom-servings]");
  const form = dialog.querySelector("[data-servings-form]");
  const field = form.elements.servings;
  const applyButton = form.querySelector("[data-apply-servings]");
  const error = form.querySelector("[data-servings-error]");
  const dialogStatus = form.querySelector("[data-dialog-status]");
  const status = calculator.querySelector("[data-portion-status]");
  const count = calculator.querySelector("[data-current-servings]");
  const defaultServings = Number(calculator.dataset.defaultServings);
  const copyStatus = calculator.querySelector("[data-copy-status]");
  const copyFallback = calculator.querySelector("[data-copy-fallback]");
  const copyField = copyFallback.querySelector("textarea");
  const rows = Array.from(calculator.querySelectorAll("[data-ingredient-index]"), (row) => {
    const amount = row.querySelector(".ingredient-amount");
    return {
      index: Number(row.dataset.ingredientIndex),
      name: row.querySelector(".ingredient-name").textContent.trim(),
      unit: row.dataset.unit || null,
      note: row.querySelector(".ingredient-note")?.textContent.trim() ?? null,
      amount,
      defaultAmount: amount.textContent.trim(),
    };
  });

  let currentServings = defaultServings;
  let requestNumber = 0;
  let pendingRequest = null;

  function setPending(isPending) {
    field.readOnly = isPending;
    applyButton.setAttribute("aria-disabled", String(isPending));
    dialogStatus.textContent = isPending ? "Updating ingredient quantities…" : "";
  }

  function invalidateRequest() {
    requestNumber += 1;
    pendingRequest?.abort();
    pendingRequest = null;
    setPending(false);
  }

  function clearError() {
    error.textContent = "";
    field.removeAttribute("aria-invalid");
  }

  function showFieldError() {
    field.setAttribute("aria-invalid", "true");
    error.textContent = "Enter a whole number from 1 to 50.";
    field.focus();
  }

  function amountsFrom(payload, servings) {
    if (
      payload?.servings !== servings ||
      payload.default_servings !== defaultServings ||
      !Array.isArray(payload.ingredients) ||
      payload.ingredients.length !== rows.length
    ) return null;

    const valid = rows.every((row, index) => {
      const ingredient = payload.ingredients[index];
      if (
        ingredient?.index !== row.index ||
        ingredient.name !== row.name ||
        ingredient.unit !== row.unit ||
        ingredient.note !== row.note
      ) return false;

      if (!row.defaultAmount) return ingredient.quantity === null && ingredient.display_amount === null;
      const { quantity, display_amount: display } = ingredient;
      return (
        Number.isSafeInteger(quantity?.numerator) && quantity.numerator > 0 &&
        Number.isSafeInteger(quantity.denominator) && quantity.denominator > 0 &&
        typeof display === "string" && Boolean(display.trim()) &&
        (!row.unit || display.endsWith(` ${row.unit}`))
      );
    });
    return valid ? payload.ingredients.map((ingredient) => ingredient.display_amount ?? "") : null;
  }

  function renderAmounts(amounts, servings) {
    rows.forEach((row, index) => {
      row.amount.textContent = amounts[index];
    });
    currentServings = servings;
    count.textContent = String(servings);
    copyFallback.hidden = true;
    copyStatus.textContent = "";
  }

  openButton.addEventListener("click", () => {
    field.value = String(currentServings);
    clearError();
    status.textContent = "";
    dialog.showModal();
    field.focus();
    field.select();
  });

  function cancelDialog(event) {
    event.preventDefault();
    invalidateRequest();
    dialog.close();
  }

  dialog.addEventListener("keydown", (event) => {
    if (event.key !== "Tab") return;

    // Wrap at the boundaries so Tab cannot move into the browser toolbar.
    if (event.shiftKey && document.activeElement === field) {
      event.preventDefault();
      applyButton.focus();
    } else if (!event.shiftKey && document.activeElement === applyButton) {
      event.preventDefault();
      field.focus();
    }
  });
  dialog.addEventListener("cancel", cancelDialog);
  dialog.querySelector("[data-cancel-servings]").addEventListener("click", cancelDialog);
  dialog.addEventListener("close", () => openButton.focus());
  field.addEventListener("input", clearError);

  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    if (pendingRequest) return;
    clearError();
    const value = field.value.trim();
    if (!/^(?:[1-9]|[1-4][0-9]|50)$/.test(value)) {
      showFieldError();
      return;
    }

    const servings = Number(value);
    const endpoint = new URL(calculator.dataset.endpoint, window.location.href);
    endpoint.searchParams.set("servings", value);
    const version = ++requestNumber;
    const controller = new AbortController();
    pendingRequest = controller;
    setPending(true);

    try {
      const response = await fetch(endpoint, {
        headers: { Accept: "application/json" },
        signal: controller.signal,
      });
      if (version !== requestNumber) return;
      if (response.status === 400) {
        setPending(false);
        showFieldError();
        return;
      }
      if (!response.ok) throw new Error("Ingredient request failed.");
      const payload = await response.json();
      if (version !== requestNumber) return;

      const amounts = amountsFrom(payload, servings);
      if (!amounts) throw new Error("Invalid ingredient response.");
      renderAmounts(amounts, servings);
      dialog.close();
      status.textContent = servings === 1
        ? "Ingredient quantities updated for 1 serving."
        : `Ingredient quantities updated for ${servings} servings.`;
    } catch {
      if (version === requestNumber) {
        error.textContent = "Could not update ingredient quantities. Try applying the servings again.";
      }
    } finally {
      if (version === requestNumber) {
        pendingRequest = null;
        setPending(false);
      }
    }
  });

  calculator.querySelector("[data-reset-servings]").addEventListener("click", () => {
    invalidateRequest();
    renderAmounts(rows.map((row) => row.defaultAmount), defaultServings);
    status.textContent = `Ingredient quantities reset to the recipe default of ${defaultServings}.`;
  });

  calculator.querySelector("[data-copy-ingredients]").addEventListener("click", async () => {
    copyFallback.hidden = true;
    copyStatus.textContent = "";
    const list = rows.map((row) => {
      const ingredient = [row.amount.textContent, row.name].filter(Boolean).join(" ");
      return row.note ? `${ingredient} (${row.note})` : ingredient;
    }).join("\n");

    try {
      await navigator.clipboard.writeText(list);
      copyStatus.textContent = "Ingredient list copied.";
    } catch {
      copyField.value = list;
      copyFallback.hidden = false;
      copyField.focus();
      copyField.select();
      copyStatus.textContent = "Could not access the clipboard. The ingredient list is selected for manual copy.";
    }
  });

  openButton.hidden = false;
  calculator.querySelector("[data-ingredient-actions]").hidden = false;
})();
