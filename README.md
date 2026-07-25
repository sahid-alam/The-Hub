# Hub

Mission Control for our projects — a live dashboard showing who's working on what right now, AI-written summaries of each work session, and a realtime commit feed. Built for two people in two different homes to stay in sync beyond just `git pull`.

**Status:** v1 built. See [docs/SPEC.md](docs/SPEC.md).

## Stack

Next.js + Vercel (free) · Supabase (Postgres + magic-link auth, free) · Claude Code hooks as the data source. $0/month. The live feed polls every 4s (see [docs/SPEC.md](docs/SPEC.md) for why not Realtime).

## Setup

### 1. Supabase
1. Create a free project at supabase.com.
2. In the SQL editor, run [`supabase/schema.sql`](supabase/schema.sql) (two tables, RLS read-only for logged-in users, Realtime enabled).
3. Copy `.env.example` to `.env.local` and fill in the URL + keys from **Project Settings → API**. Put both founders' emails in `HUB_ALLOWED_EMAILS`, and set a long random string for each `HUB_HOOK_KEY_*`.

### 2. App
```bash
npm install
npm run dev        # http://localhost:3000
```
Sign in with an allowlisted email → magic link. Deploy with `vercel` (set the same env vars in the Vercel project). Set Supabase Auth → URL Configuration → Site URL to the deployed origin.

### 3. Hooks (each person, once)
```bash
cp hooks/session-start.sh hooks/session-end.sh ~/.claude/hooks/
chmod +x ~/.claude/hooks/session-*.sh
```
Merge [`hooks/settings.example.json`](hooks/settings.example.json) into `~/.claude/settings.json`, then in your shell profile:
```bash
export HUB_URL="https://your-hub.vercel.app"
export HUB_HOOK_KEY="your-personal-key"   # matches one HUB_HOOK_KEY_* in the app env
```
Requires `jq`, `curl`, and the `claude` CLI on PATH. Start a Claude Code session in a git repo → your card lights up; end it → a summary posts. Raw transcripts never leave your machine — only the generated summary text.
