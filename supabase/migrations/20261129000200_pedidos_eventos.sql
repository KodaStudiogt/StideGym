-- =============================================================================
-- StideGym · 02 · Pedidos, bitácora de eventos, bajas de WhatsApp y límites
-- de peticiones.
--
-- * pedidos: contacto, entrega, NIT o CF, consentimiento de WhatsApp (fecha
--   del servidor, texto y versión), líneas jsonb con precio congelado y montos
--   en centavos. token_consulta se guarda solo como hash SHA-256 (S-07).
--   Los importes son inmutables para todos (S-47) y los cambios de estado
--   siguen una máquina de estados (trigger privado.pedidos_controlar_cambios).
-- * eventos: bitácora inmutable, sin datos personales (S-51, H7). La unicidad
--   (origen, id_externo) es la idempotencia de los webhooks (S-04).
-- * whatsapp_bajas: números que respondieron «BAJA» (S-23).
-- * limites_peticiones: ventana deslizante por IP con hash HMAC (S-60).
-- Funciones: migración 04. RLS y permisos: migración 03.
-- =============================================================================

-- pgcrypto vive en el esquema `extensions` en Supabase (gen_random_bytes).
create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;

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
       or jsonb_typeof(l -> 'variante_id') is distinct from 'string'
       or (l ->> 'variante_id') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
       or jsonb_typeof(l -> 'sku') is distinct from 'string'
       or jsonb_typeof(l -> 'producto') is distinct from 'string'
       or char_length(l ->> 'producto') > 150
       or jsonb_typeof(l -> 'cantidad') is distinct from 'number'
       or (l ->> 'cantidad') !~ '^[0-9]{1,2}$'
       or (l ->> 'cantidad')::int not between 1 and 10
       or jsonb_typeof(l -> 'precio_unitario_centavos') is distinct from 'number'
       or (l ->> 'precio_unitario_centavos') !~ '^[0-9]{1,9}$'
       or jsonb_typeof(l -> 'subtotal_centavos') is distinct from 'number'
       or (l ->> 'subtotal_centavos') !~ '^[0-9]{1,10}$'
       or (l ->> 'subtotal_centavos')::bigint
          <> (l ->> 'precio_unitario_centavos')::bigint * (l ->> 'cantidad')::int then
      return false;
    end if;
  end loop;
  return true;
end;
$$;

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

-- ¿El jsonb contiene, a cualquier profundidad, una clave de dato personal?
-- Se usa como CHECK en eventos (S-51): las Edge Functions deben recortar las
-- respuestas de Recurrente y Meta antes de guardarlas.
create or replace function privado.contiene_datos_personales(p jsonb)
returns boolean
language plpgsql
immutable
set search_path = ''
as $$
declare
  k text;
  v jsonb;
begin
  if p is null then
    return false;
  end if;
  if jsonb_typeof(p) = 'object' then
    for k, v in select key, value from jsonb_each(p) loop
      if lower(k) in ('telefono', 'phone', 'phone_number', 'wa_id', 'msisdn', 'from', 'to',
                      'correo', 'email', 'nombre', 'name', 'first_name', 'last_name', 'full_name',
                      'direccion', 'address', 'nit', 'tax_id', 'token', 'token_consulta',
                      'card', 'tarjeta', 'last4', 'last_four', 'ip', 'ip_address')
         or privado.contiene_datos_personales(v) then
        return true;
      end if;
    end loop;
  elsif jsonb_typeof(p) = 'array' then
    for v in select value from jsonb_array_elements(p) loop
      if privado.contiene_datos_personales(v) then
        return true;
      end if;
    end loop;
  end if;
  return false;
end;
$$;

-- ---------------------------------------------------------------------------
-- pedidos
-- ---------------------------------------------------------------------------
create sequence public.pedidos_numero_seq as integer start with 1001;

