# Hub

Mission Control for our projects — a live dashboard showing who's working on what right now, AI-written summaries of each work session, and a realtime commit feed. Built for two people in two different homes to stay in sync beyond just `git pull`.

**Status:** spec'd, not yet built. See [docs/SPEC.md](docs/SPEC.md).

## Getting started (for the humans)

Open this folder in Claude Code and say:

> Read the spec and scaffold v1.

CLAUDE.md auto-loads and points Claude at the spec; it will propose a build plan and go.

## Stack

Next.js + Vercel (free) · Supabase (Postgres + Realtime + auth, free) · Claude Code hooks as the data source. $0/month.
