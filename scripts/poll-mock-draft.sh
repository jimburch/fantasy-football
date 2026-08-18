#!/usr/bin/env bash
# Task #11 — poll ESPN's REST views against a LIVE mock draft.
#
# Usage:
#   ./scripts/poll-mock-draft.sh <leagueId> [seasonId] [intervalSeconds] [durationSeconds]
#
# Auth (optional — the run deliberately tests both):
#   ESPN_S2=... SWID='{...}' ./scripts/poll-mock-draft.sh 123456
#
# Every response is written verbatim to docs/research/raw/ so the payloads survive the mock.

set -uo pipefail

LEAGUE_ID="${1:?leagueId required (from the draft-room URL)}"
SEASON="${2:-2026}"
INTERVAL="${3:-3}"
DURATION="${4:-1200}"

BASE="https://lm-api-reads.fantasy.espn.com/apis/v3/games/ffl/seasons/${SEASON}/segments/0/leagues/${LEAGUE_ID}"
OUT="docs/research/raw/mock-${LEAGUE_ID}"
mkdir -p "$OUT"

UA='Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Safari/537.36'

# fetch <view> <authed:yes|no> <tag>
fetch() {
  local view="$1" authed="$2" tag="$3"
  local -a args=(-sS -o "$OUT/${tag}.json" -w '%{http_code}' -H "User-Agent: $UA" -H 'Accept: application/json')
  if [ "$authed" = yes ]; then
    args+=(-H "Cookie: espn_s2=${ESPN_S2:-}; SWID=${SWID:-}")
  fi
  curl "${args[@]}" "${BASE}?view=${view}" 2>/dev/null
}

# --- Step 0: one-shot probe of every view, authed and unauthed (question 4 + 5) ---
echo "== probe: league ${LEAGUE_ID}, season ${SEASON} =="
for view in mDraftDetail mSettings mTeam mRoster; do
  for authed in no yes; do
    [ "$authed" = yes ] && [ -z "${ESPN_S2:-}" ] && { echo "  ${view} authed=yes   SKIPPED (no ESPN_S2 in env)"; continue; }
    code=$(fetch "$view" "$authed" "probe-${view}-auth-${authed}")
    size=$(wc -c <"$OUT/probe-${view}-auth-${authed}.json" | tr -d ' ')
    echo "  ${view} authed=${authed}   HTTP ${code}  ${size}B"
  done
done

# --- Step 1: poll mDraftDetail while the mock runs (questions 2 + 3) ---
AUTHED=no; [ -n "${ESPN_S2:-}" ] && AUTHED=yes
LOG="$OUT/poll-log.tsv"
printf 'elapsed_s\thttp\tinProgress\tdrafted\tfilledPicks\tsha\n' >"$LOG"
echo "== polling mDraftDetail every ${INTERVAL}s for ${DURATION}s (authed=${AUTHED}) -> ${LOG} =="

START=$(date +%s); LAST_SHA=""; N=0
while :; do
  NOW=$(date +%s); ELAPSED=$((NOW - START))
  [ "$ELAPSED" -ge "$DURATION" ] && break
  N=$((N + 1))
  SNAP=$(printf 'poll-%04d' "$N")
  CODE=$(fetch mDraftDetail "$AUTHED" "$SNAP")
  F="$OUT/${SNAP}.json"

  # NB: do not use jq's `//` here — it treats `false` as absent, so inProgress=false
  # would render identically to a missing field and hide the false->true transition.
  IN_PROGRESS=$(jq -r '.draftDetail.inProgress | if . == null then "absent" else tostring end' "$F" 2>/dev/null || echo '?')
  DRAFTED=$(jq -r '.draftDetail.drafted | if . == null then "absent" else tostring end' "$F" 2>/dev/null || echo '?')
  # `picks` is pre-allocated to full length before the draft, so its length is NOT progress.
  # Count slots with a real playerId instead.
  PICKS=$(jq -r '[(.draftDetail.picks // [])[] | select(.playerId != -1)] | length' "$F" 2>/dev/null || echo '?')
  SHA=$(jq -cS '.draftDetail // {}' "$F" 2>/dev/null | shasum | cut -c1-12)

  printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$ELAPSED" "$CODE" "$IN_PROGRESS" "$DRAFTED" "$PICKS" "$SHA" >>"$LOG"
  # Keep only snapshots where draftDetail actually changed — the rest are noise.
  if [ "$SHA" = "$LAST_SHA" ]; then rm -f "$F"; else
    echo "  t+${ELAPSED}s  HTTP ${CODE}  inProgress=${IN_PROGRESS} drafted=${DRAFTED} picks=${PICKS}  <- CHANGED"
    LAST_SHA="$SHA"
  fi
  sleep "$INTERVAL"
done

echo "== done. distinct draftDetail states seen: $(cut -f6 "$LOG" | tail -n +2 | sort -u | wc -l | tr -d ' ') =="
echo "== max filled picks seen: $(cut -f5 "$LOG" | tail -n +2 | sort -n | tail -1) =="
