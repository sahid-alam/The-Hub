# Hub SessionStart hook (Windows / PowerShell). Posts "now working" and records
# the session's starting commit so session-end can list what got committed.
# Needs env: HUB_URL, HUB_HOOK_KEY (this person's key). Requires git.
# PowerShell parses the JSON natively, so no jq needed.

# Guard against recursion: session-end shells out to `claude`, which runs a real
# session and could re-fire these hooks. The nested run inherits this var and
# exits immediately; a real shell never has it set.
if ($env:HUB_HOOK_ACTIVE) { exit 0 }
$env:HUB_HOOK_ACTIVE = '1'

$ErrorActionPreference = 'SilentlyContinue'
$raw = [Console]::In.ReadToEnd()
try { $p = $raw | ConvertFrom-Json } catch { $p = $null }

$cwd = $p.cwd; if (-not $cwd) { $cwd = (Get-Location).Path }
$sid = $p.session_id

$root = git -C $cwd rev-parse --show-toplevel 2>$null
if (-not $root) { $root = $cwd }
$project = Split-Path $root -Leaf
$branch = git -C $cwd branch --show-current 2>$null
$head = git -C $cwd rev-parse HEAD 2>$null

# Stash session start state for session-end (commit diffing).
if ($sid) {
  "$cwd`t$branch`t$head" | Set-Content -NoNewline -Encoding UTF8 -Path (Join-Path $env:TEMP "hub-$sid")
}

$detail = $project
if ($branch) { $detail = "$project - $branch" }

$body = @{ table = 'activity'; project = $project; kind = 'session_start'; detail = $detail } | ConvertTo-Json -Compress
$bytes = [System.Text.Encoding]::UTF8.GetBytes($body)
try {
  Invoke-RestMethod -Uri "$($env:HUB_URL)/api/hook" -Method Post -TimeoutSec 10 `
    -Headers @{ Authorization = "Bearer $($env:HUB_HOOK_KEY)" } `
    -ContentType 'application/json; charset=utf-8' -Body $bytes | Out-Null
} catch {}