create table public.pedidos (
  id                               uuid primary key default gen_random_uuid(),
  -- Número legible (SG-001001). Es correlativo: NO sirve para consultar (S-07).
  numero                           text not null unique
    default ('SG-' || lpad(nextval('public.pedidos_numero_seq')::text, 6, '0'))
    check (numero ~ '^SG-[0-9]{6,9}$'),
  -- Hash SHA-256 del token de consulta (256 bits aleatorios). El token en claro
  -- solo existe en la respuesta de crear_pedido_pendiente y en la success_url.
  token_consulta_hash              bytea unique check (octet_length(token_consulta_hash) = 32),
  token_consulta_vence_en          timestamptz,
  -- Clave de idempotencia que genera el front al llegar a revisión (S-62).
  clave_idempotencia               uuid unique,

  estado                           text not null default 'pendiente_pago'
    check (estado in ('pendiente_pago', 'pagado', 'en_preparacion', 'enviado',
                      'entregado', 'cancelado', 'reembolsado', 'revision')),
  motivo_cancelacion               text
    check (motivo_cancelacion in ('expirado', 'reemplazado', 'administrador')),
  -- Por qué un pago quedó en revisión (S-03): monto, moneda o checkout no coinciden…
  revision_motivo                  text check (char_length(revision_motivo) <= 200),

  -- Contacto (null solo tras anonimizar, S-52)
  nombre                           text check (char_length(btrim(nombre)) between 2 and 100),
  correo                           text
    check (char_length(correo) <= 254 and correo ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  telefono                         public.telefono_gt,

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
  nombre_factura                   text check (char_length(btrim(nombre_factura)) between 2 and 100),
  notas                            text check (char_length(notas) <= 300),

  -- Gestión interna (lo único que el administrador edita, S-47)
  guia                             text check (char_length(guia) <= 100),
  notas_internas                   text check (char_length(notas_internas) <= 1000),

  -- Aceptación de términos y privacidad (casilla obligatoria del checkout).
  terminos_aceptados_en            timestamptz not null,
  terminos_version                 text not null check (char_length(terminos_version) between 1 and 40),

  -- Consentimiento de WhatsApp (aviso de privacidad §6.2 y §6.4; S-23).
  -- La fecha es la del servidor. Las bajas viven en whatsapp_bajas.
  consentimiento_whatsapp          boolean not null default false,
  whatsapp_telefono                public.telefono_gt,
  consentimiento_whatsapp_en       timestamptz,
  consentimiento_whatsapp_texto    text check (char_length(consentimiento_whatsapp_texto) between 1 and 500),
  consentimiento_whatsapp_version  text check (char_length(consentimiento_whatsapp_version) between 1 and 40),
  consentimiento_whatsapp_canal    text check (consentimiento_whatsapp_canal in ('checkout_web')),

  -- Líneas con precio congelado y montos (centavos de quetzal, IVA incluido).
  lineas                           jsonb not null,
  subtotal_centavos                integer not null check (subtotal_centavos >= 0),
  envio_centavos                   integer not null default 0 check (envio_centavos >= 0),
  total_centavos                   integer not null check (total_centavos > 0),
  moneda                           text not null default 'GTQ' check (moneda = 'GTQ'),

  -- Pasarela (Recurrente). Sin marca ni últimos 4 dígitos de la tarjeta (S-08).
  pasarela                         text not null default 'recurrente' check (char_length(pasarela) between 1 and 40),
  pasarela_checkout_id             text unique check (char_length(pasarela_checkout_id) between 1 and 200),
  pasarela_pago_id                 text unique check (char_length(pasarela_pago_id) between 1 and 200),

  -- true si al pagar alguna línea no alcanzaba (S-05): el encargado ofrece sustituto o reembolso.
  sin_existencias                  boolean not null default false,

  expira_en                        timestamptz not null default (now() + interval '60 minutes'),
  pagado_en                        timestamptz,
  cancelado_en                     timestamptz,
  anonimizado_en                   timestamptz,
  creado_en                        timestamptz not null default now(),
  actualizado_en                   timestamptz not null default now(),

  constraint pedidos_lineas_validas  check (privado.lineas_validas(lineas)),
  constraint pedidos_subtotal_cuadra check (subtotal_centavos = privado.suma_lineas(lineas)),
  constraint pedidos_total_cuadra    check (total_centavos = subtotal_centavos + envio_centavos),

  constraint pedidos_contacto_completo check (
    anonimizado_en is not null
    or (nombre is not null and correo is not null and telefono is not null)
  ),
  constraint pedidos_entrega_completa check (
    (metodo_entrega = 'domicilio'
       and zona_envio_id is not null and departamento is not null and municipio is not null
       and (direccion is not null or anonimizado_en is not null))
    or
    (metodo_entrega = 'recoger'
       and zona_envio_id is null and departamento is null and municipio is null
       and zona is null and direccion is null and referencias is null
       and envio_centavos = 0)
  ),
  constraint pedidos_nombre_factura check (nit = 'CF' or nombre_factura is not null),

  constraint pedidos_consentimiento_completo check (
    (consentimiento_whatsapp
       and (whatsapp_telefono is not null or anonimizado_en is not null)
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
       and consentimiento_whatsapp_canal is null)
  ),
  constraint pedidos_pagado_con_fecha check (
    estado not in ('pagado', 'en_preparacion', 'enviado', 'entregado') or pagado_en is not null
  ),
  constraint pedidos_motivo_solo_cancelado check (
    (estado = 'cancelado') = (motivo_cancelacion is not null)
  ),
  constraint pedidos_revision_con_motivo check (
    estado <> 'revision' or revision_motivo is not null
  ),
  constraint pedidos_token_con_vencimiento check (
    token_consulta_hash is null or token_consulta_vence_en is not null
  )
);

create index pedidos_estado_idx      on public.pedidos (estado, creado_en desc);
create index pedidos_pendientes_idx  on public.pedidos (creado_en) where estado = 'pendiente_pago';
create index pedidos_telefono_pend_idx on public.pedidos (telefono) where estado = 'pendiente_pago';
create index pedidos_correo_pend_idx   on public.pedidos (correo)   where estado = 'pendiente_pago';
create index pedidos_whatsapp_idx    on public.pedidos (whatsapp_telefono) where consentimiento_whatsapp;

create trigger pedidos_actualizado_en before update on public.pedidos
  for each row execute function privado.poner_actualizado_en();

-- ---------------------------------------------------------------------------
-- eventos: bitácora inmutable y sin datos personales
-- ---------------------------------------------------------------------------
create table public.eventos (
  id           bigint generated always as identity primary key,
  tipo         text not null check (tipo in (
                 'pedido_creado',
                 'pedido_reemplazado',        -- cancelado por exceder 3 pendientes (S-62)
                 'checkout_creado',
                 'webhook_pago',              -- evento de pago procesado por marcar_pedido_pagado
                 'webhook_pasarela',          -- otros eventos de Recurrente (fallido, reembolso…)
                 'webhook_firma_invalida',
                 'pago_confirmado',
                 'pago_en_revision',          -- monto, moneda o checkout no coinciden (S-03)
                 'pago_adicional_revisar',    -- otro pago para un pedido ya pagado
                 'existencias_insuficientes', -- S-05
                 'estado_cambiado',
                 'pedido_expirado',
                 'whatsapp_enviado',
                 'whatsapp_fallido',
                 'whatsapp_estado',           -- sent / delivered / read / failed (webhook de Meta)
                 'whatsapp_baja',
                 'limite_excedido',
                 'purga',
                 'pedido_anonimizado',
                 'error'
               )),
  origen       text not null check (origen in ('pasarela', 'whatsapp', 'sistema', 'admin')),
  -- Id del proveedor: id del evento de Recurrente (svix-id) o, para WhatsApp, «wamid:estado».
  id_externo   text check (char_length(id_externo) between 1 and 200),
  pedido_id    uuid references public.pedidos (id) on delete set null,
  actor        uuid,   -- auth.uid() del administrador cuando origen = 'admin'
  resultado    text check (char_length(resultado) <= 60),
  detalle      jsonb not null default '{}'::jsonb,
  creado_en    timestamptz not null default now(),

  constraint eventos_detalle_objeto check (
    jsonb_typeof(detalle) = 'object' and octet_length(detalle::text) <= 16384),
  constraint eventos_sin_datos_personales check (not privado.contiene_datos_personales(detalle)),
  -- Idempotencia: el mismo evento de un proveedor se registra una sola vez.
  constraint eventos_id_externo_unico unique (origen, id_externo),
  -- Una firma inválida no reserva el id (si no, un atacante «gastaría» el id de un evento legítimo).
  constraint eventos_firma_invalida_sin_id check (tipo <> 'webhook_firma_invalida' or id_externo is null)
);

create index eventos_pedido_idx on public.eventos (pedido_id, creado_en);
create index eventos_tipo_idx   on public.eventos (tipo, creado_en desc);

-- Sin UPDATE nunca. DELETE solo desde privado/public.purgar_datos_vencidos
-- (contexto de transacción 'purga'). Sin TRUNCATE.
create or replace function privado.eventos_inmutables()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'DELETE' and current_setting('stidegym.contexto', true) = 'purga' then
    return old;
  end if;
  -- El ON DELETE SET NULL de pedidos no debe bloquearse si algún día se borra un pedido en una purga.
  if tg_op = 'UPDATE' and current_setting('stidegym.contexto', true) = 'purga'
     and new.pedido_id is null and old.pedido_id is not null
     and (new.tipo, new.origen, new.id_externo, new.resultado, new.detalle, new.creado_en)
         is not distinct from (old.tipo, old.origen, old.id_externo, old.resultado, old.detalle, old.creado_en) then
    return new;
  end if;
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

-- ---------------------------------------------------------------------------
-- Máquina de estados e inmutabilidad de importes (S-03, S-47)
--
-- Contextos (variable de transacción stidegym.contexto, que solo fijan las
-- funciones security definer de la migración 04; PostgREST no permite fijarla):
--   'pago'        marcar_pedido_pagado: pendiente_pago|cancelado → pagado|revision
--   'sistema'     expiración y reemplazo: pendiente_pago → cancelado
--   'anonimizar'  anonimizar_pedido / purga: solo datos personales
-- Sin contexto (panel de administración o service_role directo):
--   pendiente_pago → cancelado
--   pagado         → en_preparacion | reembolsado
--   en_preparacion → enviado | entregado (recogido en el gimnasio) | reembolsado
--   enviado        → entregado | reembolsado
--   entregado      → reembolsado
--   revision       → cancelado | reembolsado
-- Nadie pasa un pedido a «pagado» ni a «revision» fuera de marcar_pedido_pagado.
-- Cada cambio de estado deja un evento 'estado_cambiado'.
-- ---------------------------------------------------------------------------
create or replace function privado.pedidos_controlar_cambios()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_ctx        text := coalesce(current_setting('stidegym.contexto', true), '');
  v_permitidos text[];
  v_actor      uuid;
begin
  -- Importes, líneas y datos de pago: inmutables para todos.
  if (new.id, new.numero, new.lineas, new.subtotal_centavos, new.envio_centavos,
      new.total_centavos, new.moneda, new.pasarela, new.creado_en,
      new.terminos_aceptados_en, new.terminos_version, new.metodo_entrega,
      new.consentimiento_whatsapp, new.consentimiento_whatsapp_en,
      new.consentimiento_whatsapp_texto, new.consentimiento_whatsapp_version,
      new.clave_idempotencia)
     is distinct from
     (old.id, old.numero, old.lineas, old.subtotal_centavos, old.envio_centavos,
      old.total_centavos, old.moneda, old.pasarela, old.creado_en,
      old.terminos_aceptados_en, old.terminos_version, old.metodo_entrega,
      old.consentimiento_whatsapp, old.consentimiento_whatsapp_en,
      old.consentimiento_whatsapp_texto, old.consentimiento_whatsapp_version,
      old.clave_idempotencia) then
    raise exception 'Los importes, las líneas y las constancias de un pedido no se pueden modificar.'
      using errcode = 'insufficient_privilege';
  end if;

  -- El checkout y el pago se asignan una sola vez.
  if (old.pasarela_checkout_id is not null and new.pasarela_checkout_id is distinct from old.pasarela_checkout_id)
     or (old.pasarela_pago_id is not null and new.pasarela_pago_id is distinct from old.pasarela_pago_id) then
    raise exception 'El checkout y el pago de un pedido no se pueden reasignar.'
      using errcode = 'insufficient_privilege';
  end if;

  if new.estado is not distinct from old.estado then
    return new;
  end if;

  if v_ctx = 'pago' then
    v_permitidos := case old.estado
      when 'pendiente_pago' then array['pagado', 'revision']
      when 'cancelado'      then array['pagado', 'revision']
      else array[]::text[] end;
  elsif v_ctx = 'sistema' then
    v_permitidos := case old.estado
      when 'pendiente_pago' then array['cancelado']
      else array[]::text[] end;
  elsif v_ctx = '' then
    v_permitidos := case old.estado
      when 'pendiente_pago' then array['cancelado']
      when 'pagado'         then array['en_preparacion', 'reembolsado']
      when 'en_preparacion' then array['enviado', 'entregado', 'reembolsado']
      when 'enviado'        then array['entregado', 'reembolsado']
      when 'entregado'      then array['reembolsado']
      when 'revision'       then array['cancelado', 'reembolsado']
      else array[]::text[] end;
  else
    v_permitidos := array[]::text[];
  end if;

  if not (new.estado = any (v_permitidos)) then
    raise exception 'Transición de estado no permitida: % → %.', old.estado, new.estado
      using errcode = 'PT409',
            detail = jsonb_build_object('de', old.estado, 'a', new.estado,
                                        'permitidos', to_jsonb(v_permitidos))::text;
  end if;

  -- Campos derivados que el administrador no edita directamente.
  if new.estado = 'cancelado' then
    new.cancelado_en := now();
    if v_ctx = '' then
      new.motivo_cancelacion := 'administrador';
    end if;
  elsif old.estado = 'cancelado' then
    new.motivo_cancelacion := null;
  end if;

  if v_ctx = '' then
    v_actor := nullif(current_setting('request.jwt.claim.sub', true), '')::uuid;
    if v_actor is null then
      v_actor := nullif((nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub'), '')::uuid;
    end if;
  end if;

  insert into public.eventos (tipo, origen, pedido_id, actor, resultado, detalle)
  values ('estado_cambiado',
          case when v_ctx = '' then 'admin' else 'sistema' end,
          new.id, v_actor, new.estado,
          jsonb_build_object('de', old.estado, 'a', new.estado,
                             'contexto', nullif(v_ctx, '')));
  return new;
end;
$$;

create trigger pedidos_controlar_cambios
  before update on public.pedidos
  for each row execute function privado.pedidos_controlar_cambios();

-- Los pedidos no se borran (conservación fiscal); se anonimizan (S-52).
create or replace function privado.pedidos_sin_delete()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_setting('stidegym.contexto', true) = 'purga' then
    return old;
  end if;
  raise exception 'Los pedidos no se borran: use anonimizar_pedido().'
    using errcode = 'insufficient_privilege';
end;
$$;

create trigger pedidos_sin_delete
  before delete on public.pedidos
  for each row execute function privado.pedidos_sin_delete();

-- ---------------------------------------------------------------------------
-- whatsapp_bajas (S-23)
-- Una fila por número con la fecha de la ÚLTIMA baja. Un pedido puede recibir
-- plantillas solo si su consentimiento es posterior a esa fecha: así un opt-in
-- nuevo y explícito en un checkout posterior levanta la baja solo para ese
-- pedido, y la constancia de la baja se conserva. [Decisión a confirmar con Legal]
-- ---------------------------------------------------------------------------
create table public.whatsapp_bajas (
  telefono_e164  public.telefono_gt primary key,
  fecha          timestamptz not null default now(),
  origen         text not null check (origen in ('respuesta_whatsapp', 'administrador', 'solicitud_privacidad')),
  creado_en      timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- limites_peticiones (S-60): una fila por petición, ventana deslizante.
-- clave_hash = HMAC-SHA256(ip, LIMITE_SAL) en hex; la IP en claro no se guarda.
-- Se purga a las 48 h.
-- ---------------------------------------------------------------------------
create table public.limites_peticiones (
  id          bigint generated always as identity primary key,
  ambito      text not null check (ambito ~ '^[a-z][a-z0-9_-]{1,39}$'),
  clave_hash  text not null check (clave_hash ~ '^[0-9a-f]{64}$'),
  creado_en   timestamptz not null default now()
);
create index limites_peticiones_idx on public.limites_peticiones (ambito, clave_hash, creado_en);
