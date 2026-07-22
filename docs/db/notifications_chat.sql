-- MINI-PAW · Notifications + Chat (realtime) schema
-- Run in Supabase SQL editor.

-- 1) Chat: read tracking on existing messages table
alter table public.messages
  add column if not exists is_read boolean not null default false;

-- 2) In-app notifications feed.
--    NOTE: a different, pre-existing `notifications` table already exists in
--    this project, so we use a dedicated `app_notifications` table to avoid
--    colliding with it.
create table if not exists public.app_notifications (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,          -- recipient (Firebase UID)
  type text not null,             -- 'message' | 'comment' | 'like'
  title text not null,
  body text,
  actor_id text,                  -- who triggered it (Firebase UID)
  actor_name text,
  ref_id text,                    -- post id (comment/like) or partner id (message)
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists app_notifications_user_idx
  on public.app_notifications(user_id, created_at desc);

-- 3) Enable Realtime on the table (messages already realtime-enabled).
--    Safe to run; ignore error if already added.
alter publication supabase_realtime add table public.app_notifications;

-- Presence (online status) uses Supabase Realtime Presence — no table needed.
