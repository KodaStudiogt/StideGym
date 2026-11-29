-- =============================================================================
-- StideGym · 03 · Administradores, RLS y permisos (S-40, S-41, S-45, S-46, S-47).
--
-- Diseño del administrador (S-45):
--   * El panel /admin usa Supabase Auth con enlace mágico y el registro abierto
--     desactivado (S-44, se configura en Auth y en config.toml). Ser
--     administrador NO depende de un claim del JWT ni de user_metadata (que el
--     usuario puede modificar): depende de estar en privado.administradores.
--   * La tabla vive en el esquema `privado`, que la API no expone, y no tiene
--     políticas: nadie se auto-asigna el rol. Se da de alta un administrador
--     con un INSERT desde el SQL editor (ver docs/desarrollo/base-de-datos.md).
--   * privado.es_admin() (security definer, search_path fijo) comprueba
--     auth.uid() en la lista y, si la fila tiene exige_mfa, que la sesión sea
--     aal2 (S-46). Revocar = borrar la fila: efecto inmediato, sin esperar a
--     que caduque el JWT.
--
-- Matriz (S-40):
--   catálogo           anon/authenticated: select de lo público · admin: todo
--   pedidos            anon/no admin: nada · admin: select (sin hash del token)
--                      y update solo de estado, guia y notas_internas (S-47)
--   eventos            anon/no admin: nada · admin: select · service_role: select+insert
--   whatsapp_bajas     anon/no admin: nada · admin: select · service_role: todo
--   limites_peticiones nadie salvo service_role
--   administradores    nadie por la API (esquema privado)
-- =============================================================================

-- ---------------------------------------------------------------------------
-- Lista de administradores
-- ---------------------------------------------------------------------------
create table privado.administradores (
  user_id    uuid primary key references auth.users (id) on delete cascade,
  correo     text not null check (char_length(correo) <= 254),
  exige_mfa  boolean not null default false,   -- true para el titular (S-46)
  nota       text check (char_length(nota) <= 200),
  creado_en  timestamptz not null default now()
);

create or replace function privado.es_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from privado.administradores a
    where a.user_id = (select auth.uid())
      and (not a.exige_mfa or coalesce((select auth.jwt()) ->> 'aal', '') = 'aal2')
  );
$$;

-- Para que el panel sepa si mostrar /admin (no concede nada por sí sola).
create or replace function public.soy_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select privado.es_admin();
$$;

-- ¿Un producto es visible y vendible para el público? Publicado, categoría y
-- marca activas y, si la categoría lo exige, registro sanitario vigente (un
-- registro que vence oculta el producto aunque siga marcado como publicado).
create or replace function privado.producto_es_publico(p_producto_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.productos p
    join public.categorias c on c.id = p.categoria_id
    join public.marcas m     on m.id = p.marca_id
    where p.id = p_producto_id
      and p.publicado
      and c.activa
      and m.activa
      and (not c.requiere_registro_sanitario
           or (p.registro_sanitario is not null
               and p.registro_sanitario_vence >= privado.hoy_gt()))
  );
$$;

-- ---------------------------------------------------------------------------
-- RLS activa y forzada en todas las tablas
-- FORCE aplica la RLS también al dueño de las tablas. Las funciones security
-- definer las ejecuta el dueño (postgres), que en Supabase tiene BYPASSRLS;
-- si no lo tuviera, esas funciones dejarían de ver pedidos y eventos. Por eso
-- la migración se detiene si el rol que la aplica no puede saltarse la RLS.
-- ---------------------------------------------------------------------------
do $$
begin
  if not exists (
    select 1 from pg_roles
    where rolname = current_user and (rolbypassrls or rolsuper)
  ) then
    raise exception 'El rol % no tiene BYPASSRLS: con FORCE ROW LEVEL SECURITY las funciones security definer no verían pedidos ni eventos. Aplique las migraciones como postgres.', current_user;
  end if;
end;
$$;

