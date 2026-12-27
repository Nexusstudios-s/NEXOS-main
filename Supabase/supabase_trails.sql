-- =====================================================================
-- NexOs · rastro de vuelo compartido (pegar completo en el SQL Editor de Supabase y ejecutar)
-- Cada usuario del menu escribe SU fila (username unico); los demas usuarios del menu en el mismo
-- servidor (job_id) la leen y dibujan el rastro. Quien no tiene el menu no lee ni dibuja nada.
-- Seguro de ejecutar varias veces. Necesita que ya hayas corrido supabase_setup.sql (usa nx_touch()).
-- =====================================================================
create table if not exists public.nx_trails (
  username    text primary key check (char_length(username) between 1 and 40),
  job_id      text,                        -- servidor donde estas volando
  active      boolean not null default false,
  config      jsonb   not null default '{}'::jsonb,   -- estilo, colores, ancho, duracion...
  updated_at  timestamptz not null default now()
);
create index if not exists nx_trails_job_idx on public.nx_trails (job_id, active, updated_at desc);

-- por si nx_touch() no existe todavia
create or replace function public.nx_touch() returns trigger language plpgsql as $$
begin new.updated_at := now(); return new; end $$;
drop trigger if exists nx_touch_trails on public.nx_trails;
create trigger nx_touch_trails before insert or update on public.nx_trails
  for each row execute function public.nx_touch();

-- limita el tamano del JSON (evita que alguien meta basura enorme)
alter table public.nx_trails drop constraint if exists nx_trails_config_size;
alter table public.nx_trails add constraint nx_trails_config_size check (octet_length(config::text) <= 1500);

alter table public.nx_trails enable row level security;
revoke all on public.nx_trails from anon, authenticated;
grant select on public.nx_trails to anon;
grant insert (username, job_id, active, config) on public.nx_trails to anon;
grant update (username, job_id, active, config) on public.nx_trails to anon;

drop policy if exists trails_read   on public.nx_trails;
drop policy if exists trails_insert on public.nx_trails;
drop policy if exists trails_update on public.nx_trails;
create policy trails_read   on public.nx_trails for select to anon using (true);
create policy trails_insert on public.nx_trails for insert to anon with check (true);
create policy trails_update on public.nx_trails for update to anon using (true) with check (true);

-- Limpieza opcional (Database > Extensions > pg_cron):
-- select cron.schedule('nx-clean-trails', '*/30 * * * *', $$delete from public.nx_trails where updated_at < now() - interval '1 day'$$);
