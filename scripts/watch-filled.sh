#!/usr/bin/env bash
# Companion to poll-mock-draft.sh: report how many pre-allocated pick slots
# have a real playerId (i.e. an actual pick has landed).
set -uo pipefail
LEAGUE_ID="${1:?leagueId}"; SEASON="${2:-2026}"; INTERVAL="${3:-5}"; DURATION="${4:-2700}"
BASE="https://lm-api-reads.fantasy.espn.com/apis/v3/games/ffl/seasons/${SEASON}/segments/0/leagues/${LEAGUE_ID}"
UA='Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 Chrome/126.0 Safari/537.36'
START=$(date +%s); LAST="init"
while :; do
  E=$(( $(date +%s) - START )); [ "$E" -ge "$DURATION" ] && break
  J=$(curl -sS -H "User-Agent: $UA" -H 'Accept: application/json' "${BASE}?view=mDraftDetail" 2>/dev/null)
  read -r FILLED TOTAL INPROG DRAFTED <<<"$(printf '%s' "$J" | jq -r '
    [([.draftDetail.picks[]? | select(.playerId != -1)] | length),
     (.draftDetail.picks // [] | length),
     (.draftDetail.inProgress | if . == null then "absent" else tostring end),
     (.draftDetail.drafted    | if . == null then "absent" else tostring end)] | @tsv' 2>/dev/null || echo '? ? ? ?')"
  KEY="${FILLED}|${INPROG}|${DRAFTED}"
  if [ "$KEY" != "$LAST" ]; then
    echo "t+${E}s  filled=${FILLED}/${TOTAL}  inProgress=${INPROG} drafted=${DRAFTED}  <- CHANGED"
    LAST="$KEY"
  fi
  sleep "$INTERVAL"
done
echo "watch done: final state=${LAST}"
