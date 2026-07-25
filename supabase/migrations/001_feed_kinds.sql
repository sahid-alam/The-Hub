-- Add per-turn feed kinds ('prompt', 'done') to activity.kind.
-- The original CHECK is auto-named activity_kind_check; verify with \d activity
-- if this errors on a differently-named constraint.
alter table activity drop constraint activity_kind_check;
alter table activity add constraint activity_kind_check
  check (kind in ('commit', 'session_start', 'session_end', 'prompt', 'done'));
