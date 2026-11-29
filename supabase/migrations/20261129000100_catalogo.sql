-- =============================================================================
-- StideGym · 01 · Catálogo: tipos, categorías, marcas, productos, variantes,
-- imágenes y zonas de envío.
--
-- Reglas que se aplican aquí:
--   * Precios en centavos de quetzal (entero, IVA incluido), nunca negativos.
--   * Existencias >= 0.
--   * Longitudes máximas en todos los textos.
--   * Un producto de una categoría que exige registro sanitario no se puede
--     publicar sin registro, fecha de vencimiento vigente y aviso legal
--     (trigger privado.validar_publicacion_producto). Si el registro vence
--     después de publicado, la RLS lo oculta al público (ver migración 03).
-- RLS y permisos: migración 20261129000300.
-- =============================================================================

-- Esquema interno: funciones auxiliares y la lista de administradores.
-- No está expuesto por la API de datos (PostgREST solo expone `public`).
create schema if not exists privado;
revoke all on schema privado from public;

-- ---------------------------------------------------------------------------
-- Dominios
-- ---------------------------------------------------------------------------

-- Teléfono guatemalteco en E.164: +502 y 8 dígitos (empieza por 2 a 7).
create domain public.telefono_gt as text
  check (value ~ '^\+502[2-7][0-9]{7}$');

-- Los 22 departamentos de Guatemala, escritos como en el selector del checkout.
create domain public.departamento_gt as text
  check (value in (
    'Alta Verapaz', 'Baja Verapaz', 'Chimaltenango', 'Chiquimula', 'El Progreso',
    'Escuintla', 'Guatemala', 'Huehuetenango', 'Izabal', 'Jalapa', 'Jutiapa',
    'Petén', 'Quetzaltenango', 'Quiché', 'Retalhuleu', 'Sacatepéquez',
    'San Marcos', 'Santa Rosa', 'Sololá', 'Suchitepéquez', 'Totonicapán', 'Zacapa'
  ));

-- Slug de URL: minúsculas, dígitos y guiones simples.
create domain public.slug_url as text
  check (char_length(value) between 1 and 120 and value ~ '^[a-z0-9]+(-[a-z0-9]+)*$');

-- ---------------------------------------------------------------------------
-- Funciones auxiliares
-- ---------------------------------------------------------------------------

-- Fecha de hoy en Guatemala (la base corre en UTC; Guatemala es UTC-6).
create or replace function privado.hoy_gt()
returns date
language sql
stable
set search_path = ''
as $$
  select (now() at time zone 'America/Guatemala')::date;
$$;

create or replace function privado.poner_actualizado_en()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.actualizado_en := now();
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- categorias
-- ---------------------------------------------------------------------------
create table public.categorias (
  id                           uuid primary key default gen_random_uuid(),
  slug                         public.slug_url not null unique,
  nombre                       text not null check (char_length(btrim(nombre)) between 1 and 80),
  descripcion                  text check (char_length(descripcion) <= 500),
  -- Los suplementos exigen registro sanitario del MSPAS; los accesorios no.
  requiere_registro_sanitario  boolean not null default true,
  orden                        integer not null default 0,
  activa                       boolean not null default true,
  creado_en                    timestamptz not null default now(),
  actualizado_en               timestamptz not null default now()
);
comment on table public.categorias is
  'Categorías del catálogo. requiere_registro_sanitario=true impide publicar productos sin registro vigente.';

