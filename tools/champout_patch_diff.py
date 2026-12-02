#!/usr/bin/env python3
"""Patch-day diff of projectpokemon/champout, the ROM dump of Pokémon
Champions.

On a game update the dump is refreshed within hours (one batch of
commits). This prints what changed between two snapshots of it, as a
checklist for the app's data:

  * legal moves        parse/move_availability.txt   added / removed
  * move stats         masterdata/waza.json          type / category /
                       power / accuracy / PP / priority / target /
                       contact / availability, by move
  * species            parse/personal_dump.txt       species added /
                       removed, base stats, types, abilities, and each
                       species' learnset (+ / −), plus an inverse view
                       of moves handed to several species at once
  * held items         masterdata/item.json          added / removed

Snapshots are commit SHAs (any commit — raw.githubusercontent serves
the whole tree at that commit). `--new` defaults to the head of main;
`--old` defaults to the last commit at least 12 h older than `--new`,
which steps over a patch-day batch in one go.

    python3 tools/champout_patch_diff.py                 # latest batch
    python3 tools/champout_patch_diff.py --new 50e7233b  # the 1.2.0 batch
    python3 tools/champout_patch_diff.py --audit         # + ROM vs our
                                                         #   movedex, every
                                                         #   legal move
    python3 tools/champout_patch_diff.py --out report.md

`--audit` compares the NEW snapshot's legal moves with assets/moves/*.json
(type, category, power, accuracy) regardless of whether they changed —
the way to catch a value the app never had right. PP is left out: the
ROM's PP are not the mainline numbers the movedex carries (Karate Chop
20, Quick Guard 16) and the app does not use PP in any calculation.

Fetched files are cached under ~/.cache/damage-calc/champout/<sha>/.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
import urllib.request
from collections import defaultdict
from datetime import datetime, timedelta, timezone
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
MOVES_DIR = REPO / "assets" / "moves"
CACHE = Path.home() / ".cache" / "damage-calc" / "champout"

API = "https://api.github.com/repos/projectpokemon/champout"
RAW = "https://raw.githubusercontent.com/projectpokemon/champout"
UA = {"User-Agent": "damage-calc/1"}

F_AVAIL = "parse/move_availability.txt"
F_DUMP = "parse/personal_dump.txt"
F_WAZA = "masterdata/waza.json"
F_ITEM = "masterdata/item.json"
F_WAZANAME = "rom-txt/usa/wazaname.json"
F_ITEMNAME = "rom-txt/usa/itemname.json"
F_TYPENAME = "rom-txt/usa/typename.json"

CATEGORY = {0: "physical", 1: "special", 2: "status"}
# Columns of waza.json worth a line in the report, in print order.
WAZA_FIELDS = ("available", "type", "category", "power", "accuracy", "pp",
               "priority", "target", "direct")


# ----------------------------------------------------------------- fetch

def http_text(url: str) -> str:
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=40) as r:
        return r.read().decode("utf-8")


def gh_json(url: str):
    return json.loads(http_text(url))


def fetch(sha: str, path: str) -> str:
    cached = CACHE / sha / path
    if cached.exists():
        return cached.read_text(encoding="utf-8")
    text = http_text(f"{RAW}/{sha}/{path}")
    cached.parent.mkdir(parents=True, exist_ok=True)
    cached.write_text(text, encoding="utf-8")
    return text


def _date(c: dict) -> datetime:
    return datetime.fromisoformat(
        c["commit"]["committer"]["date"].replace("Z", "+00:00"))


def resolve(old: str | None, new: str | None) -> tuple[dict, dict]:
    """(old, new) commit records, each {sha, date, message}."""
    commits = gh_json(f"{API}/commits?per_page=100")
    by_prefix = {c["sha"]: c for c in commits}

    def find(ref: str) -> dict:
        for sha, c in by_prefix.items():
            if sha.startswith(ref):
                return c
        return gh_json(f"{API}/commits/{ref}")

    new_c = find(new) if new else commits[0]
    if old:
        old_c = find(old)
    else:
        cutoff = _date(new_c) - timedelta(hours=12)
        older = [c for c in commits if _date(c) < cutoff]
        if not older:
            sys.exit("no commit older than 12 h before --new in the last "
                     "100; pass --old explicitly")
        old_c = older[0]
    rec = lambda c: {  # noqa: E731
        "sha": c["sha"], "date": _date(c).strftime("%Y-%m-%d %H:%MZ"),
        "message": c["commit"]["message"].splitlines()[0]}
    return rec(old_c), rec(new_c)


# ----------------------------------------------------------------- parse

def type_names(sha: str) -> dict[int, str]:
    """ROM type id → English name. The data tables number types 0–17
    (Normal … Fairy) while the text labels keep mainline's unused
    `???` slot at TYPENAME_009, so Fire is TYPENAME_010 but type 9."""
    lab = labels(sha, F_TYPENAME, "TYPENAME")
    return {i: lab[i if i < 9 else i + 1] for i in range(18) if (i if i < 9 else i + 1) in lab}


def labels(sha: str, path: str, prefix: str) -> dict[int, str]:
    """`<PREFIX>_<id>` → English text from a rom-txt table."""
    out: dict[int, str] = {}
    for e in json.loads(fetch(sha, path))["mSDataSet"]:
        m = re.match(rf"{prefix}_(\d+)$", e.get("LabelName", ""))
        if m:
            out[int(m.group(1))] = e["OriginalText"]
    return out


def parse_avail(text: str) -> set[str]:
    return {line.split("\t", 1)[1].strip()
            for line in text.splitlines() if "\t" in line}


def parse_waza(sha: str) -> dict[int, dict]:
    names = labels(sha, F_WAZANAME, "WAZANAME")
    out: dict[int, dict] = {}
    for row in json.loads(fetch(sha, F_WAZA)):
        i = int(row["id"])
        out[i] = {k: int(row[k]) for k in WAZA_FIELDS}
        out[i]["name"] = names.get(i, f"#{i}")
    return out


def parse_items(sha: str) -> dict[int, str]:
    names = labels(sha, F_ITEMNAME, "ITEMNAME")
    return {int(r["id"]): names.get(int(r["id"]), f"#{r['id']}")
            for r in json.loads(fetch(sha, F_ITEM))}


_HEADER = re.compile(r"^(\d{4}) - (.+?)\s*$")
_STATS = re.compile(r"^(\d+)/(\d+)/(\d+)/(\d+)/(\d+)/(\d+)$")


def parse_dump(text: str) -> dict[str, dict]:
    """personal_dump.txt → {'0003 - Venusaur-Mega': {no, name, stats,
    types, abilities, moves}}. The dump is one block per form: header,
    stats, types, abilities, 'Moves:', then '- <move>' lines."""
    out: dict[str, dict] = {}
    cur: dict | None = None
    for raw in text.splitlines():
        line = raw.rstrip()
        h = _HEADER.match(line)
        if h:
            cur = {"no": int(h.group(1)), "name": h.group(2),
                   "stats": None, "types": None, "abilities": None,
                   "moves": set()}
            out[line] = cur
            continue
        if cur is None or not line:
            continue
        if line.startswith("- "):
            cur["moves"].add(line[2:].strip())
        elif _STATS.match(line):
            cur["stats"] = [int(x) for x in line.split("/")]
        elif line == "Moves:":
            pass
        elif cur["types"] is None:
            cur["types"] = line.split("/")
        elif cur["abilities"] is None:
            cur["abilities"] = line.split("/")
    return out


# ------------------------------------------------------------------ diff

def section(title: str) -> list[str]:
    return ["", f"## {title}", ""]


def diff_avail(old: set[str], new: set[str]) -> list[str]:
    out = section(f"Legal moves ({len(old)} → {len(new)})")
    added, removed = sorted(new - old), sorted(old - new)
    out.append(f"- added ({len(added)}): " + (", ".join(added) or "—"))
    out.append(f"- removed ({len(removed)}): " + (", ".join(removed) or "—"))
    return out


def fmt_waza(row: dict, k: str, types: dict[int, str]) -> str:
    v = row[k]
    if k == "type":
        return types.get(v, str(v))
    if k == "category":
        return CATEGORY.get(v, str(v))
    if k == "accuracy" and v == 101:
        return "—"
    if k == "direct":
        return "contact" if v else "no contact"
    if k == "available":
        return "legal" if v else "not legal"
    return str(v)


def diff_waza(old: dict[int, dict], new: dict[int, dict],
              types: dict[int, str]) -> list[str]:
    out = section("Move stats (masterdata/waza.json)")
    n = 0
    for i in sorted(set(old) | set(new)):
        o, w = old.get(i), new.get(i)
        if o is None or w is None:
            out.append(f"- {(w or o)['name']}: "
                       f"{'added to' if o is None else 'removed from'} the table")
            n += 1
            continue
        if not (o["available"] or w["available"]):
            continue  # a move the game never offers — noise
        changes = [f"{k} {fmt_waza(o, k, types)} → {fmt_waza(w, k, types)}"
                   for k in WAZA_FIELDS if o[k] != w[k]]
        if changes:
            out.append(f"- **{w['name']}**: " + "; ".join(changes))
            n += 1
    if n == 0:
        out.append("- no changes")
    return out


def diff_dump(old: dict[str, dict], new: dict[str, dict]) -> list[str]:
    out = section(f"Species ({len(old)} → {len(new)} forms)")
    added = [k for k in new if k not in old]
    removed = [k for k in old if k not in new]
    out.append(f"- added ({len(added)}): "
               + (", ".join(new[k]["name"] for k in added) or "—"))
    out.append(f"- removed ({len(removed)}): "
               + (", ".join(old[k]["name"] for k in removed) or "—"))

    stat_lines: list[str] = []
    learn_lines: list[str] = []
    gained: dict[str, list[str]] = defaultdict(list)
    lost: dict[str, list[str]] = defaultdict(list)
    for k in new:
        if k not in old:
            continue
        o, w = old[k], new[k]
        name = w["name"]
        ch = []
        if o["stats"] != w["stats"]:
            ch.append(f"stats {'/'.join(map(str, o['stats']))} → "
                      f"{'/'.join(map(str, w['stats']))}")
        if o["types"] != w["types"]:
            ch.append(f"types {'/'.join(o['types'])} → {'/'.join(w['types'])}")
        if o["abilities"] != w["abilities"]:
            ch.append(f"abilities {'/'.join(o['abilities'])} → "
                      f"{'/'.join(w['abilities'])}")
        if ch:
            stat_lines.append(f"- **{name}**: " + "; ".join(ch))
        plus, minus = sorted(w["moves"] - o["moves"]), sorted(o["moves"] - w["moves"])
        if plus or minus:
            parts = []
            if plus:
                parts.append("+ " + ", ".join(plus))
            if minus:
                parts.append("− " + ", ".join(minus))
            learn_lines.append(f"- **{name}**: " + " | ".join(parts))
            for m in plus:
                gained[m].append(name)
            for m in minus:
                lost[m].append(name)

    out += section("Base stats / types / abilities")
    out += stat_lines or ["- no changes"]
    out += section(f"Learnsets ({len(learn_lines)} forms changed)")
    out += learn_lines or ["- no changes"]
    multi = {m: s for m, s in gained.items() if len(s) >= 2}
    multi_lost = {m: s for m, s in lost.items() if len(s) >= 2}
    if multi or multi_lost:
        out += section("Same move, several forms (patch-note view)")
        for m, s in sorted(multi.items(), key=lambda kv: -len(kv[1])):
            out.append(f"- + **{m}** ({len(s)}): " + ", ".join(s))
        for m, s in sorted(multi_lost.items(), key=lambda kv: -len(kv[1])):
            out.append(f"- − **{m}** ({len(s)}): " + ", ".join(s))
    return out


def diff_items(old: dict[int, str], new: dict[int, str]) -> list[str]:
    out = section(f"Held items ({len(old)} → {len(new)})")
    added = sorted(new[i] for i in new if i not in old)
    removed = sorted(old[i] for i in old if i not in new)
    out.append(f"- added ({len(added)}): " + (", ".join(added) or "—"))
    out.append(f"- removed ({len(removed)}): " + (", ".join(removed) or "—"))
    return out


# ----------------------------------------------------------------- audit

def app_moves() -> dict[str, dict]:
    out: dict[str, dict] = {}
    for f in sorted(MOVES_DIR.glob("*.json")):
        for m in json.loads(f.read_text(encoding="utf-8")):
            out[m["name"]] = m
    return out


def audit(new: dict[int, dict], types: dict[int, str]) -> list[str]:
    """ROM (new snapshot) vs assets/moves for every legal move."""
    out = section("Audit: ROM vs assets/moves (legal moves)")
    ours = app_moves()
    missing: list[str] = []
    n = 0
    for row in sorted(new.values(), key=lambda r: r["name"]):
        if not row["available"]:
            continue
        m = ours.get(row["name"])
        if m is None:
            missing.append(row["name"])
            continue
        bad = []
        t = types.get(row["type"], "?").lower()
        if str(m.get("type", "")).lower() != t:
            bad.append(f"type {m.get('type')} ≠ {t}")
        c = CATEGORY.get(row["category"], "?")
        if str(m.get("category", "")).lower() != c:
            bad.append(f"category {m.get('category')} ≠ {c}")
        # Variable-power moves are stored as 1 in the ROM; status as 0.
        if row["power"] > 1 and int(m.get("power") or 0) != row["power"]:
            bad.append(f"power {m.get('power')} ≠ {row['power']}")
        acc = 0 if row["accuracy"] == 101 else row["accuracy"]
        # A never-missing status move is written 100 in our movedex.
        never_miss_status = acc == 0 and c == "status" and int(m.get("accuracy") or 0) == 100
        if int(m.get("accuracy") or 0) != acc and not never_miss_status:
            bad.append(f"accuracy {m.get('accuracy')} ≠ {acc or '—'}")
        if bad:
            out.append(f"- **{row['name']}**: " + "; ".join(bad))
            n += 1
    if missing:
        out.append(f"- not in our movedex ({len(missing)}): " + ", ".join(missing))
    if n == 0 and not missing:
        out.append("- every legal move matches")
    return out


# ------------------------------------------------------------------ main

def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--old", help="older commit (default: last commit ≥12 h before --new)")
    ap.add_argument("--new", help="newer commit (default: head of main)")
    ap.add_argument("--audit", action="store_true",
                    help="also compare the new snapshot's legal moves with assets/moves")
    ap.add_argument("--out", help="write the report here as well as stdout")
    args = ap.parse_args()

    old_c, new_c = resolve(args.old, args.new)
    lines = [f"# champout {old_c['sha'][:8]} ({old_c['date']}) → "
             f"{new_c['sha'][:8]} ({new_c['date']})",
             f"- old: {old_c['message']}", f"- new: {new_c['message']}"]
    if old_c["sha"] == new_c["sha"]:
        lines.append("- the two snapshots are the same commit — nothing to diff")

    types = type_names(new_c["sha"])
    lines += diff_avail(parse_avail(fetch(old_c["sha"], F_AVAIL)),
                        parse_avail(fetch(new_c["sha"], F_AVAIL)))
    new_waza = parse_waza(new_c["sha"])
    lines += diff_waza(parse_waza(old_c["sha"]), new_waza, types)
    lines += diff_dump(parse_dump(fetch(old_c["sha"], F_DUMP)),
                       parse_dump(fetch(new_c["sha"], F_DUMP)))
    lines += diff_items(parse_items(old_c["sha"]), parse_items(new_c["sha"]))
    if args.audit:
        lines += audit(new_waza, types)

    report = "\n".join(lines) + "\n"
    sys.stdout.write(report)
    if args.out:
        Path(args.out).write_text(report, encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
