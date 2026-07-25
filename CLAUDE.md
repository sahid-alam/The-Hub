# Hub — Mission Control

Personal "who's working on what, right now, and what did they figure out" dashboard for Sahid + Ansh, across all their projects. Live presence + AI session summaries + commit feed. Standalone app — BullSense etc. are *tracked by* it, never coupled to it.

## First session in this repo

Read [docs/SPEC.md](docs/SPEC.md) fully before writing any code — it is the source of truth (vision, v1 architecture, security requirements, and the explicit v1 exclusions). Then propose a short build plan and start scaffolding.

## Conventions

- **Lazy by default:** smallest thing that works. No abstractions for one caller, no config for constants, no dependency for what a few lines do. The SPEC's "deferred" list is binding — don't build those.
- **Stack:** Next.js (App Router) + Vercel free tier + Supabase (Postgres, Realtime, magic-link auth). $0/month is a hard constraint.
- **Security is not deferred:** all writes behind auth/RLS; hook keys live in local env only; session summaries are generated text only — raw transcripts never leave a machine and secrets never appear in summaries.
- **Verify live, not just typecheck:** a feature is done when it's seen working against real Supabase/Vercel, same discipline as BullSense.
- Update this file and SPEC.md when decisions change — the repo is the shared brain between the two founders' separate machines (that's the whole point of this app).