-- ---------------------------------------------------------------------------
-- marcas
-- ---------------------------------------------------------------------------
create table public.marcas (
  id              uuid primary key default gen_random_uuid(),
  slug            public.slug_url not null unique,
  nombre          text not null check (char_length(btrim(nombre)) between 1 and 80),
  activa          boolean not null default true,
  creado_en       timestamptz not null default now(),
  actualizado_en  timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- productos
-- ---------------------------------------------------------------------------
create table public.productos (
  id                         uuid primary key default gen_random_uuid(),
  slug                       public.slug_url not null unique,
  nombre                     text not null check (char_length(btrim(nombre)) between 1 and 150),
  marca_id                   uuid not null references public.marcas (id) on delete restrict,
  categoria_id               uuid not null references public.categorias (id) on delete restrict,
  descripcion                text check (char_length(descripcion) <= 5000),
  modo_de_uso                text check (char_length(modo_de_uso) <= 2000),
  -- Filtro «Objetivo» de ux.md. Uno o varios; los valida un entrenador del gimnasio.
  objetivos                  text[] not null default '{}'
    check (objetivos <@ array['ganar-masa', 'definir', 'energia', 'recuperacion']::text[]),
  -- «Agotado» no se guarda: se deriva de existencias = 0.
  etiquetas                  text[] not null default '{}'
    check (etiquetas <@ array['nuevo', 'mas-vendido']::text[]),
  -- Aviso de responsabilidad (docs/legal/suplementos.md §2 y, si aplica, §4.4).
  aviso_legal                text check (char_length(aviso_legal) <= 3000),
  registro_sanitario         text check (char_length(btrim(registro_sanitario)) between 1 and 60),
  registro_sanitario_vence   date,
  publicado                  boolean not null default false,
  publicado_en               timestamptz,
  orden                      integer not null default 0,   -- orden «Recomendados»
  creado_en                  timestamptz not null default now(),
  actualizado_en             timestamptz not null default now(),
  -- Número y vencimiento van juntos.
  constraint productos_registro_completo
    check ((registro_sanitario is null) = (registro_sanitario_vence is null))
);
comment on column public.productos.publicado is
  'Solo se puede poner en true si la categoría no exige registro o si hay registro vigente y aviso legal (trigger).';

create index productos_categoria_idx on public.productos (categoria_id);
create index productos_marca_idx     on public.productos (marca_id);
create index productos_objetivos_idx on public.productos using gin (objetivos);
create index productos_publicados_idx on public.productos (orden, creado_en) where publicado;

-- Regla de publicación (docs/legal/suplementos.md §3: «un producto sin registro
-- sanitario verificado no se publica»).
create or replace function privado.validar_publicacion_producto()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_requiere boolean;
begin
  if new.publicado then
    select c.requiere_registro_sanitario into v_requiere
    from public.categorias c
    where c.id = new.categoria_id;

    if coalesce(v_requiere, true) then
      if new.registro_sanitario is null or new.registro_sanitario_vence is null then
        raise exception 'El producto % no se puede publicar: falta el registro sanitario.', new.slug
          using errcode = 'check_violation',
                constraint = 'productos_publicar_requiere_registro';
      end if;
      if new.registro_sanitario_vence < privado.hoy_gt() then
        raise exception 'El producto % no se puede publicar: el registro sanitario venció el %.',
          new.slug, new.registro_sanitario_vence
          using errcode = 'check_violation',
                constraint = 'productos_publicar_requiere_registro';
      end if;
      if new.aviso_legal is null or btrim(new.aviso_legal) = '' then
        raise exception 'El producto % no se puede publicar: falta el aviso legal.', new.slug
          using errcode = 'check_violation',
                constraint = 'productos_publicar_requiere_aviso';
      end if;
    end if;

    if new.publicado_en is null or (tg_op = 'UPDATE' and not old.publicado) then
      new.publicado_en := now();
    end if;
  else
    new.publicado_en := null;
  end if;
  return new;
end;
$$;

create trigger productos_validar_publicacion
  before insert or update on public.productos
  for each row execute function privado.validar_publicacion_producto();

-- Si una categoría pasa a exigir registro, no puede dejar publicados productos sin él.
create or replace function privado.validar_categoria_requiere_registro()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.requiere_registro_sanitario and not old.requiere_registro_sanitario
     and exists (
       select 1 from public.productos p
       where p.categoria_id = new.id
         and p.publicado
         and (p.registro_sanitario_vence is null
              or p.registro_sanitario_vence < privado.hoy_gt()
              or p.aviso_legal is null)
     ) then
    raise exception 'La categoría % tiene productos publicados sin registro vigente; despublíquelos primero.', new.slug
      using errcode = 'check_violation';
  end if;
  return new;
end;
$$;

create trigger categorias_validar_requiere_registro
  before update of requiere_registro_sanitario on public.categorias
  for each row execute function privado.validar_categoria_requiere_registro();

-- ---------------------------------------------------------------------------
-- variantes (sabor × tamaño)
-- ---------------------------------------------------------------------------
create table public.variantes (
  id                        uuid primary key default gen_random_uuid(),
  producto_id               uuid not null references public.productos (id) on delete cascade,
  sku                       text not null unique
    check (char_length(sku) between 1 and 64 and sku ~ '^[A-Z0-9][A-Z0-9-]*$'),
  sabor                     text check (char_length(btrim(sabor)) between 1 and 60),
  tamano                    text check (char_length(btrim(tamano)) between 1 and 60),
  porciones                 integer check (porciones > 0 and porciones <= 10000),
  -- Centavos de quetzal, IVA incluido. Tope: Q 1,000,000.00.
  precio_centavos           integer not null check (precio_centavos >= 0 and precio_centavos <= 100000000),
  -- Precio anterior tachado (oferta). Debe ser mayor que el vigente.
  precio_anterior_centavos  integer check (precio_anterior_centavos >= 0 and precio_anterior_centavos <= 100000000),
  existencias               integer not null default 0 check (existencias >= 0 and existencias <= 1000000),
  activa                    boolean not null default true,
  orden                     integer not null default 0,
  creado_en                 timestamptz not null default now(),
  actualizado_en            timestamptz not null default now(),
  constraint variantes_oferta_mayor
    check (precio_anterior_centavos is null or precio_anterior_centavos > precio_centavos),
  constraint variantes_combinacion_unica unique nulls not distinct (producto_id, sabor, tamano),
  -- Permite la FK compuesta desde imagenes (la imagen de una variante es del mismo producto).
  constraint variantes_id_producto_unico unique (id, producto_id)
);

create index variantes_producto_idx on public.variantes (producto_id);
create index variantes_precio_idx   on public.variantes (precio_centavos) where activa;

-- ---------------------------------------------------------------------------
-- imagenes (rutas en Supabase Storage)
-- ---------------------------------------------------------------------------
create table public.imagenes (
  id           uuid primary key default gen_random_uuid(),
  producto_id  uuid not null references public.productos (id) on delete cascade,
  variante_id  uuid,
  -- Ruta dentro del bucket, sin «/» inicial ni «..».
  ruta         text not null
    check (char_length(ruta) between 1 and 300 and ruta !~ '^/' and ruta !~ '\.\.'),
  alt          text not null check (char_length(btrim(alt)) between 1 and 200),
  ancho        integer check (ancho between 1 and 10000),
  alto         integer check (alto between 1 and 10000),
  orden        integer not null default 0,
  creado_en    timestamptz not null default now(),
  constraint imagenes_variante_del_producto
    foreign key (variante_id, producto_id)
    references public.variantes (id, producto_id) on delete cascade
);

create index imagenes_producto_idx on public.imagenes (producto_id, orden);

-- ---------------------------------------------------------------------------
-- zonas_envio (tarifa fija)
-- La regla más específica gana: departamento + municipio + zona,
-- luego departamento + municipio, luego solo departamento.
-- «Recoger en el gimnasio» no es una zona: es metodo_entrega = 'recoger' (gratis).
-- ---------------------------------------------------------------------------
create table public.zonas_envio (
  id                uuid primary key default gen_random_uuid(),
  nombre            text not null check (char_length(btrim(nombre)) between 1 and 80),
  departamento      public.departamento_gt not null,
  municipio         text check (char_length(btrim(municipio)) between 1 and 80),
  zona              smallint check (zona between 1 and 25),
  tarifa_centavos   integer not null check (tarifa_centavos >= 0 and tarifa_centavos <= 10000000),
  plazo             text check (char_length(plazo) <= 80),   -- p. ej. «24 a 48 horas hábiles»
  activa            boolean not null default true,
  creado_en         timestamptz not null default now(),
  actualizado_en    timestamptz not null default now(),
  constraint zonas_envio_zona_con_municipio check (zona is null or municipio is not null),
  constraint zonas_envio_unica unique nulls not distinct (departamento, municipio, zona)
);

-- Triggers de actualizado_en
create trigger categorias_actualizado_en  before update on public.categorias  for each row execute function privado.poner_actualizado_en();
create trigger marcas_actualizado_en      before update on public.marcas      for each row execute function privado.poner_actualizado_en();
create trigger productos_actualizado_en   before update on public.productos   for each row execute function privado.poner_actualizado_en();
create trigger variantes_actualizado_en   before update on public.variantes   for each row execute function privado.poner_actualizado_en();
create trigger zonas_envio_actualizado_en before update on public.zonas_envio for each row execute function privado.poner_actualizado_en();
