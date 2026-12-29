#!/usr/bin/env python3
"""Extract ACC price list PDFs into catalog.json and pgm_config.json."""

from __future__ import annotations

import json
import re
from pathlib import Path

from pypdf import PdfReader

ROOT = Path(__file__).resolve().parents[1]
PDF_PRIOR = ROOT / "source" / "pdfs" / "ACC PRICE LIST 8x6x2026.pdf"
PDF_LATEST = ROOT / "source" / "pdfs" / "ACC PRICE LIST 10x2x2026.pdf"
OUT_DIR = ROOT / "catxapp" / "Resources"

PRIOR_DATE = "2026-08-06"
LATEST_DATE = "2026-10-02"
PGM_SPOTS_PATH = ROOT / "source" / "pgm_spots.json"

# Metallurgical mix used in production. Unconstrained PDF-to-PDF fits can zero rhodium
# when ACC reprices for commercial reasons; keep Rh in the live Kitco index.
FIXED_WEIGHTS = {"pt": 0.85, "pd": 0.05, "rh": 0.1}

PRICE_PATTERN = r"\$([\d,]+(?:\.\d+)?)"
LINE = re.compile(
    rf"^([A-Z][A-Za-z0-9]*)\s+(.+?)\s+{PRICE_PATTERN}$"
)


def load_pgm_spots() -> tuple[dict[str, dict[str, float]], dict]:
    """Load Kitco bid spots keyed by PDF date from source/pgm_spots.json."""
    doc = json.loads(PGM_SPOTS_PATH.read_text())
    spots: dict[str, dict[str, float]] = {}
    for item in doc["priceLists"]:
        date = item["date"]
        spot = item["kitcoSpot"]
        spots[date] = {"pt": spot["pt"], "pd": spot["pd"], "rh": spot["rh"]}
    return spots, doc


def parse_price(raw: str) -> float:
    return float(raw.replace(",", ""))


def extract_entries(text: str) -> dict[str, dict]:
    entries: dict[str, dict] = {}
    for line in text.splitlines():
        line = line.strip()
        match = LINE.match(line)
        if not match:
            continue
        code = match.group(2).strip()
        entries[code] = {
            "code": code,
            "category": match.group(1).strip(),
            "price": parse_price(match.group(3)),
        }
    return entries


def index_for(weights: dict[str, float], pgm: dict[str, float]) -> float:
    return weights["pt"] * pgm["pt"] + weights["pd"] * pgm["pd"] + weights["rh"] * pgm["rh"]


def rmse_for_weights(
    prior: dict[str, dict],
    latest: dict[str, dict],
    prior_pgm: dict[str, float],
    latest_pgm: dict[str, float],
    weights: dict[str, float],
) -> float:
    idx_prior = index_for(weights, prior_pgm)
    idx_latest = index_for(weights, latest_pgm)
    if idx_prior <= 0:
        return 1e9
    ratio = idx_latest / idx_prior
    errors = []
    for code in set(prior) & set(latest):
        a, b = prior[code]["price"], latest[code]["price"]
        if a <= 0 or b <= 0:
            continue
        errors.append((a * ratio - b) ** 2)
    if not errors:
        return 1e9
    return (sum(errors) / len(errors)) ** 0.5


def calibrate_weights(
    prior: dict[str, dict],
    latest: dict[str, dict],
    prior_pgm: dict[str, float],
    latest_pgm: dict[str, float],
) -> tuple[dict, float, float]:
    best_weights = dict(FIXED_WEIGHTS)
    best_rmse = 1e9

    for wpt_i in range(21):
        for wpd_i in range(21):
            wpt, wpd = wpt_i / 20, wpd_i / 20
            wrh = 1.0 - wpt - wpd
            if wrh < 0.05 or wrh > 1:  # keep meaningful Rh share
                continue

            weights = {"pt": wpt, "pd": wpd, "rh": wrh}
            rmse = rmse_for_weights(prior, latest, prior_pgm, latest_pgm, weights)
            if rmse < best_rmse:
                best_rmse = rmse
                best_weights = {
                    "pt": round(wpt, 4),
                    "pd": round(wpd, 4),
                    "rh": round(wrh, 4),
                }

    # Prefer production FIXED_WEIGHTS when the fit is not clearly better.
    fixed_rmse = rmse_for_weights(prior, latest, prior_pgm, latest_pgm, FIXED_WEIGHTS)
    if fixed_rmse <= best_rmse * 1.15:
        best_weights = dict(FIXED_WEIGHTS)
        best_rmse = fixed_rmse

    anchor_index = round(index_for(best_weights, latest_pgm), 4)
    return best_weights, anchor_index, round(best_rmse, 2)


def main() -> None:
    pgm_spots, spots_doc = load_pgm_spots()

    prior_text = "\n".join(page.extract_text() or "" for page in PdfReader(str(PDF_PRIOR)).pages)
    latest_text = "\n".join(page.extract_text() or "" for page in PdfReader(str(PDF_LATEST)).pages)

    prior_entries = extract_entries(prior_text)
    latest_entries = extract_entries(latest_text)

    # Catalog anchors come from the latest ACC PDF. PGM weights steer live Kitco
    # movement after that date — keep the production metallurgy mix.
    prior_pgm = pgm_spots[PRIOR_DATE]
    latest_pgm = pgm_spots[LATEST_DATE]
    weights = dict(FIXED_WEIGHTS)
    anchor_index = round(index_for(weights, latest_pgm), 4)
    rmse = round(rmse_for_weights(prior_entries, latest_entries, prior_pgm, latest_pgm, weights), 2)

    catalog_entries = [
        {
            "code": item["code"],
            "category": item["category"],
            "anchorPrice": item["price"],
        }
        for _, item in sorted(latest_entries.items(), key=lambda pair: pair[0])
    ]

    catalog_doc = {
        "supplier": "American Iron and Metal, LLC",
        "anchorDate": LATEST_DATE,
        "entryCount": len(catalog_entries),
        "entries": catalog_entries,
    }

    price_lists = [
        {
            "date": item["date"],
            "pdfFile": item["pdfFile"],
            "kitcoSpot": item["kitcoSpot"],
            "kitcoNotes": item.get("kitcoNotes"),
        }
        for item in spots_doc["priceLists"]
    ]

    pgm_doc = {
        "weights": weights,
        "anchorDate": LATEST_DATE,
        "anchorIndex": anchor_index,
        "priceType": spots_doc.get("priceType", "bid"),
        "indexFormula": "index = (wPt × Pt) + (wPd × Pd) + (wRh × Rh)",
        "livePriceFormula": "livePrice = anchorPrice × (currentIndex ÷ anchorIndex)",
        "historical": pgm_spots,
        "priceLists": price_lists,
        "calibrationRMSE": rmse,
        "calibrationPair": f"{PRIOR_DATE} → {LATEST_DATE}",
        "matchedPairs": len(set(prior_entries) & set(latest_entries)),
    }

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    (OUT_DIR / "catalog.json").write_text(json.dumps(catalog_doc))
    (OUT_DIR / "pgm_config.json").write_text(json.dumps(pgm_doc, indent=2))

    print(f"Prior entries ({PRIOR_DATE}): {len(prior_entries)}")
    print(f"Latest entries ({LATEST_DATE}): {len(latest_entries)}")
    print(f"Catalog written: {len(catalog_entries)}")
    print(f"Matched pairs: {pgm_doc['matchedPairs']}")
    print(f"PGM weights: {weights}")
    print(f"Anchor index ({LATEST_DATE}): {anchor_index}")
    print(f"Calibration RMSE: ${rmse}")


if __name__ == "__main__":
    main()
