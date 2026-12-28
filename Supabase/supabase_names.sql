-- =====================================================================
-- NexOs · nombre falso (UI Name Spoof) compartido entre usuarios del menu.
-- Pegar completo en el SQL Editor de Supabase y ejecutar. Seguro de ejecutar varias veces.
-- Cada usuario escribe SU fila; los demas usuarios del menu en el mismo servidor (job_id) la leen
-- y ven ese nombre sobre su cabeza. Quien no tiene el menu no ve nada.
-- =====================================================================
create table if not exists public.nx_names (
  username    text primary key check (char_length(username) between 1 and 40),
  job_id      text,
  active      boolean not null default false,
  fake_name   text not null default '' check (char_length(fake_name) <= 30),
  updated_at  timestamptz not null default now()
);
create index if not exists nx_names_job_idx on public.nx_names (job_id, active, updated_at desc);

create or replace function public.nx_touch() returns trigger language plpgsql as $$
begin new.updated_at := now(); return new; end $$;
drop trigger if exists nx_touch_names on public.nx_names;
create trigger nx_touch_names before insert or update on public.nx_names
  for each row execute function public.nx_touch();

alter table public.nx_names enable row level security;
revoke all on public.nx_names from anon, authenticated;
grant select on public.nx_names to anon;
grant insert (username, job_id, active, fake_name) on public.nx_names to anon;
grant update (username, job_id, active, fake_name) on public.nx_names to anon;

drop policy if exists names_read   on public.nx_names;
drop policy if exists names_insert on public.nx_names;
drop policy if exists names_update on public.nx_names;
create policy names_read   on public.nx_names for select to anon using (true);
create policy names_insert on public.nx_names for insert to anon with check (true);
create policy names_update on public.nx_names for update to anon using (true) with check (true);
