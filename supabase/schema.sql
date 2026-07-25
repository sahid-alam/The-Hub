-- Hub v1 schema. Apply once via Supabase SQL editor or management API.

create table sessions (
  id bigint generated always as identity primary key,
  project text not null,
  person text not null,
  summary text not null,
  branch text,
  started_at timestamptz,
  ended_at timestamptz not null default now()
);

create table activity (
  id bigint generated always as identity primary key,
  project text not null,
  person text not null,
  kind text not null check (kind in ('commit', 'session_start', 'session_end', 'prompt', 'done')),
  detail text,
  created_at timestamptz not null default now()
);

-- RLS: logged-in founders can read; nobody writes through the API.
-- Writes go through the Next.js /api routes using the service role key,
-- gated by per-person hook keys held in local env (per SPEC security section).
alter table sessions enable row level security;
alter table activity enable row level security;

create policy "authenticated read" on sessions for select to authenticated using (true);
create policy "authenticated read" on activity for select to authenticated using (true);

-- Live feed. NOTE: the app currently polls (Supabase Realtime doesn't verify
-- this project's ES256 JWTs on the websocket). Kept in the publication so a
-- swap back to postgres_changes is a client-only change if that's ever fixed.
alter publication supabase_realtime add table sessions, activity;
