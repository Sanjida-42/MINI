-- MINI-PAW · Emergency & Safety — Lost & Found board
-- Run in Supabase SQL editor.

create table if not exists public.lost_found (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,          -- reporter (Firebase UID)
  type text not null,             -- 'lost' | 'found'
  pet_name text not null,
  species text not null default 'Dog',
  description text,
  area text,
  contact text,
  photo_url text,
  status text not null default 'open',   -- 'open' | 'resolved'
  created_at timestamptz not null default now()
);
create index if not exists lost_found_created_idx
  on public.lost_found(created_at desc);

-- Photos reuse the existing 'pet-images' storage bucket (no new bucket needed).
