-- Ejecutar UNA vez en Supabase > SQL Editor si ya tenias el proyecto creado antes de este cambio.
-- Agrega la funcion que usa el "Total" del Chat Hub (mas fiable que el HEAD/Content-Range anterior,
-- que muchos HTTP de executor de Roblox no manejan bien).
create or replace function public.nx_user_count() returns bigint
language sql security definer set search_path = public as $$
  select count(*) from public.executor_sync;
$$;
grant execute on function public.nx_user_count() to anon;
