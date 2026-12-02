#!/usr/bin/env bash
# Daily Champions usage + learnset refresh, run from a home-server
# crontab. GitHub Actions can't host this — champs.pokedb.tokyo
# 403s any datacenter-IP request (Cloudflare gates on TLS fingerprint
# + IP reputation), so the pull has to come from a residential IP.
#
# Pipeline:
#   1. fast-forward main to remote so we never push a stale base
#   2. run the two refresh scripts
#   3. if any asset changed: stage / commit / push to main
#   4. push triggers the deploy-only GitHub Actions workflow which
#      builds Flutter web + publishes to gh-pages
#
# Idempotent: a no-op day exits cleanly without committing anything.
# Logs to ~/.local/log/champions-refresh.log (rotation: trim to last
# 1000 lines so the file doesn't grow forever).

set -euo pipefail

REPO="/home/elyss/damage-calc"
LOG_DIR="$HOME/.local/log"
LOG="$LOG_DIR/champions-refresh.log"
mkdir -p "$LOG_DIR"

# Trim log to last 1000 lines before appending today's run. Cheap;
# avoids unbounded growth without needing logrotate config.
if [ -f "$LOG" ] && [ "$(wc -l < "$LOG")" -gt 1000 ]; then
  tail -n 1000 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
fi

# Everything below is captured to the log AND streamed to stderr so
# `cron -L 15` mails an alert if the script exits non-zero.
exec >> "$LOG" 2>&1
echo "──── $(date -u +%Y-%m-%dT%H:%M:%SZ) cron refresh start"

cd "$REPO"

# Sync main with origin. Three states to handle cleanly:
#   * local behind or equal → hard-reset onto origin/main to pick up
#     anything session work missed.
#   * local ahead (session commits made locally but not yet pushed):
#     leave HEAD alone so we don't clobber unpushed work; the cron
#     data commit will layer on top and push everything together.
#   * true divergence (both sides have commits that aren't in the
#     other's ancestry): rare — bail so a human can resolve.
git fetch --quiet origin main
if git merge-base --is-ancestor HEAD origin/main; then
  # Local at or behind origin — fast-forward.
  git reset --hard origin/main
elif git merge-base --is-ancestor origin/main HEAD; then
  # Local strictly ahead — keep the unpushed commits, don't overwrite.
  echo "note: local ahead of origin by " \
       "$(git rev-list --count origin/main..HEAD) commits — keeping them"
else
  echo "ERROR: local main truly diverged from origin/main. Resolve manually."
  exit 2
fi

# Refresh from upstream sources. All tools mutate asset files in
# place. Network failures bubble up — cron mails the error.
#
# Usage data source: pokechamdb.com (see fetch_pokechamdb.py header).
# History of the churn: champs.pokedb.tokyo nginx-banned our home IP
# (July 2026); pkmnchamps.com replaced it but froze at Season M-B /
# 2026-07. pokechamdb.com tracks the current in-game season (M-5+,
# daily), so we're on it now. Both predecessors are kept as .bak.
#
# pokechamdb has no bulk endpoint — 235 per-Pokémon RSC pages per
# format — so the fetcher SPREADS requests with randomized delays
# (default 60–180 s), turning each run into a multi-hour human-looking
# trickle. Wipe the cache first so every day re-fetches fresh (the
# cache is keyed by season only, for in-run resume, not cross-day).
POKECHAMDB_CACHE="${TMPDIR:-/tmp}/pokechamdb_cache"
rm -rf "$POKECHAMDB_CACHE"
# Singles: current-season data. Doubles: pokechamdb serves a
# singles-mirror under format=double for now, so the fetcher's format
# guard ABORTS the doubles write (exit 3) rather than clobbering the
# real doubles data we still carry. It auto-enables the day pokechamdb
# publishes genuine doubles. `|| true` so the guard-abort isn't fatal.
python3 tools/fetch_pokechamdb.py --rule 0 --cache "$POKECHAMDB_CACHE"
# Singles fill-in from champs.pokedb.tokyo: early in a season pokechamdb
# ranks far fewer species than pokedb, and the merge above strips the
# ranks of anything it didn't rank — so the fill has to run right
# after it, not at 13:00 with doubles, or the web shows the smaller
# table all morning. Same ban rules as tools/cron_doubles_refresh.sh:
# home IP only, ~30 s between requests, a 403 drops the marker file.
POKEDB_MARKER="/tmp/pokedb_blocked"
if [[ -f "$POKEDB_MARKER" ]]; then
  echo "pokedb blocked marker present — skipping singles fill"
