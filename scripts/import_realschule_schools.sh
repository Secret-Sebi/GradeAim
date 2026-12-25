#!/usr/bin/env bash
# Build SchulNoten/Resources/RealschuleSchools.json from jedeschule CSV.
# Usage: ./Scripts/import_realschule_schools.sh [path/to/jedeschule.csv]
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CSV_PATH="${1:-/tmp/jedeschule-latest.csv}"

if [[ ! -f "$CSV_PATH" ]]; then
  echo "Downloading https://jedeschule.codefor.de/csv-data/latest.csv …"
  curl -sL "https://jedeschule.codefor.de/csv-data/latest.csv" -o "$CSV_PATH"
fi

python3 - "$ROOT" "$CSV_PATH" <<'PY'
from __future__ import annotations

import csv
import json
import re
import sys
from pathlib import Path

ROOT = Path(sys.argv[1])
CSV_PATH = Path(sys.argv[2])
OUT_PATH = ROOT / "SchulNoten" / "Resources" / "RealschuleSchools.json"

STATE_CODES = frozenset(
    {"BW", "BY", "BE", "BB", "HB", "HH", "HE", "MV", "NI", "NW", "RP", "SL", "SN", "ST", "SH", "TH"}
)


def normalize(text: str | None) -> str:
    return re.sub(r"\s+", " ", (text or "").strip())


def contains_gymnasium_only(school_type: str, name: str) -> bool:
    st = school_type.lower()
    nm = name.lower()
    if st == "gymnasium" or st.startswith("gymnasium"):
        return "realsch" not in st
    if nm.startswith("gymnasium ") and "realsch" not in nm:
        return True
    if "berufliches gymnasium" in st:
        return True
    if "gymnasialer oberstufe" in st and "oberschule" not in st and "regionale" not in st:
        return True
    return False


def is_realschule(state: str, school_type: str, name: str) -> bool:
    st = normalize(school_type).lower()
    nm = normalize(name).lower()
    if not nm:
        return False

    for bad in (
        "studienseminar",
        "weiterbildungskolleg",
        "abendgymnasium",
        "waldorfschule",
        "musikschule",
        "foerderschule",
        "förderschule",
        "sonderschule",
    ):
        if bad in st or bad in nm:
            return False

    if contains_gymnasium_only(st, nm):
        return False

    if state == "BY" and st == "mittelschulen":
        return True

    if "realsch" in st or "realsch" in nm:
        return "abendgymnasium" not in nm
    if "werkreal" in nm:
        return True
    if "haupt- und realschule" in st or "haupt- und realschule" in nm:
        return True
    if st == "lowersecondaryeduction":
        return "realsch" in nm or "werkreal" in nm

    if (
        "oberschule" in st
        or "regionale schule" in st
        or "regelschule" in st
        or "regelschule" in nm
    ):
        if "gymnasium" in st and "oberschule" not in st:
            return False
        if "private oberschule" in st and "gym" in st:
            return False
        return True

    if "stadtteilschule" in st:
        return True
    if "sekundarschule" in st or "sekundarschule" in nm:
        return True

    return False


def build_entries(csv_path: Path) -> list[dict[str, str]]:
    seen: set[str] = set()
    entries: list[dict[str, str]] = []

    with csv_path.open(newline="", encoding="utf-8") as handle:
        for row in csv.DictReader(handle):
            state = row.get("state") or ""
            if state not in STATE_CODES:
                continue
            if not is_realschule(state, row.get("school_type", ""), row.get("name", "")):
                continue

            school_id = row.get("id") or ""
            if not school_id or school_id in seen:
                continue
            seen.add(school_id)

            name = normalize(row.get("name"))
            if (
                "gymnasium" in name.lower()
                and "realsch" not in name.lower()
                and "oberschule" not in name.lower()
            ):
                continue

            entries.append(
                {
                    "id": school_id,
                    "name": name,
                    "city": normalize(row.get("city")),
                    "state": state,
                    "zip": normalize(row.get("zip")),
                }
            )

    entries.sort(key=lambda item: (item["state"], item["name"].casefold(), item["city"].casefold()))
    return entries


entries = build_entries(CSV_PATH)
OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
OUT_PATH.write_text(json.dumps(entries, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
print(f"Wrote {len(entries)} schools to {OUT_PATH}")
PY
