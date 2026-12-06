import re
from fractions import Fraction

MIN_SERVINGS = 1
MAX_SERVINGS = 50
PRACTICAL_DENOMINATORS = {2, 3, 4, 5, 6, 8, 10, 12, 16}


def parse_servings(values: list[str]) -> int | None:
    if len(values) != 1 or not re.fullmatch(r"[1-9][0-9]?", values[0]):
        return None
    count = int(values[0])
    return count if MIN_SERVINGS <= count <= MAX_SERVINGS else None


def _fraction(quantity: dict) -> Fraction:
    return Fraction(quantity["numerator"], quantity["denominator"])


def format_amount(quantity: dict | None) -> str:
    if quantity is None:
        return ""
    amount = _fraction(quantity)
    whole, remainder = divmod(amount.numerator, amount.denominator)
    if remainder == 0:
        return str(whole)
    if amount.denominator in PRACTICAL_DENOMINATORS:
        fraction = f"{remainder}/{amount.denominator}"
        return f"{whole} {fraction}" if whole else fraction
    if amount < Fraction(1, 100):
        return "<0.01"

    hundredths, residual = divmod(amount.numerator * 100, amount.denominator)
    if residual * 2 >= amount.denominator:
        hundredths += 1
    integer, decimal = divmod(hundredths, 100)
    display = f"{integer}.{decimal:02d}".rstrip("0").rstrip(".")
    return f"≈{display}" if residual else display


def display_ingredient_amount(quantity: dict | None, unit: str | None) -> str | None:
    if quantity is None:
        return None
    amount = format_amount(quantity)
    return f"{amount} {unit}" if unit else amount


def scale_ingredients(recipe: dict, servings: int) -> list[dict]:
    ratio = Fraction(servings, recipe["default_servings"])
    results = []
    for index, ingredient in enumerate(recipe["ingredients"]):
        quantity = ingredient["quantity"]
        if quantity is not None:
            scaled = _fraction(quantity) * ratio
            quantity = {"numerator": scaled.numerator, "denominator": scaled.denominator}
        results.append({
            **ingredient,
            "index": index,
            "quantity": quantity,
            "display_amount": display_ingredient_amount(quantity, ingredient["unit"]),
        })
    return results
