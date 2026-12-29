#!/usr/bin/env python3
"""Add es-MX (same Latin American Spanish) and en-GB spelling to the string catalog."""

import json
from pathlib import Path

UK = {
    "Catalog file missing from app bundle.": "Catalogue file missing from app bundle.",
    "Catalog is empty — delete the app and rebuild in Xcode.": "Catalogue is empty — delete the app and rebuild in Xcode.",
    "Catalog median": "Catalogue median",
    "Example: $100 catalog cat → %@ at %@": "Example: $100 catalogue cat → %@ at %@",
    "Failed to load catalog.": "Failed to load catalogue.",
    "Live catalog prices. Tap a code to open it in Search.": "Live catalogue prices. Tap a code to open it in Search.",
    "Loading catalog…": "Loading catalogue…",
    "Move right to keep more profit — you pay the seller less. Move left to pay more than the catalog price.": "Move right to keep more profit — you pay the seller less. Move left to pay more than the catalogue price.",
}


def unit(value):
    return {"stringUnit": {"state": "translated", "value": value}}


path = Path(__file__).resolve().parents[1] / "catxapp" / "Localizable.xcstrings"
catalog = json.loads(path.read_text(encoding="utf-8"))

for key, entry in catalog["strings"].items():
    localizations = entry.get("localizations")
    if not localizations:
        continue
    spanish = localizations.get("es")
    if spanish:
        localizations["es-MX"] = json.loads(json.dumps(spanish))
    if key in UK:
        localizations["en-GB"] = unit(UK[key])

path.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
print("Added es-MX and en-GB")
