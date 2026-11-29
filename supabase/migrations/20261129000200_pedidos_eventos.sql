-- =============================================================================
-- StideGym · 02 · Pedidos y bitácora de eventos.
--
-- * pedidos: datos de contacto y entrega, NIT o CF, consentimiento de WhatsApp
--   con fecha, texto y versión, líneas en jsonb con precio congelado y montos
--   en centavos. Solo los toca service_role (Edge Functions).
-- * eventos: bitácora inmutable (sin UPDATE ni DELETE). La unicidad de
--   (origen, id_externo) es la base de la idempotencia de los webhooks.
-- =============================================================================

-- ---------------------------------------------------------------------------
-- Validación de las líneas congeladas
-- Cada línea: { variante_id, producto_id, sku, producto, marca, sabor, tamano,
--               precio_unitario_centavos, cantidad, subtotal_centavos }
-- ---------------------------------------------------------------------------
create or replace function privado.lineas_validas(p_lineas jsonb)
returns boolean
language plpgsql
immutable
set search_path = ''
as $$
declare
  l jsonb;
begin
  if p_lineas is null or jsonb_typeof(p_lineas) <> 'array'
     or jsonb_array_length(p_lineas) not between 1 and 20 then
    return false;
  end if;
  for l in select value from jsonb_array_elements(p_lineas) loop
    if jsonb_typeof(l) <> 'object'
       or jsonb_typeof(l -> 'variante_id') <> 'string'
       or (l ->> 'variante_id') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
       or jsonb_typeof(l -> 'sku') <> 'string'
       or jsonb_typeof(l -> 'producto') <> 'string'
       or char_length(l ->> 'producto') > 150
       or jsonb_typeof(l -> 'cantidad') <> 'number'
       or (l ->> 'cantidad') !~ '^[0-9]{1,2}$'
       or (l ->> 'cantidad')::int not between 1 and 10
       or jsonb_typeof(l -> 'precio_unitario_centavos') <> 'number'
       or (l ->> 'precio_unitario_centavos') !~ '^[0-9]{1,9}$'
       or jsonb_typeof(l -> 'subtotal_centavos') <> 'number'
       or (l ->> 'subtotal_centavos') !~ '^[0-9]{1,10}$'
       or (l ->> 'subtotal_centavos')::bigint
          <> (l ->> 'precio_unitario_centavos')::bigint * (l ->> 'cantidad')::int then
      return false;
    end if;
  end loop;
  return true;
end;
$$;

-- Suma de las líneas (null si las líneas no son válidas).
create or replace function privado.suma_lineas(p_lineas jsonb)
returns bigint
language sql
immutable
set search_path = ''
as $$
  select case
    when privado.lineas_validas(p_lineas) then
      (select coalesce(sum((l ->> 'subtotal_centavos')::bigint), 0)
       from jsonb_array_elements(p_lineas) as l)
  end;
$$;

-- ---------------------------------------------------------------------------
-- pedidos
-- ---------------------------------------------------------------------------
create sequence public.pedidos_numero_seq as integer start with 1001;