alter table public.categorias          enable row level security;
alter table public.marcas              enable row level security;
alter table public.productos           enable row level security;
alter table public.variantes           enable row level security;
alter table public.imagenes            enable row level security;
alter table public.zonas_envio         enable row level security;
alter table public.pedidos             enable row level security;
alter table public.eventos             enable row level security;
alter table public.whatsapp_bajas      enable row level security;
alter table public.limites_peticiones  enable row level security;
alter table privado.administradores    enable row level security;

alter table public.categorias          force row level security;
alter table public.marcas              force row level security;
alter table public.productos           force row level security;
alter table public.variantes           force row level security;
alter table public.imagenes            force row level security;
alter table public.zonas_envio         force row level security;
alter table public.pedidos             force row level security;
alter table public.eventos             force row level security;
alter table public.whatsapp_bajas      force row level security;
alter table public.limites_peticiones  force row level security;
alter table privado.administradores    force row level security;

-- Lectura pública del catálogo ------------------------------------------------
create policy categorias_lectura_publica on public.categorias
  for select to anon, authenticated using (activa);

create policy marcas_lectura_publica on public.marcas
  for select to anon, authenticated using (activa);

create policy productos_lectura_publica on public.productos
  for select to anon, authenticated using (privado.producto_es_publico(id));

create policy variantes_lectura_publica on public.variantes
  for select to anon, authenticated using (activa and privado.producto_es_publico(producto_id));

create policy imagenes_lectura_publica on public.imagenes
  for select to anon, authenticated using (privado.producto_es_publico(producto_id));

create policy zonas_envio_lectura_publica on public.zonas_envio
  for select to anon, authenticated using (activa);

-- Administración del catálogo -------------------------------------------------
create policy categorias_admin on public.categorias
  for all to authenticated using ((select privado.es_admin())) with check ((select privado.es_admin()));
create policy marcas_admin on public.marcas
  for all to authenticated using ((select privado.es_admin())) with check ((select privado.es_admin()));
create policy productos_admin on public.productos
  for all to authenticated using ((select privado.es_admin())) with check ((select privado.es_admin()));
create policy variantes_admin on public.variantes
  for all to authenticated using ((select privado.es_admin())) with check ((select privado.es_admin()));
create policy imagenes_admin on public.imagenes
  for all to authenticated using ((select privado.es_admin())) with check ((select privado.es_admin()));
create policy zonas_envio_admin on public.zonas_envio
  for all to authenticated using ((select privado.es_admin())) with check ((select privado.es_admin()));

-- Pedidos, eventos y bajas: solo administradores (nunca anon, S-07) -----------
create policy pedidos_admin_lectura on public.pedidos
  for select to authenticated using ((select privado.es_admin()));
create policy pedidos_admin_estado on public.pedidos
  for update to authenticated
  using ((select privado.es_admin())) with check ((select privado.es_admin()));

create policy eventos_admin_lectura on public.eventos
  for select to authenticated using ((select privado.es_admin()));

create policy whatsapp_bajas_admin_lectura on public.whatsapp_bajas
  for select to authenticated using ((select privado.es_admin()));

-- service_role tiene BYPASSRLS; estas políticas documentan su acceso y lo
-- mantienen si algún día se le quitara el atributo.
create policy pedidos_servicio            on public.pedidos            for all to service_role using (true) with check (true);
create policy eventos_servicio            on public.eventos            for all to service_role using (true) with check (true);
create policy whatsapp_bajas_servicio     on public.whatsapp_bajas     for all to service_role using (true) with check (true);
create policy limites_peticiones_servicio on public.limites_peticiones for all to service_role using (true) with check (true);

-- ---------------------------------------------------------------------------
-- Permisos (defensa en profundidad además de la RLS)
-- Supabase concede por defecto todo a anon/authenticated en `public`; se recorta.
-- ---------------------------------------------------------------------------
revoke all on public.categorias, public.marcas, public.productos, public.variantes,
              public.imagenes, public.zonas_envio, public.pedidos, public.eventos,
              public.whatsapp_bajas, public.limites_peticiones
  from public, anon, authenticated, service_role;
