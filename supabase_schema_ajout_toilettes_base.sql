-- ============================================================
-- UrBizia — PlanSan : ajout de la table toilettes_base
-- À exécuter APRÈS le script supabase_schema.sql déjà en place.
-- Ne recolle pas tout le script précédent : ceci ne crée que la
-- nouvelle table, pour éviter une erreur "la table existe déjà".
-- ============================================================

create table public.toilettes_base (
  ref_id text primary key,
  nom text,
  adresse text,
  ville text,
  departement text,
  region text,
  operateur text,
  verif text,          -- 'v' Vérifiée / 'g' Gouv uniquement / 'o' OSM uniquement
  auto boolean,
  pmr text,
  latitude double precision not null,
  longitude double precision not null,
  updated_at timestamptz not null default now()
);

alter table public.toilettes_base enable row level security;

create policy "lecture_toilettes_base" on public.toilettes_base
  for select using (true);
create policy "ecriture_toilettes_base" on public.toilettes_base
  for insert with check (true);
create policy "maj_toilettes_base" on public.toilettes_base
  for update using (true);
create policy "suppression_toilettes_base" on public.toilettes_base
  for delete using (true);

create index idx_toilettes_base_updated on public.toilettes_base (updated_at);
