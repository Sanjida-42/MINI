-- MINI-PAW · Pet Health Tracker schema
-- Run in Supabase SQL editor. owner_id / created_by hold the Firebase UID (text).

create table if not exists public.pets (
  id uuid primary key default gen_random_uuid(),
  owner_id text not null,
  name text not null,
  species text not null default 'Dog',
  breed text,
  gender text,
  birth_date date,
  weight_unit text not null default 'kg',
  photo_url text,
  created_at timestamptz not null default now()
);
create index if not exists pets_owner_idx on public.pets(owner_id);

create table if not exists public.vaccinations (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets(id) on delete cascade,
  created_by text not null,
  vaccine_name text not null,
  date_given date not null,
  next_due date,
  vet_name text,
  notes text,
  created_at timestamptz not null default now()
);
create index if not exists vacc_pet_idx on public.vaccinations(pet_id);

create table if not exists public.medications (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets(id) on delete cascade,
  created_by text not null,
  name text not null,
  dosage text,
  frequency text,
  start_date date,
  end_date date,
  reminder_time text,            -- 'HH:mm' local time for daily reminder
  active boolean not null default true,
  notes text,
  created_at timestamptz not null default now()
);
create index if not exists med_pet_idx on public.medications(pet_id);

create table if not exists public.weight_logs (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets(id) on delete cascade,
  created_by text not null,
  weight numeric not null,
  unit text not null default 'kg',
  recorded_at date not null,
  notes text,
  created_at timestamptz not null default now()
);
create index if not exists weight_pet_idx on public.weight_logs(pet_id);

-- Storage bucket for pet photos (public read).
insert into storage.buckets (id, name, public)
values ('pet-photos', 'pet-photos', true)
on conflict (id) do nothing;

-- ============================================================
-- OPTIONAL (enable later): Row Level Security.
-- Requires Supabase JWTs carrying the Firebase UID as auth.uid().
-- ============================================================
-- alter table public.pets enable row level security;
-- create policy "owner rw pets" on public.pets
--   for all using (owner_id = auth.uid()::text) with check (owner_id = auth.uid()::text);
-- (repeat analogous policies for vaccinations/medications/weight_logs using created_by)
