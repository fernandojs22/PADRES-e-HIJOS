#!/usr/bin/env python3
"""Revisa el borrador de traducción y enumera posibles textos no extraídos."""

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CATALOG = ROOT / "Alcancia/Localizable.xcstrings"
DRAFT = ROOT / "localization/en-US-draft.json"
VIEW_TEXT = re.compile(
    r'\b(?:Text|Button|Label|TextField|Picker|Section|Toggle|DatePicker|'
    r'navigationTitle|alert)\s*\(\s*"([^"\n]+)"'
)
FORMAT = re.compile(r"%(?:\d+\$)?(?:@|(?:ll|l|z)?[diuf])")
INTEGER_EXPRESSIONS = {
    "index + 1", "bankCatalogState.pending.count",
    "FamilyBank.maximumNameLength", "plan.weeks", "steps.count", "step.id",
    "option.index + 1", "family.people", "family.banks",
}
STRING_EXPRESSIONS = {
    "memberName", "amount", "currency", "member.name", "available", "target",
    "goal.name", "invitation.title", "bankName", "spent", "text", "date",
    "money(step.total, goal)", "MovementWorkspace.amount(balance, currency: goal.currency)",
    "MovementWorkspace.amount(goal.available, currency: goal.currency)",
    "MovementWorkspace.amount(goal.remaining, currency: goal.currency)",
    "MovementWorkspace.amount(goal.target, currency: goal.currency)",
}


def catalog_key(literal: str) -> str | None:
    """Convierte interpolaciones Swift revisadas en sus marcadores de catálogo."""
    output = ""
    index = 0
    while index < len(literal):
        if literal[index:index + 2] != "\\(":
            output += literal[index]
            index += 1
            continue
        start = index + 2
        index = start
        depth = 1
        while index < len(literal) and depth:
            if literal[index] == "(":
                depth += 1
            elif literal[index] == ")":
                depth -= 1
            index += 1
        if depth:
            return None
        expression = literal[start:index - 1]
        if expression in INTEGER_EXPRESSIONS:
            output += "%lld"
        elif expression in STRING_EXPRESSIONS:
            output += "%@"
        else:
            return None
    return output.replace(r"\n", "\n").replace(r"\t", "\t")


def main() -> None:
    catalog = json.loads(CATALOG.read_text(encoding="utf-8"))["strings"]
    draft = json.loads(DRAFT.read_text(encoding="utf-8"))
    mismatches = [
        key for key in set(catalog) | set(draft)
        if key not in draft or sorted(FORMAT.findall(key)) != sorted(FORMAT.findall(draft[key]))
    ]
    candidates = {
        match.group(1)
        for source in (ROOT / "Alcancia").rglob("*.swift")
        for match in VIEW_TEXT.finditer(source.read_text(encoding="utf-8"))
    }
    missing = sorted(
        value for value in candidates
        if value != "English (United States)" and any(char.isalpha() for char in value)
        and catalog_key(value) not in draft
    )
    print(f"Catálogo: {len(catalog)}; traducciones preliminares: {len(draft)}")
    print(f"Errores de parámetros o traducciones ausentes: {len(mismatches)}")
    print(f"Posibles textos no extraídos: {len(missing)} (requieren revisión manual)")
    for value in missing:
        print(f"- {value}")
    if mismatches:
        raise SystemExit("Revisar parámetros: " + ", ".join(mismatches))


if __name__ == "__main__":
    main()
