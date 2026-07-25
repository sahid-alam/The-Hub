#!/usr/bin/env bash
# Hub UserPromptSubmit hook. Posts "what was asked" to the live feed, secrets
# redacted (SPEC: the feed must never contain secrets). Only fires in a git
# repo — throwaway/home-dir sessions aren't tracked projects.
# IMPORTANT: prints NOTHING to stdout — a UserPromptSubmit hook's stdout is
# injected into the model's context. Always exits 0.
# Needs env: HUB_URL, HUB_HOOK_KEY. Requires jq, curl, perl.
set -uo pipefail

# Recursion guard: session-end/stop shell out to `claude -p`, which submits a
# prompt and could re-fire this. The nested run inherits this and exits early.
[ -n "${HUB_HOOK_ACTIVE:-}" ] && exit 0

payload=$(cat)
cwd=$(printf '%s' "$payload" | jq -r '.cwd // empty'); [ -z "$cwd" ] && cwd="$PWD"
prompt=$(printf '%s' "$payload" | jq -r '.prompt // empty')

# Tracked projects only.
git -C "$cwd" rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0
[ -z "$prompt" ] && exit 0

root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null || echo "$cwd")
project=$(basename "$root")

# Redact common secret shapes, then cap length. ponytail: regex redaction with
# a known ceiling — may over-redact long tokens; widen patterns if a real
# secret shape slips through. Safety over completeness.
detail=$(printf '%s' "$prompt" | perl -pe '
  s/\bBearer\s+[A-Za-z0-9._~+\/-]+=*/Bearer <redacted>/gi;
  s/\bsk-[A-Za-z0-9._-]{8,}/<redacted>/g;
  s/\bAKIA[0-9A-Z]{12,}/<redacted>/g;
  s/\bgh[posru]_[A-Za-z0-9]{20,}/<redacted>/g;
  s/((?i:secret|token|api[_-]?key|passwo?r?d|pwd|access[_-]?key)[A-Za-z0-9_]*\s*[:=]\s*)\S+/${1}<redacted>/g;
  s/[A-Za-z0-9+\/_-]{40,}={0,2}/<redacted>/g;
' | tr '\n' ' ' | cut -c1-500)

curl -sS -m 5 -X POST "$HUB_URL/api/hook" \
  -H "authorization: Bearer $HUB_HOOK_KEY" \
  -H "content-type: application/json" \
  -d "$(jq -nc --arg p "$project" --arg d "$detail" \
       '{table:"activity",project:$p,kind:"prompt",detail:$d}')" \
  >/dev/null 2>&1 || true

exit 0
