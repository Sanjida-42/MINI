-- MINI-PAW · Enhancements — forum media/tags, chat images, adoption favorites
-- Run in Supabase SQL editor.

-- 1) Forum: image attachment + tags on posts
alter table public.posts add column if not exists image_url text;
alter table public.posts add column if not exists tags text[];

-- 2) Chat: image messages
alter table public.messages add column if not exists image_url text;

-- 3) Adoption: favorites (adoption_id kept as text for schema-agnostic safety)
create table if not exists public.adoption_favorites (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  adoption_id text not null,
  created_at timestamptz not null default now(),
  unique(user_id, adoption_id)
);
create index if not exists adoption_favorites_user_idx
  on public.adoption_favorites(user_id);

-- Images reuse the existing 'pet-images' storage bucket (no new bucket needed).
