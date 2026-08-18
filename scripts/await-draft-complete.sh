#!/usr/bin/env bash
# Watch a league's draftDetail until the draft completes, then report whether
# picks retro-populate. Verifies the "post-draft reconciliation source" claim.
set -uo pipefail
LG="${1:?leagueId}"; SEASON="${2:-2026}"; INTERVAL="${3:-10}"; DURATION="${4:-3000}"
URL="https://lm-api-reads.fantasy.espn.com/apis/v3/games/ffl/seasons/${SEASON}/segments/0/leagues/${LG}?view=mDraftDetail"
UA='Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 Chrome/126.0 Safari/537.36'
OUT="docs/research/raw/mock-${LG}"; mkdir -p "$OUT"
START=$(date +%s); LAST="init"
while :; do
  E=$(( $(date +%s) - START )); [ "$E" -ge "$DURATION" ] && { echo "timeout at t+${E}s, last=${LAST}"; break; }
  J=$(curl -sS -H "User-Agent: $UA" -H 'Accept: application/json' "$URL" 2>/dev/null)
  read -r F IP DR <<<"$(printf '%s' "$J" | jq -r '[([.draftDetail.picks[]?|select(.playerId != -1)]|length),
    (.draftDetail.inProgress|if .==null then "absent" else tostring end),
    (.draftDetail.drafted|if .==null then "absent" else tostring end)]|@tsv' 2>/dev/null || echo '? ? ?')"
  K="${F}|${IP}|${DR}"
  if [ "$K" != "$LAST" ]; then
    echo "t+${E}s filled=${F}/160 inProgress=${IP} drafted=${DR} <- CHANGED"
    LAST="$K"
  fi
  # Terminal condition: league deleted. Mock leagues are torn down at draft end
  # (HTTP 404 LEAGUE_NOT_FOUND_DELETED), so this fires before completion ever does.
  # Treat it as terminal, NOT as a transient network error to retry.
  if [ "$IP" = "absent" ] && printf '%s' "$J" | grep -q 'LEAGUE_NOT_FOUND_DELETED'; then
    printf '%s' "$J" > "$OUT/post-draft-deleted.json"
    echo "LEAGUE DELETED at t+${E}s (mock torn down) -- post-draft state is unobservable on a mock"
    break
  fi
  # Terminal condition: draft finished. Capture final payload and stop.
  if [ "$IP" = "false" ] && [ "$DR" = "true" ]; then
    printf '%s' "$J" > "$OUT/post-draft-final.json"
    echo "DRAFT COMPLETE: filled=${F}/160 -> post-draft population $([ "$F" -gt 0 ] && echo CONFIRMED || echo 'DID NOT HAPPEN')"
    break
  fi
  sleep "$INTERVAL"
done
