#!/usr/bin/env bash
# Hub SessionStart hook. Posts "now working" and records the session's
# starting commit so session-end can list what got committed.
# Needs env: HUB_URL, HUB_HOOK_KEY (this person's key). Requires jq, curl.
set -euo pipefail

# Guard against recursion: session-end shells out to `claude -p`, which runs a
# real session and could re-fire these hooks. The nested run inherits this var
# and exits immediately; a real shell never has it set.
[ -n "${HUB_HOOK_ACTIVE:-}" ] && exit 0
export HUB_HOOK_ACTIVE=1

payload=$(cat)
cwd=$(printf '%s' "$payload" | jq -r '.cwd // empty'); [ -z "$cwd" ] && cwd="$PWD"
sid=$(printf '%s' "$payload" | jq -r '.session_id // empty')

root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null || echo "$cwd")
project=$(basename "$root")
branch=$(git -C "$cwd" branch --show-current 2>/dev/null || true)
head=$(git -C "$cwd" rev-parse HEAD 2>/dev/null || true)

# Stash session start state for session-end (commit diffing).
[ -n "$sid" ] && printf '%s\t%s\t%s\n' "$cwd" "$branch" "$head" \
  > "${TMPDIR:-/tmp}/hub-$sid"

detail="$project"; [ -n "$branch" ] && detail="$project · $branch"
curl -sS -m 10 -X POST "$HUB_URL/api/hook" \
  -H "authorization: Bearer $HUB_HOOK_KEY" \
  -H "content-type: application/json" \
  -d "$(jq -nc --arg p "$project" --arg d "$detail" \
       '{table:"activity",project:$p,kind:"session_start",detail:$d}')" \
  >/dev/null || true
