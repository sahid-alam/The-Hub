#!/usr/bin/env bash
# Hub Stop hook. Fires when Claude finishes a turn. Posts (1) any commits made
# since the last turn and (2) an AI summary of what the turn accomplished.
# Git repos only. Silent stdout, always exits 0.
# Needs env: HUB_URL, HUB_HOOK_KEY. Requires jq, curl, and the `claude` CLI.
set -uo pipefail

# Recursion guard: the `claude -p` summary below runs a real session and could
# re-fire this hook. Exporting the flag BEFORE that call makes the nested run
# inherit it and exit here immediately. Load-bearing — Stop fires every turn.
[ -n "${HUB_HOOK_ACTIVE:-}" ] && exit 0
export HUB_HOOK_ACTIVE=1

payload=$(cat)
cwd=$(printf '%s' "$payload" | jq -r '.cwd // empty'); [ -z "$cwd" ] && cwd="$PWD"
sid=$(printf '%s' "$payload" | jq -r '.session_id // empty')
transcript=$(printf '%s' "$payload" | jq -r '.transcript_path // empty')

git -C "$cwd" rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0
root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null || echo "$cwd")
project=$(basename "$root")
branch=$(git -C "$cwd" branch --show-current 2>/dev/null || true)
head=$(git -C "$cwd" rev-parse HEAD 2>/dev/null || true)

post() { # $1=json body
  curl -sS -m 15 -X POST "$HUB_URL/api/hook" \
    -H "authorization: Bearer $HUB_HOOK_KEY" \
    -H "content-type: application/json" -d "$1" >/dev/null 2>&1 || true
}

# 1. Commits since the last turn. The state file (seeded by session-start) holds
#    the last-posted HEAD in field 3; advance it here so session-end doesn't
#    re-post the same commits.
state="${TMPDIR:-/tmp}/hub-$sid"
if [ -f "$state" ] && [ -n "$head" ]; then
  last=$(cut -f3 "$state")
  if [ -n "$last" ] && [ "$last" != "$head" ]; then
    while IFS= read -r line; do
      [ -z "$line" ] && continue
      post "$(jq -nc --arg p "$project" --arg d "$line" \
             '{table:"activity",project:$p,kind:"commit",detail:$d}')"
    done < <(git -C "$cwd" log --pretty=format:'%h %s' "$last"..HEAD 2>/dev/null || true)
    printf '%s\t%s\t%s\n' "$cwd" "$branch" "$head" > "$state"
  fi
elif [ -n "$head" ]; then
  # No baseline (e.g. resumed session) — seed it, don't backfill old commits.
  printf '%s\t%s\t%s\n' "$cwd" "$branch" "$head" > "$state"
fi

# 2. AI summary of what this turn did. --bare skips hook/skill/MCP discovery, so
#    the nested run stays lean and can't re-fire hub hooks.
[ -n "$transcript" ] && [ -f "$transcript" ] || exit 0
summary=$(claude --bare -p 'Summarize ONLY the most recent exchange in this Claude Code session (the last user request and what was just done in response) as a standup note, max 3 short lines. What was understood, decided, or changed — not a list of files. NEVER include secrets, API keys, tokens, passwords, or env values; redact any you see. Output only the note.' \
  < "$transcript" 2>/dev/null || true)
[ -z "$summary" ] && exit 0

post "$(jq -nc --arg p "$project" --arg d "$summary" \
       '{table:"activity",project:$p,kind:"done",detail:$d}')"
exit 0
