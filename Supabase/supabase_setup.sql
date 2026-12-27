-- =====================================================================
-- NexOs · configuracion de Supabase (pegar completo en SQL Editor y ejecutar)
-- Tablas que usa el ChatHub: executor_sync (presencia), executor_chat (chat),
-- executor_history (opcional). El cliente usa la clave publicable (anon), por eso
-- los permisos son por COLUMNA: nadie puede ponerse is_admin desde el cliente.
-- =====================================================================
create extension if not exists pgcrypto with schema extensions;

-- ---------- 1) Presencia ----------
create table if not exists public.executor_sync (
  user_id       bigint,
  username      text not null unique,          -- el cliente hace upsert con on_conflict=username
  executor      text,
  current_game  text,
  job_id        text,
  place_id      bigint,
  is_admin      boolean not null default false,
  is_sub_admin  boolean not null default false,
  updated_at    timestamptz not null default now()
);
create index if not exists executor_sync_updated_idx on public.executor_sync (updated_at desc);
create index if not exists executor_sync_job_idx     on public.executor_sync (job_id);

-- El cliente NO manda updated_at: lo pone el servidor en cada insert/update (ventana "online" = 90 s)
create or replace function public.nx_touch() returns trigger language plpgsql as $$
begin new.updated_at := now(); return new; end $$;
drop trigger if exists nx_touch_sync on public.executor_sync;
create trigger nx_touch_sync before insert or update on public.executor_sync
  for each row execute function public.nx_touch();

-- ---------- 2) Chat ----------
create table if not exists public.executor_chat (
  id          bigint generated always as identity primary key,
  username    text not null check (char_length(username) between 1 and 40),
  message     text not null check (char_length(message) between 1 and 300),
  job_id      text,                              -- null = chat global; con valor = chat del servidor
  created_at  timestamptz not null default now()
);
create index if not exists executor_chat_job_id_idx on public.executor_chat (job_id, id);

-- ---------- 3) Historial (opcional; ENABLE_REMOTE_HISTORY=false por defecto) ----------
create table if not exists public.executor_history (
  id           bigint generated always as identity primary key,
  user_id      bigint,
  username     text,
  executor     text,
  current_game text,
  place_id     bigint,
  job_id       text,
  logged_at    timestamptz not null default now()
);

-- ---------- 4) Admin: claves guardadas como hash, nunca visibles desde el cliente ----------
create table if not exists public.admin_keys (
  user_id  bigint primary key,
  key_hash text not null
);
alter table public.admin_keys enable row level security;   -- sin politicas = nadie via API
revoke all on public.admin_keys from anon, authenticated;

create or replace function public.delete_chat_message(p_admin_key text, p_sender_user_id bigint, p_message_id bigint)
returns boolean language plpgsql security definer set search_path = public, extensions as $$
begin
  if not exists (
       select 1 from admin_keys k join executor_sync s on s.user_id = k.user_id
       where k.user_id = p_sender_user_id
         and k.key_hash = encode(digest(p_admin_key, 'sha256'), 'hex')
         and (s.is_admin or s.is_sub_admin)
     ) then
    return false;
  end if;
  delete from executor_chat where id = p_message_id;
  return true;
end $$;
revoke all on function public.delete_chat_message(text, bigint, bigint) from public;
grant execute on function public.delete_chat_message(text, bigint, bigint) to anon;

-- Total de usuarios registrados (todos, online y offline). Un HEAD + Content-Range es poco fiable:
-- muchos HTTP de executor de Roblox no devuelven bien las cabeceras en peticiones HEAD. Un RPC que
-- devuelve el numero directo en el cuerpo funciona en cualquier HTTP.
create or replace function public.nx_user_count() returns bigint
language sql security definer set search_path = public as $$
  select count(*) from public.executor_sync;
$$;
grant execute on function public.nx_user_count() to anon;

-- ---------- 5) RLS + permisos por columna ----------
alter table public.executor_sync    enable row level security;
alter table public.executor_chat    enable row level security;
alter table public.executor_history enable row level security;

revoke all on public.executor_sync, public.executor_chat, public.executor_history from anon, authenticated;

-- presencia: leer todo; escribir SOLO columnas de presencia (is_admin / is_sub_admin quedan protegidas)
grant select on public.executor_sync to anon;
grant insert (user_id, username, executor, current_game, job_id, place_id) on public.executor_sync to anon;
grant update (user_id, username, executor, current_game, job_id, place_id) on public.executor_sync to anon;
drop policy if exists sync_read   on public.executor_sync;
drop policy if exists sync_insert on public.executor_sync;
drop policy if exists sync_update on public.executor_sync;
create policy sync_read   on public.executor_sync for select to anon using (true);
create policy sync_insert on public.executor_sync for insert to anon with check (not is_admin and not is_sub_admin);
create policy sync_update on public.executor_sync for update to anon using (true) with check (not is_admin and not is_sub_admin);

-- chat: leer e insertar; sin update ni delete desde el cliente
grant select on public.executor_chat to anon;
grant insert (username, message, job_id) on public.executor_chat to anon;
drop policy if exists chat_read   on public.executor_chat;
drop policy if exists chat_insert on public.executor_chat;
create policy chat_read   on public.executor_chat for select to anon using (true);
create policy chat_insert on public.executor_chat for insert to anon with check (true);

-- historial: leer e insertar
grant select on public.executor_history to anon;
grant insert (user_id, username, executor, current_game, place_id, job_id) on public.executor_history to anon;
drop policy if exists hist_read   on public.executor_history;
drop policy if exists hist_insert on public.executor_history;
create policy hist_read   on public.executor_history for select to anon using (true);
create policy hist_insert on public.executor_history for insert to anon with check (true);

-- ---------- 6) Como hacer admin a alguien (ejecutar a mano, NO desde el cliente) ----------
-- update public.executor_sync set is_admin = true where username = 'TuUsuarioRoblox';
-- insert into public.admin_keys(user_id, key_hash)
--   values (123456789, encode(extensions.digest('TU_CLAVE_SECRETA','sha256'),'hex'));
--   (esa misma clave va en admin_key.txt del executor)

-- ---------- 7) Limpieza opcional (Database > Extensions > pg_cron) ----------
-- select cron.schedule('nx-clean-chat',    '0 * * * *', $$delete from public.executor_chat where created_at < now() - interval '7 days'$$);
-- select cron.schedule('nx-clean-history', '0 4 * * *', $$delete from public.executor_history where logged_at < now() - interval '30 days'$$);
-- select cron.schedule('nx-clean-sync',    '0 4 * * *', $$delete from public.executor_sync where updated_at < now() - interval '30 days'$$);