else
  SEASON=$(python3 -c "import json,re; m=json.load(open('assets/champions_usage.json'))['_meta']['format']; print(re.search(r'M-(\d+)', m).group(1))")
  set +e
  python3 tools/fetch_pokedb_doubles.py --season "$SEASON" --rule 0 --only-missing \
    --sleep 30 --cache "/tmp/pokedb_cache_m${SEASON}_singles"
  rc=$?
  set -e
  if [[ $rc -eq 3 ]]; then
    date -u +"%Y-%m-%dT%H:%MZ blocked (HTTP 403/429)" > "$POKEDB_MARKER"
    echo "pokedb blocked during singles fill — wrote $POKEDB_MARKER"
  elif [[ $rc -ne 0 ]]; then
    echo "singles fill failed (rc=$rc) — keeping pokechamdb-only table"
  fi
fi
# Day-one entrants leave assets/champions_pending.json once both usage
# tables rank them (statistics take over as the source of presence).
python3 tools/prune_champions_pending.py
python3 tools/apply_champout_learnsets.py
# The app ships the inverse index (move → learners) as a prebuilt asset;
# rebuild it whenever learnsets.json may have changed, or the move dex
# shows yesterday's learners.
python3 tools/build_inverse_learnsets.py
# Champions-legal move allowlist (yakkun scrape). Low-churn — the move
# roster only shifts on a Champions patch — but re-running daily keeps
# it current for free. Self-aborts (non-zero, no write) if the scrape
# yields an implausibly small set, so a yakkun markup change can't ship
# a truncated allowlist that would hide legal moves.
python3 tools/fetch_champions_moves.py || \
  echo "champions moves refresh failed (non-fatal) — keeping existing allowlist"
# Champions-legal held-item allowlist, same ROM source (item table +
# English name text). Same self-abort on an implausibly short roster.
python3 tools/fetch_champions_items.py || \
  echo "champions items refresh failed (non-fatal) — keeping existing allowlist"
# Move-flag audit against the ROM (punch/sound/slice/contact …), but
# only when the ROM dump actually changed: patches are months apart,
# so compare champout's latest waza.json commit to the one we last
# audited and skip otherwise. Report only — a mismatch means a patch
# changed a flag; run `tools/audit_move_flags.py --apply` and ship it.
WAZA_SHA_FILE="$HOME/.cache/damage-calc/champout_waza_sha"
mkdir -p "$(dirname "$WAZA_SHA_FILE")"
WAZA_SHA=$(curl -sS --max-time 20 \
  "https://api.github.com/repos/projectpokemon/champout/commits?path=masterdata/waza.json&per_page=1" \
  | python3 -c "import json,sys; d=json.load(sys.stdin); print(d[0]['sha'] if d else '')" 2>/dev/null || true)
if [[ -n "$WAZA_SHA" && "$WAZA_SHA" != "$(cat "$WAZA_SHA_FILE" 2>/dev/null)" ]]; then
  echo "ROM move data changed (champout $WAZA_SHA) — auditing move flags"
  python3 tools/audit_move_flags.py || \
    echo "move flag audit found mismatches — see above"
  echo "$WAZA_SHA" > "$WAZA_SHA_FILE"
fi

if git diff --quiet assets/; then
  echo "No upstream changes — done."
  exit 0
fi

# Stage only the files this pipeline owns so a stray edit in the
# tree (somehow snuck in despite the reset above) can't tag along.
git add assets/champions_usage.json assets/champions_usage_doubles.json \
        assets/champions_moves.json assets/champions_items.json assets/learnsets.json assets/inverse_learnsets.json assets/champions_pending.json
git -c user.email="cron@home" -c user.name="home-cron" \
  commit -m "chore(data): daily auto-refresh ($(date -u +%Y-%m-%d))"
git push origin main
echo "Pushed refresh to main. GH Actions deploy-web will pick it up."
