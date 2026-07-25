#!/usr/bin/env bash
# Hub SessionEnd hook. Posts commits made during the session, then an AI
# summary of what the session was about (transcript stays local — only the
# generated text is sent, secrets redacted by the prompt).
# Needs env: HUB_URL, HUB_HOOK_KEY. Requires jq, curl, and the `claude` CLI.
set -euo pipefail

# Guard against recursion: the `claude -p` summary call below runs a real
# session and could re-fire this hook. The nested run inherits this var and
# exits immediately; a real shell never has it set.
[ -n "${HUB_HOOK_ACTIVE:-}" ] && exit 0
export HUB_HOOK_ACTIVE=1

payload=$(cat)
cwd=$(printf '%s' "$payload" | jq -r '.cwd // empty'); [ -z "$cwd" ] && cwd="$PWD"
sid=$(printf '%s' "$payload" | jq -r '.session_id // empty')
transcript=$(printf '%s' "$payload" | jq -r '.transcript_path // empty')

root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null || echo "$cwd")
project=$(basename "$root")
branch=$(git -C "$cwd" branch --show-current 2>/dev/null || true)

post() { # $1=json body
  curl -sS -m 20 -X POST "$HUB_URL/api/hook" \
    -H "authorization: Bearer $HUB_HOOK_KEY" \
    -H "content-type: application/json" -d "$1" >/dev/null || true
}

# 1. Commits made since session start.
state="${TMPDIR:-/tmp}/hub-$sid"
if [ -f "$state" ]; then
  start_head=$(cut -f3 "$state")
  if [ -n "$start_head" ]; then
    while IFS= read -r line; do
      [ -z "$line" ] && continue
      post "$(jq -nc --arg p "$project" --arg d "$line" \
             '{table:"activity",project:$p,kind:"commit",detail:$d}')"
    done < <(git -C "$cwd" log --pretty=format:'%h %s' "$start_head"..HEAD 2>/dev/null || true)
  fi
  rm -f "$state"
fi

# 2. Presence: mark session ended.
post "$(jq -nc --arg p "$project" '{table:"activity",project:$p,kind:"session_end"}')"

# 3. AI summary. ponytail: feeds the whole transcript to `claude -p`; if
#    transcripts ever blow past the context window, tail it here.
summary=""
if [ -n "$transcript" ] && [ -f "$transcript" ]; then
  # --bare skips hook/skill/MCP/CLAUDE.md auto-discovery: leaner, and a second
  # guard against this hook re-firing itself (claude -p runs a real session).
  summary=$(claude --bare -p 'Write a standup note (max 5 short lines) of what this Claude Code session accomplished — what was understood, decided, or fixed, not a list of files. NEVER include secrets, API keys, tokens, passwords, or env values; redact any you see. Output only the note.' \
    < "$transcript" 2>/dev/null || true)
fi
[ -z "$summary" ] && exit 0  # nothing to say; commits + presence already posted

post "$(jq -nc --arg p "$project" --arg s "$summary" --arg b "$branch" \
       '{table:"sessions",project:$p,summary:$s,branch:$b}')"