create table public.pedidos (
  id                               uuid primary key default gen_random_uuid(),
  -- Número legible que ve el cliente y el gimnasio: SG-001001, SG-001002…
  numero                           text not null unique
    default ('SG-' || lpad(nextval('public.pedidos_numero_seq')::text, 6, '0'))
    check (numero ~ '^SG-[0-9]{6,9}$'),
  -- Para que la página de confirmación consulte el estado (vía Edge Function)
  -- sin exponer el pedido por su número, que es adivinable.
  token_consulta                   uuid not null unique default gen_random_uuid(),

  estado                           text not null default 'pendiente_pago'
    check (estado in ('pendiente_pago', 'pagado', 'en_preparacion', 'enviado',
                      'entregado', 'cancelado', 'reembolsado')),
  motivo_cancelacion               text
    check (motivo_cancelacion in ('expirado', 'cliente', 'administrador', 'pago_rechazado')),

  -- Contacto
  nombre                           text not null check (char_length(btrim(nombre)) between 2 and 120),
  correo                           text not null
    check (char_length(correo) <= 254
           and correo ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  telefono                         public.telefono_gt not null,

  -- Entrega
  metodo_entrega                   text not null check (metodo_entrega in ('domicilio', 'recoger')),
  zona_envio_id                    uuid references public.zonas_envio (id) on delete restrict,
  departamento                     public.departamento_gt,
  municipio                        text check (char_length(btrim(municipio)) between 1 and 80),
  zona                             smallint check (zona between 1 and 25),
  direccion                        text check (char_length(btrim(direccion)) between 5 and 200),
  referencias                      text check (char_length(referencias) <= 200),

  -- Facturación: «CF» o NIT normalizado (mayúsculas, sin guion ni espacios).
  nit                              text not null default 'CF'
    check (nit = 'CF' or nit ~ '^[0-9]{1,12}[0-9K]$'),
  nombre_factura                   text check (char_length(btrim(nombre_factura)) between 2 and 120),
  notas                            text check (char_length(notas) <= 300),

  -- Aceptación de términos y privacidad (casilla obligatoria del checkout).
  terminos_aceptados_en            timestamptz not null,
  terminos_version                 text not null check (char_length(terminos_version) between 1 and 40),

  -- Consentimiento de WhatsApp (aviso de privacidad §6.2 y §6.4).
  consentimiento_whatsapp          boolean not null default false,
  whatsapp_telefono                public.telefono_gt,
  consentimiento_whatsapp_en       timestamptz,
  consentimiento_whatsapp_texto    text check (char_length(consentimiento_whatsapp_texto) between 1 and 500),
  consentimiento_whatsapp_version  text check (char_length(consentimiento_whatsapp_version) between 1 and 40),
  consentimiento_whatsapp_canal    text check (consentimiento_whatsapp_canal in ('checkout_web')),
  whatsapp_baja_en                 timestamptz,   -- el cliente respondió «BAJA»

  -- Líneas con precio congelado y montos (centavos de quetzal, IVA incluido).
  lineas                           jsonb not null,
  subtotal_centavos                integer not null check (subtotal_centavos >= 0),
  envio_centavos                   integer not null default 0 check (envio_centavos >= 0),
  total_centavos                   integer not null check (total_centavos >= 0),
  moneda                           text not null default 'GTQ' check (moneda = 'GTQ'),

  -- Pasarela (Recurrente)
  pasarela                         text not null default 'recurrente' check (char_length(pasarela) between 1 and 40),
  pasarela_checkout_id             text unique check (char_length(pasarela_checkout_id) between 1 and 200),
  pasarela_pago_id                 text unique check (char_length(pasarela_pago_id) between 1 and 200),

  -- true si al pagar no alcanzaban las existencias (el encargado ofrece sustituto o reembolso).
  faltan_existencias               boolean not null default false,

  expira_en                        timestamptz not null default (now() + interval '60 minutes'),
  pagado_en                        timestamptz,
  cancelado_en                     timestamptz,
  creado_en                        timestamptz not null default now(),
  actualizado_en                   timestamptz not null default now(),

  constraint pedidos_lineas_validas check (privado.lineas_validas(lineas)),
  constraint pedidos_subtotal_cuadra check (subtotal_centavos = privado.suma_lineas(lineas)),
  constraint pedidos_total_cuadra    check (total_centavos = subtotal_centavos + envio_centavos),

  constraint pedidos_entrega_completa check (
    (metodo_entrega = 'domicilio'
       and zona_envio_id is not null and departamento is not null
       and municipio is not null and direccion is not null)
    or
    (metodo_entrega = 'recoger'
       and zona_envio_id is null and departamento is null and municipio is null
       and zona is null and direccion is null and referencias is null
       and envio_centavos = 0)
  ),
  constraint pedidos_nombre_factura check (nit = 'CF' or nombre_factura is not null),

  constraint pedidos_consentimiento_completo check (
    (consentimiento_whatsapp
       and whatsapp_telefono is not null
       and consentimiento_whatsapp_en is not null
       and consentimiento_whatsapp_texto is not null
       and consentimiento_whatsapp_version is not null
       and consentimiento_whatsapp_canal is not null)
    or
    (not consentimiento_whatsapp
       and whatsapp_telefono is null
       and consentimiento_whatsapp_en is null
       and consentimiento_whatsapp_texto is null
       and consentimiento_whatsapp_version is null
       and consentimiento_whatsapp_canal is null
       and whatsapp_baja_en is null)
  ),

  constraint pedidos_pagado_con_fecha check (
    estado in ('pendiente_pago', 'cancelado') or pagado_en is not null
  ),
  constraint pedidos_motivo_solo_cancelado check (
    (estado = 'cancelado') = (motivo_cancelacion is not null)
  )
);

create index pedidos_estado_idx      on public.pedidos (estado, creado_en desc);
create index pedidos_pendientes_idx  on public.pedidos (expira_en) where estado = 'pendiente_pago';
create index pedidos_whatsapp_idx    on public.pedidos (whatsapp_telefono) where consentimiento_whatsapp;

create trigger pedidos_actualizado_en before update on public.pedidos
  for each row execute function privado.poner_actualizado_en();

-- ---------------------------------------------------------------------------
-- eventos: bitácora inmutable
-- ---------------------------------------------------------------------------
create table public.eventos (
  id           bigint generated always as identity primary key,
  tipo         text not null check (tipo in (
                 'pedido_creado',
                 'checkout_creado',
                 'webhook_pago',              -- webhook de pago procesado por marcar_pedido_pagado
                 'webhook_pasarela',          -- otros webhooks de la pasarela (rechazo, reembolso…)
                 'webhook_firma_invalida',
                 'pago_confirmado',
                 'existencias_insuficientes',
                 'estado_cambiado',
                 'pedido_expirado',
                 'whatsapp_enviado',
                 'whatsapp_fallido',
                 'whatsapp_estado',           -- sent / delivered / read / failed desde el webhook de Meta
                 'whatsapp_baja',
                 'error'
               )),
  origen       text not null check (origen in ('pasarela', 'whatsapp', 'sistema', 'admin')),
  -- Id del proveedor: id del evento de Recurrente o, para WhatsApp, «wamid:estado».
  id_externo   text check (char_length(id_externo) between 1 and 200),
  pedido_id    uuid references public.pedidos (id) on delete restrict,
  resultado    text check (char_length(resultado) <= 60),
  detalle      jsonb not null default '{}'::jsonb
    check (jsonb_typeof(detalle) = 'object' and octet_length(detalle::text) <= 65536),
  creado_en    timestamptz not null default now(),

  -- Idempotencia: el mismo evento de un proveedor se registra una sola vez.
  constraint eventos_id_externo_unico unique (origen, id_externo),
  -- Un webhook con firma inválida no reserva el id: si no, un atacante podría
  -- «gastar» por adelantado el id de un evento legítimo.
  constraint eventos_firma_invalida_sin_id check (tipo <> 'webhook_firma_invalida' or id_externo is null)
);

create index eventos_pedido_idx on public.eventos (pedido_id, creado_en);
create index eventos_tipo_idx   on public.eventos (tipo, creado_en desc);

create or replace function privado.eventos_inmutables()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'La tabla eventos es inmutable: no se permite %.', tg_op
    using errcode = 'insufficient_privilege';
end;
$$;

create trigger eventos_sin_update_delete
  before update or delete on public.eventos
  for each row execute function privado.eventos_inmutables();

create trigger eventos_sin_truncate
  before truncate on public.eventos
  for each statement execute function privado.eventos_inmutables();
