#!/usr/bin/env python3
"""Drop day-one entrants from assets/champions_pending.json once BOTH
usage tables (singles and doubles) rank them — statistics take over as
the source of presence. A species ranked in only one format stays, so
it still shows in the other format's roster.

Usage:
    python3 tools/prune_champions_pending.py
"""
from __future__ import annotations

import json
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
PENDING = REPO / "assets" / "champions_pending.json"
SINGLES = REPO / "assets" / "champions_usage.json"
DOUBLES = REPO / "assets" / "champions_usage_doubles.json"


def prune(pending: dict, singles: dict, doubles: dict) -> tuple[dict, list[str]]:
    ranked = {k for k in singles if not k.startswith("_")} & {
        k for k in doubles if not k.startswith("_")}
    species = list(pending.get("species", []))
    dropped = [s for s in species if s in ranked]
    kept = dict(pending)
    kept["species"] = [s for s in species if s not in ranked]
    return kept, dropped


def run(pending_path: Path = PENDING, singles_path: Path = SINGLES,
        doubles_path: Path = DOUBLES) -> list[str]:
    if not pending_path.exists():
        return []
    pending = json.loads(pending_path.read_text(encoding="utf-8"))
    singles = json.loads(singles_path.read_text(encoding="utf-8")) if singles_path.exists() else {}
    doubles = json.loads(doubles_path.read_text(encoding="utf-8")) if doubles_path.exists() else {}
    kept, dropped = prune(pending, singles, doubles)
    if dropped:
        pending_path.write_text(
            json.dumps(kept, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return dropped


def main() -> int:
    dropped = run()
    if dropped:
        print(f"pruned {len(dropped)} now-ranked entrant(s): {', '.join(dropped)}")
    else:
        print("no pending entrant ranked in both formats yet")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
