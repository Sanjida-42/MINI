-- MINI-PAW · Pet Events Calendar schema
-- Run in Supabase SQL editor.

create table if not exists public.events (
  id uuid primary key default gen_random_uuid(),
  organizer_id text not null,          -- creator (Firebase UID)
  organizer_name text,
  title text not null,
  description text,
  category text not null default 'Meetup',  -- Meetup | Adoption | Vaccination | Workshop | Competition
  event_date timestamptz not null,
  location_area text,
  lat double precision,
  lng double precision,
  image_url text,
  created_at timestamptz not null default now()
);
create index if not exists events_date_idx on public.events(event_date);

create table if not exists public.event_rsvps (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  user_id text not null,
  status text not null default 'going',   -- 'going' | 'interested'
  created_at timestamptz not null default now(),
  unique(event_id, user_id)
);
create index if not exists event_rsvps_event_idx on public.event_rsvps(event_id);

-- Event photos reuse the existing 'pet-images' storage bucket (no new bucket needed).
