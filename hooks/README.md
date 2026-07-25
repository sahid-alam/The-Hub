# Setting up the Hub hooks

This is the part that makes your Hub cards and feed fill up **by themselves**. You set it up once on your laptop and then forget about it.

## Why bother?

Hub's whole point is: "what is the other person working on right now, and what did they figure out?" — without anyone typing status updates.

These four tiny scripts do that for you. Every time you use Claude Code in a git project:

- **When you start** → your card on Hub lights up green ("Sahid · BullSense · main").
- **Every prompt you send** → posts to the feed as a `prompt` item ("what I asked").
- **Every time Claude finishes a turn** → posts a `done` item (a short AI-written summary of what that turn accomplished) plus any `commit` you made — live, as you work.
- **When you stop** → Hub posts a final session summary and your card goes back to offline.

You type nothing extra. It happens in the background. If Hub is down or slow, it silently does nothing — it can never break your actual Claude Code session.

**Your privacy is safe:** the full chat transcript never leaves your machine — only generated summary text is sent. Prompt items are scrubbed for common secret shapes (keys, tokens, `Bearer …`, `KEY=…`) before sending, and the summary prompt tells the AI to redact any secrets it sees.

> **Heads up on cost:** the `done` summary runs a `claude -p` call after *every* turn, in *any* git repo on your machine — a few seconds' pause per turn plus a Claude call. That's the price of live per-turn context. If it's too noisy or costly, remove the `Stop` hook (below) and you keep just start / prompt / final-summary.

## What you need first

Three tools on your computer (open Terminal and check):

```bash
jq --version      # if "command not found" → brew install jq
curl --version    # already on every Mac
claude --version  # the Claude Code CLI, you already have it
```

## How to set it up (5 minutes, once)

### Step 1 — Copy the four scripts

```bash
mkdir -p ~/.claude/hooks
cp ~/Developer/Personal/hub/hooks/{session-start,session-end,user-prompt,stop}.sh ~/.claude/hooks/
chmod +x ~/.claude/hooks/*.sh
```

(`mkdir -p` makes the folder if it doesn't exist yet. `chmod +x` just means "allow these files to run.")

### Step 2 — Tell Claude Code to run them

Open your Claude Code settings file:

```bash
open -e ~/.claude/settings.json
```

Copy the `"hooks"` block from [settings.example.json](settings.example.json) into it. If your settings file already has other stuff, just add the `"hooks"` section alongside it (don't delete what's there). It should end up looking like:

```json
{
  "hooks": {
    "SessionStart": [
      { "matcher": "startup|resume",
        "hooks": [{ "type": "command", "command": "$HOME/.claude/hooks/session-start.sh" }] }
    ],
    "UserPromptSubmit": [
      { "matcher": "",
        "hooks": [{ "type": "command", "command": "$HOME/.claude/hooks/user-prompt.sh" }] }
    ],
    "Stop": [
      { "matcher": "",
        "hooks": [{ "type": "command", "command": "$HOME/.claude/hooks/stop.sh" }] }
    ],
    "SessionEnd": [
      { "matcher": "",
        "hooks": [{ "type": "command", "command": "$HOME/.claude/hooks/session-end.sh" }] }
    ]
  }
}
```

Save and close. (Don't want the per-turn AI summary? Just leave out the `Stop` block.)

### Step 3 — Set your two secret settings

The scripts need to know **where** to send data and **who you are**. Open your shell profile:

```bash
open -e ~/.zshrc
```

Add these two lines at the bottom:

```bash
export HUB_URL="https://hub-sooty-theta.vercel.app"
export HUB_HOOK_KEY="paste-your-personal-key-here"
```

- **HUB_URL** is the same for both of you (the deployed Hub).
- **HUB_HOOK_KEY** is *your own* key — this is how Hub knows a post is from you and not the other person. **Never share it or commit it.**
  - Sahid: use the `HUB_HOOK_KEY_SAHID` value from the project's `.env` file.
  - Ansh: use the `HUB_HOOK_KEY_ANSH` value (Sahid will send it to you privately).

Save, then **open a new Terminal window** so the settings take effect.

## Check that it works

Run the start script by hand, pretending you opened a session in the current folder:

```bash
# lights your card green
echo '{"cwd":"'"$PWD"'","session_id":"test123"}' | ~/.claude/hooks/session-start.sh
# posts a "prompt" feed item (must be run inside a git repo)
echo '{"cwd":"'"$PWD"'","prompt":"hello from the setup test"}' | ~/.claude/hooks/user-prompt.sh
rm -f "${TMPDIR:-/tmp}/hub-test123"
```

Now open **https://hub-sooty-theta.vercel.app** — within a few seconds your card should turn green and a `prompt` item should appear in the feed. 🎉

If it did, you're done. From now on, just use Claude Code normally inside any git project — Hub keeps itself up to date on its own.

---

## On Windows instead?

The steps above are for macOS/Linux (the `.sh` scripts). Windows can't run those directly, so use the PowerShell versions in [windows/](windows/). (If you use **WSL** or **Git Bash**, ignore this section — the `.sh` scripts work there with the instructions above.)

> **Note:** the PowerShell versions currently cover only **session start / end** (green card + final summary). The per-turn `prompt` / `done` / live `commit` items are macOS/Linux-only for now. Use WSL or Git Bash if you want the full live feed on Windows.

### What you need
- **git** — https://git-scm.com/download/win
- **PowerShell** — already on Windows.
- **claude** CLI — you already have it.
- (No `jq` needed — PowerShell reads JSON on its own.)

### Step 1 — Copy the two scripts

In PowerShell:

```powershell
mkdir "$env:USERPROFILE\.claude\hooks" -Force
copy "$env:USERPROFILE\Developer\Personal\hub\hooks\windows\*.ps1" "$env:USERPROFILE\.claude\hooks\"
```

(Adjust the source path if you cloned the repo somewhere else.)

### Step 2 — Tell Claude Code to run them

Open `%USERPROFILE%\.claude\settings.json` in a text editor and merge in the `"hooks"` block from [windows/settings.example.json](windows/settings.example.json) (it invokes the scripts through PowerShell). If the file already has other settings, add `"hooks"` alongside them.

### Step 3 — Set your two settings

In PowerShell (these persist for new terminals):

```powershell
setx HUB_URL "https://hub-sooty-theta.vercel.app"
setx HUB_HOOK_KEY "paste-your-personal-key-here"
```

Same rules as before: `HUB_URL` is shared; `HUB_HOOK_KEY` is *your own* key (`HUB_HOOK_KEY_SAHID` or `HUB_HOOK_KEY_ANSH` from the project `.env`), never shared or committed. **Close and reopen your terminal** so `setx` takes effect.

### Check it works

```powershell
'{"cwd":"' + (Get-Location).Path.Replace('\','/') + '","session_id":"test123"}' | powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\.claude\hooks\session-start.ps1"
Remove-Item "$env:TEMP\hub-test123" -ErrorAction SilentlyContinue
```

(The test pipes JSON to a child `powershell` process — the same way Claude Code feeds the hook its data on stdin.)

Then open **https://hub-sooty-theta.vercel.app** — your card should light up within a few seconds. 🎉

---

## If something's off

- **Card didn't light up?** Check `echo $HUB_URL` and `echo $HUB_HOOK_KEY` in your new terminal both print values. If they're empty, Step 3 didn't take — reopen the terminal.
- **"jq: command not found"?** Run `brew install jq`.
- **Nothing on the feed after a real session?** The summary needs the `claude` CLI to be on your PATH; run `claude --version` to confirm.
- The scripts only post from **git repositories** — Hub tracks projects, and a project is a git repo.
