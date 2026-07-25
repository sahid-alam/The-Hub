# Hub — v1 Spec

*Distilled from the founding conversation (2026-07-15, in the BullSense Claude project). This is the source of truth for what v1 is and is not.*

## The vision

A personal **Mission Control** web app — a standalone hub (NOT part of BullSense or any one project) that is the shared window into all projects Sahid and Ansh work on. For each project and each person it shows:

1. **Presence** — who is active right now, on which project, which branch/files. Auto-fed from Claude Code hooks + git. Zero typing.
2. **Context, not just activity** — the differentiator. Not "Sahid edited `store.ts`," but an AI-written summary of what the work session was actually about: *"Fixed two magnitude bugs in the India backtest: universe pagination and position sizing. PF corrected from 0.22 to 0.64."* Reads like a teammate's standup notes, written automatically.
3. **A live feed** — session summaries + commits, per project, updating in real time (no refresh), so two people in different homes can watch each other work.

BullSense is the *first tracked project*, not the home. More projects get added later — this is a personal OS for "what's happening across everything I build, and who's doing it." Scale later; v1 is two people.

## Why session summaries are the core

Git tells you *what changed*. Slack tells you *what someone typed*. A Claude Code session summary tells you *what was understood and decided*. Both founders work through Claude Code, so summaries can be generated automatically at session end and posted to the hub. That's the insight everything else hangs off.

## v1 architecture ($0/month, matches the BullSense stack philosophy)

- **Next.js app on Vercel free tier.** One page: projects down the side, live person-cards + chronological feed (summaries interleaved with commits) in the middle.
- **Supabase** (own project, free tier) for Postgres + magic-link auth. The "live" part is a 4s client poll, not Realtime: this project's ES256 JWTs aren't verified by Supabase Realtime on the websocket (verified live 2026-07-24), so `postgres_changes` never reaches an authenticated subscriber. Polling the already-working authenticated REST path is simpler and $0; tables stay in the `supabase_realtime` publication so it's a client-only swap back if that's ever fixed.
- **Two tables:**
  - `sessions` — project, person, summary, branch, started_at, ended_at
  - `activity` — project, person, kind ('commit' | 'session_start' | 'session_end' | ...), detail, created_at
- **Two tiny Claude Code hooks** each person installs once (in `~/.claude/settings.json`):
  - session-start → POST "Sahid is now working on BullSense, branch main" to `activity`
  - session-end/Stop → generate a ~5-line session summary → POST to `sessions`
- **Auth:** Supabase magic-link, two accounts (Sahid, Ansh). This is private work narrative — never public, never anon-writable.

## Security (non-negotiable even in v1)

- Writes require auth (RLS). The hooks authenticate with a per-person key kept in local env, never committed.
- Summaries must never contain secrets. The summary-generating hook prompt must instruct redaction of keys/tokens, and transcripts themselves are NEVER uploaded — only the generated summary text.

## Explicitly deferred (do not build in v1)

- Manual status notes ("don't touch store.ts") — add later if missed
- Multi-team / more than 2 users, roles, invites
- Mobile app, notifications
- Per-file live cursors / editor presence
- Uploading or viewing raw chat transcripts (rejected in the founding conversation: huge, noisy, and they contain secrets)

## Exit bar for v1

Both machines have the hooks installed; each person opens the deployed URL and sees, live, the other's current session and a feed of real summaries + commits from at least one real project (BullSense).
