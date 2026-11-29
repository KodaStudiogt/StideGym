-- =============================================================================
-- StideGym · 03 · Administradores, RLS y permisos.
--
-- Diseño del administrador:
--   * El panel /admin usa Supabase Auth (enlace mágico). Ser administrador NO
--     depende de un claim del JWT sino de estar en privado.administradores.
--     Así un administrador se revoca al instante (sin esperar a que caduque el
--     JWT) y ningún usuario puede auto-asignarse el rol: la tabla está en un
--     esquema que la API no expone y no tiene políticas para nadie.
--   * privado.es_admin() (security definer) comprueba auth.uid() contra la
--     lista; las políticas de escritura del catálogo la usan.
--   * Pedidos y eventos no tienen políticas para anon ni authenticated: solo
--     service_role (que se salta la RLS) los lee y escribe, desde Edge Functions.
--     El panel ve y cambia pedidos a través de una Edge Function que verifica
--     el JWT del usuario, llama a privado.es_admin() vía soy_admin() y usa
--     las funciones de la migración 04.
--
-- Público (anon): solo lee categorías y marcas activas, productos visibles,
-- sus variantes activas e imágenes, y zonas de envío activas. Nadie anónimo escribe.
-- =============================================================================

-- ---------------------------------------------------------------------------
-- Lista de administradores
-- ---------------------------------------------------------------------------
create table privado.administradores (
  user_id    uuid primary key references auth.users (id) on delete cascade,
  correo     text not null check (char_length(correo) <= 254),
  nota       text check (char_length(nota) <= 200),
  creado_en  timestamptz not null default now()
);
alter table privado.administradores enable row level security;
-- Sin políticas: solo el dueño de la tabla (migraciones / SQL editor) la modifica.

create or replace function privado.es_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from privado.administradores a
    where a.user_id = (select auth.uid())
  );
$$;

-- Para que el panel sepa si mostrar /admin (no da permisos por sí sola).
create or replace function public.soy_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select privado.es_admin();
$$;

-- ¿Un producto es visible y vendible para el público?
-- publicado, categoría y marca activas, y registro sanitario vigente si la
-- categoría lo exige (un registro que vence oculta el producto aunque siga publicado).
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
-- RLS activo en todas las tablas
-- ---------------------------------------------------------------------------
alter table public.categorias  enable row level security;
alter table public.marcas      enable row level security;
alter table public.productos   enable row level security;
alter table public.variantes   enable row level security;
alter table public.imagenes    enable row level security;
alter table public.zonas_envio enable row level security;
alter table public.pedidos     enable row level security;
alter table public.eventos     enable row level security;

-- Lectura pública del catálogo ------------------------------------------------
create policy categorias_lectura_publica on public.categorias
  for select to anon, authenticated
  using (activa);

create policy marcas_lectura_publica on public.marcas
  for select to anon, authenticated
  using (activa);

create policy productos_lectura_publica on public.productos
  for select to anon, authenticated
  using (privado.producto_es_publico(id));

create policy variantes_lectura_publica on public.variantes
  for select to anon, authenticated
  using (activa and privado.producto_es_publico(producto_id));

create policy imagenes_lectura_publica on public.imagenes
  for select to anon, authenticated
  using (privado.producto_es_publico(producto_id));

create policy zonas_envio_lectura_publica on public.zonas_envio
  for select to anon, authenticated
  using (activa);

-- Administración del catálogo (solo usuarios en la lista) ---------------------
create policy categorias_admin on public.categorias
  for all to authenticated
  using ((select privado.es_admin())) with check ((select privado.es_admin()));

create policy marcas_admin on public.marcas
  for all to authenticated
  using ((select privado.es_admin())) with check ((select privado.es_admin()));

create policy productos_admin on public.productos
  for all to authenticated
  using ((select privado.es_admin())) with check ((select privado.es_admin()));

create policy variantes_admin on public.variantes
  for all to authenticated
  using ((select privado.es_admin())) with check ((select privado.es_admin()));

create policy imagenes_admin on public.imagenes
  for all to authenticated
  using ((select privado.es_admin())) with check ((select privado.es_admin()));

create policy zonas_envio_admin on public.zonas_envio
  for all to authenticated
  using ((select privado.es_admin())) with check ((select privado.es_admin()));

-- pedidos y eventos: sin políticas para anon ni authenticated (denegado por defecto).

-- ---------------------------------------------------------------------------
-- Permisos (defensa en profundidad además de la RLS).
-- Supabase concede por defecto todo a anon/authenticated en `public`; se recorta.
-- ---------------------------------------------------------------------------
revoke all on public.categorias, public.marcas, public.productos, public.variantes,
              public.imagenes, public.zonas_envio, public.pedidos, public.eventos
  from public, anon, authenticated;
revoke all on sequence public.pedidos_numero_seq from public, anon, authenticated;

-- Catálogo: anon solo lee; authenticated lee y escribe, pero la RLS limita la
-- escritura a administradores.
grant select on public.categorias, public.marcas, public.productos, public.variantes,
                public.imagenes, public.zonas_envio
  to anon, authenticated;
grant insert, update, delete on public.categorias, public.marcas, public.productos,
                                public.variantes, public.imagenes, public.zonas_envio
  to authenticated;

-- service_role: catálogo completo; pedidos sin DELETE (se conservan por ley
-- fiscal; un borrado por privacidad se hace anonimizando); eventos solo
-- SELECT e INSERT (inmutable).
grant select, insert, update, delete on public.categorias, public.marcas, public.productos,
                                        public.variantes, public.imagenes, public.zonas_envio
  to service_role;
revoke all on public.pedidos, public.eventos from service_role;
grant select, insert, update on public.pedidos to service_role;
grant select, insert on public.eventos to service_role;
grant usage on sequence public.pedidos_numero_seq to service_role;

-- Esquema privado: anon/authenticated necesitan USAGE y EXECUTE solo para que
-- las políticas evalúen las funciones. La API no expone este esquema.
grant usage on schema privado to anon, authenticated, service_role;

revoke all on all functions in schema privado from public, anon, authenticated, service_role;
grant execute on function privado.hoy_gt()                    to anon, authenticated, service_role;
grant execute on function privado.producto_es_publico(uuid)   to anon, authenticated, service_role;
grant execute on function privado.es_admin()                  to authenticated, service_role;
grant execute on function privado.lineas_validas(jsonb)       to service_role;
grant execute on function privado.suma_lineas(jsonb)          to service_role;

revoke all on function public.soy_admin() from public, anon;
grant execute on function public.soy_admin() to authenticated;