revoke all on sequence public.pedidos_numero_seq from public, anon, authenticated;
revoke all on privado.administradores from public, anon, authenticated, service_role;

-- Catálogo
grant select on public.categorias, public.marcas, public.productos, public.variantes,
                public.imagenes, public.zonas_envio
  to anon, authenticated;
grant insert, update, delete on public.categorias, public.marcas, public.productos,
                                public.variantes, public.imagenes, public.zonas_envio
  to authenticated;   -- la RLS lo limita a administradores
grant select, insert, update, delete on public.categorias, public.marcas, public.productos,
                                        public.variantes, public.imagenes, public.zonas_envio
  to service_role;

-- Pedidos: el administrador lee todo menos el hash del token y la clave de
-- idempotencia, y solo cambia estado, guía y notas internas (S-47).
grant select (
  id, numero, estado, motivo_cancelacion, revision_motivo,
  nombre, correo, telefono,
  metodo_entrega, zona_envio_id, departamento, municipio, zona, direccion, referencias,
  nit, nombre_factura, notas, guia, notas_internas,
  terminos_aceptados_en, terminos_version,
  consentimiento_whatsapp, whatsapp_telefono, consentimiento_whatsapp_en,
  consentimiento_whatsapp_texto, consentimiento_whatsapp_version, consentimiento_whatsapp_canal,
  lineas, subtotal_centavos, envio_centavos, total_centavos, moneda,
  pasarela, pasarela_checkout_id, pasarela_pago_id, sin_existencias,
  expira_en, pagado_en, cancelado_en, anonimizado_en, creado_en, actualizado_en
) on public.pedidos to authenticated;
grant update (estado, guia, notas_internas) on public.pedidos to authenticated;

grant select on public.eventos, public.whatsapp_bajas to authenticated;

-- service_role (Edge Functions): pedidos sin DELETE (se anonimizan); eventos
-- solo SELECT e INSERT (inmutable); bajas y límites completos.
grant select, insert, update on public.pedidos to service_role;
grant select, insert on public.eventos to service_role;
grant select, insert, update, delete on public.whatsapp_bajas, public.limites_peticiones to service_role;
grant usage on sequence public.pedidos_numero_seq to service_role;

-- Esquema privado: USAGE y EXECUTE solo para que las políticas evalúen sus
-- funciones. La API no expone este esquema.
grant usage on schema privado to anon, authenticated, service_role;

revoke all on all functions in schema privado from public, anon, authenticated, service_role;
grant execute on function privado.hoy_gt()                      to anon, authenticated, service_role;
grant execute on function privado.producto_es_publico(uuid)     to anon, authenticated, service_role;
grant execute on function privado.es_admin()                    to authenticated, service_role;
-- Las usan CHECK y triggers al escribir pedidos/eventos/catálogo.
grant execute on function privado.lineas_validas(jsonb)            to authenticated, service_role;
grant execute on function privado.suma_lineas(jsonb)               to authenticated, service_role;
grant execute on function privado.contiene_datos_personales(jsonb) to service_role;
grant execute on function privado.poner_actualizado_en()           to authenticated, service_role;
grant execute on function privado.validar_publicacion_producto()   to authenticated, service_role;
grant execute on function privado.validar_categoria_requiere_registro() to authenticated, service_role;
grant execute on function privado.pedidos_controlar_cambios()      to authenticated, service_role;
grant execute on function privado.pedidos_sin_delete()             to authenticated, service_role;
grant execute on function privado.eventos_inmutables()             to authenticated, service_role;

revoke all on function public.soy_admin() from public, anon;
grant execute on function public.soy_admin() to authenticated;

-- Las funciones que se creen después en `public` no quedan abiertas por defecto.
alter default privileges in schema public revoke execute on functions from public, anon, authenticated;
