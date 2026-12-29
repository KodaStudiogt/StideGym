-- =============================================================================
-- StideGym · 07 · Endurecimiento tras la auditoría del 2026-12-29.
--
-- 1. Privilegios por defecto (S-40, S-41). La migración 03 revocaba EXECUTE a
--    `public` solo dentro del esquema `public`, y eso no tiene efecto: PostgreSQL
--    concede EXECUTE a PUBLIC de forma global, y un REVOKE por esquema no quita
--    un permiso global. Una función nueva quedaba invocable con la clave
--    publicable. Además, las tablas y secuencias nuevas nacían abiertas a anon y
--    authenticated. Desde aquí todo lo nuevo nace cerrado: cada migración concede
--    explícitamente lo que haga falta. Ojo: también vale para las funciones de
--    las extensiones que instale después este mismo rol.
-- 2. consumir_limite (S-60) aceptaba un máximo o una ventana nulos y dejaba pasar
--    todas las peticiones. Una variable de entorno mal escrita en la Edge
--    Function desactivaba el límite sin aviso. Ahora se rechaza.
-- =============================================================================

alter default privileges revoke execute on functions from public;
alter default privileges in schema public revoke execute on functions from anon, authenticated;
alter default privileges in schema public revoke all on tables from anon, authenticated;
alter default privileges in schema public revoke all on sequences from anon, authenticated;

create or replace function public.consumir_limite(
  p_ambito          text,
  p_clave_hash      text,
  p_maximo          integer,
  p_ventana_seg     integer
)
returns boolean
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_n integer;
begin
  if p_ambito is null or p_clave_hash is null or p_maximo is null or p_ventana_seg is null
     or p_maximo < 1 or p_ventana_seg not between 1 and 86400 then
    raise exception 'datos_invalidos' using errcode = 'PT422';
  end if;
  perform pg_advisory_xact_lock(hashtextextended('limite:' || p_ambito || ':' || p_clave_hash, 0));
  select count(*) into v_n
  from public.limites_peticiones
  where ambito = p_ambito and clave_hash = p_clave_hash
    and creado_en > now() - make_interval(secs => p_ventana_seg);
  if v_n >= p_maximo then
    return false;
  end if;
  insert into public.limites_peticiones (ambito, clave_hash) values (p_ambito, p_clave_hash);
  return true;
end;
$$;

revoke all on function public.consumir_limite(text, text, integer, integer) from public, anon, authenticated;
grant execute on function public.consumir_limite(text, text, integer, integer) to service_role;
