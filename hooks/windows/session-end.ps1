# Hub SessionEnd hook (Windows / PowerShell). Posts commits made during the
# session, then an AI summary of what the session was about (transcript stays
# local — only the generated text is sent, secrets redacted by the prompt).
# Needs env: HUB_URL, HUB_HOOK_KEY. Requires git and the `claude` CLI.

if ($env:HUB_HOOK_ACTIVE) { exit 0 }
$env:HUB_HOOK_ACTIVE = '1'

$ErrorActionPreference = 'SilentlyContinue'
$raw = [Console]::In.ReadToEnd()
try { $p = $raw | ConvertFrom-Json } catch { $p = $null }

$cwd = $p.cwd; if (-not $cwd) { $cwd = (Get-Location).Path }
$sid = $p.session_id
$transcript = $p.transcript_path

$root = git -C $cwd rev-parse --show-toplevel 2>$null
if (-not $root) { $root = $cwd }
$project = Split-Path $root -Leaf
$branch = git -C $cwd branch --show-current 2>$null

function Send-Hub($obj) {
  $json = $obj | ConvertTo-Json -Compress
  $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
  try {
    Invoke-RestMethod -Uri "$($env:HUB_URL)/api/hook" -Method Post -TimeoutSec 20 `
      -Headers @{ Authorization = "Bearer $($env:HUB_HOOK_KEY)" } `
      -ContentType 'application/json; charset=utf-8' -Body $bytes | Out-Null
  } catch {}
}

# 1. Commits made since session start.
$state = Join-Path $env:TEMP "hub-$sid"
if (Test-Path $state) {
  $parts = (Get-Content -Raw $state) -split "`t"
  $startHead = $parts[2]
  if ($startHead) {
    $log = git -C $cwd log --pretty=format:'%h %s' "$startHead..HEAD" 2>$null
    foreach ($line in $log) {
      if ($line) { Send-Hub @{ table = 'activity'; project = $project; kind = 'commit'; detail = $line } }
    }
  }
  Remove-Item $state -ErrorAction SilentlyContinue
}

# 2. Presence: mark session ended.
Send-Hub @{ table = 'activity'; project = $project; kind = 'session_end' }

# 3. AI summary. --bare skips hook/skill/MCP/CLAUDE.md discovery: leaner, and a
#    second guard against this hook re-firing itself.
$summary = ''
if ($transcript -and (Test-Path $transcript)) {
  $prompt = 'Write a standup note (max 5 short lines) of what this Claude Code session accomplished - what was understood, decided, or fixed, not a list of files. NEVER include secrets, API keys, tokens, passwords, or env values; redact any you see. Output only the note.'
  try { $summary = (Get-Content -Raw $transcript | claude --bare -p $prompt) } catch { $summary = '' }
}
if (-not $summary) { exit 0 }  # nothing to say; commits + presence already posted

Send-Hub @{ table = 'sessions'; project = $project; summary = $summary; branch = $branch }
