-- =============================================================================
-- StideGym · 04 · Funciones de pedidos (security definer, search_path fijo).
--
-- Todas: EXECUTE revocado a public, anon y authenticated; concedido solo a
-- service_role. Las llaman las Edge Functions con la service_role.
--
-- Errores que devuelven (PostgREST traduce SQLSTATE «PTxxx» a HTTP xxx):
--   PT422  datos inválidos (mensaje = código; detail = JSON con el campo o restricción)
--   PT409  variante no disponible o sin existencias (detail = JSON con la lista)
--   PT404  pedido no encontrado
-- =============================================================================

-- Normaliza un teléfono a +502XXXXXXXX (acepta «5555 1234», «5555-1234», «+502 5555 1234»).
create or replace function privado.normalizar_telefono(p text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when p is null or btrim(p) = '' then null
    when regexp_replace(p, '[\s-]', '', 'g') ~ '^[0-9]{8}$'
      then '+502' || regexp_replace(p, '[\s-]', '', 'g')
    when regexp_replace(p, '[\s-]', '', 'g') ~ '^502[0-9]{8}$'
      then '+' || regexp_replace(p, '[\s-]', '', 'g')
    else regexp_replace(p, '[\s-]', '', 'g')
  end;
$$;

-- ---------------------------------------------------------------------------
-- crear_pedido_pendiente
-- Recibe SOLO ids de variante y cantidades en p_lineas:
--   [{ "variante_id": "<uuid>", "cantidad": 2 }, …]
-- Cualquier otra clave (p. ej. un «precio») se ignora. Precio, existencias,
-- nombre y envío se leen de la base. No descuenta existencias: eso ocurre al
-- confirmarse el pago (marcar_pedido_pagado).
-- ---------------------------------------------------------------------------
create or replace function public.crear_pedido_pendiente(
  p_lineas                  jsonb,
  p_nombre                  text,
  p_correo                  text,
  p_telefono                text,
  p_metodo_entrega          text,
  p_terminos_version        text,
  p_departamento            text     default null,
  p_municipio               text     default null,
  p_zona                    smallint default null,
  p_direccion               text     default null,
  p_referencias             text     default null,
  p_nit                     text     default 'CF',
  p_nombre_factura          text     default null,
  p_notas                   text     default null,
  p_consentimiento_whatsapp boolean  default false,
  p_whatsapp_telefono       text     default null,
  p_consentimiento_texto    text     default null,
  p_consentimiento_version  text     default null
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_item          jsonb;
  v_problemas     jsonb := '[]'::jsonb;
  v_lineas        jsonb := '[]'::jsonb;
  v_subtotal      bigint := 0;
  v_envio         integer := 0;
  v_zona_id       uuid;
  v_nit           text;
  v_tel           text;
  v_wa_tel        text;
  v_pedido        public.pedidos;
  v_restriccion   text;
  r               record;
begin
  -- 1. Forma de p_lineas -----------------------------------------------------
  if p_lineas is null or jsonb_typeof(p_lineas) <> 'array'
     or jsonb_array_length(p_lineas) not between 1 and 20 then
    raise exception 'lineas_invalidas'
      using errcode = 'PT422', detail = '{"campo":"lineas","motivo":"entre 1 y 20 líneas"}';
  end if;

  for v_item in select value from jsonb_array_elements(p_lineas) loop
    if jsonb_typeof(v_item) <> 'object'
       or jsonb_typeof(v_item -> 'variante_id') is distinct from 'string'
       or (v_item ->> 'variante_id') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
       or jsonb_typeof(v_item -> 'cantidad') is distinct from 'number'
       or (v_item ->> 'cantidad') !~ '^[0-9]{1,2}$'
       or (v_item ->> 'cantidad')::int not between 1 and 10 then
      raise exception 'lineas_invalidas'
        using errcode = 'PT422',
              detail = '{"campo":"lineas","motivo":"cada línea necesita variante_id (uuid) y cantidad entera de 1 a 10"}';
    end if;
  end loop;

  -- 2. Precios y existencias desde la base (cantidades agrupadas por variante)
  for r in
    with pedidas as (
      select (value ->> 'variante_id')::uuid as variante_id,
             sum((value ->> 'cantidad')::int)  as cantidad,
             min(ordinality)                   as posicion
      from jsonb_array_elements(p_lineas) with ordinality
      group by 1
    )
    select pe.variante_id, pe.cantidad, pe.posicion,
           v.id is not null as existe,
           coalesce(v.activa and privado.producto_es_publico(v.producto_id), false) as vendible,
           v.producto_id, v.sku, v.sabor, v.tamano, v.precio_centavos, v.existencias,
           p.nombre as producto, m.nombre as marca
    from pedidas pe
    left join public.variantes v on v.id = pe.variante_id
    left join public.productos p on p.id = v.producto_id
    left join public.marcas m    on m.id = p.marca_id
    order by pe.posicion
  loop
    if not r.vendible then
      v_problemas := v_problemas || jsonb_build_object(
        'variante_id', r.variante_id, 'motivo', 'no_disponible');
    elsif r.cantidad > 10 then
      v_problemas := v_problemas || jsonb_build_object(
        'variante_id', r.variante_id, 'motivo', 'maximo_10_unidades');
    elsif r.existencias < r.cantidad then
      v_problemas := v_problemas || jsonb_build_object(
        'variante_id', r.variante_id, 'motivo', 'existencias_insuficientes',
        'disponibles', r.existencias);
    else
      v_lineas := v_lineas || jsonb_build_object(
        'variante_id',              r.variante_id,
        'producto_id',              r.producto_id,
        'sku',                      r.sku,
        'producto',                 r.producto,
        'marca',                    r.marca,
        'sabor',                    r.sabor,
        'tamano',                   r.tamano,
        'precio_unitario_centavos', r.precio_centavos,
        'cantidad',                 r.cantidad,
        'subtotal_centavos',        r.precio_centavos::bigint * r.cantidad);
      v_subtotal := v_subtotal + r.precio_centavos::bigint * r.cantidad;
    end if;
  end loop;

  if jsonb_array_length(v_problemas) > 0 then
    raise exception 'variantes_no_disponibles'
      using errcode = 'PT409', detail = v_problemas::text;
  end if;

  -- 3. Entrega y envío ----------------------------------------------------------
  if p_metodo_entrega = 'domicilio' then
    select z.id, z.tarifa_centavos into v_zona_id, v_envio
    from public.zonas_envio z
    where z.activa
      and z.departamento = btrim(p_departamento)
      and (z.municipio is null or lower(z.municipio) = lower(btrim(p_municipio)))
      and (z.zona is null or z.zona = p_zona)
    order by (z.municipio is not null) desc, (z.zona is not null) desc
    limit 1;

    if v_zona_id is null then
      raise exception 'sin_cobertura'
        using errcode = 'PT422', detail = '{"campo":"municipio","motivo":"sin_cobertura"}';
    end if;
  elsif p_metodo_entrega = 'recoger' then
    v_envio := 0;
  else
    raise exception 'datos_invalidos'
      using errcode = 'PT422', detail = '{"campo":"metodo_entrega"}';
  end if;

  if v_subtotal + v_envio <= 0 then
    raise exception 'total_invalido' using errcode = 'PT422', detail = '{"campo":"total"}';
  end if;

  -- 4. Normalización ----------------------------------------------------------
  v_nit := upper(regexp_replace(coalesce(p_nit, ''), '[\s-]', '', 'g'));
  if v_nit = '' then v_nit := 'CF'; end if;
  v_tel := privado.normalizar_telefono(p_telefono);
  if p_consentimiento_whatsapp then
    v_wa_tel := coalesce(privado.normalizar_telefono(p_whatsapp_telefono), v_tel);
    if nullif(btrim(p_consentimiento_texto), '') is null
       or nullif(btrim(p_consentimiento_version), '') is null then
      raise exception 'datos_invalidos'
        using errcode = 'PT422', detail = '{"campo":"consentimiento_whatsapp","motivo":"falta texto o versión"}';
    end if;
  end if;

  -- 5. Inserción (las restricciones de la tabla validan el resto) --------------
  begin
    insert into public.pedidos (
      nombre, correo, telefono,
      metodo_entrega, zona_envio_id, departamento, municipio, zona, direccion, referencias,
      nit, nombre_factura, notas,
      terminos_aceptados_en, terminos_version,
      consentimiento_whatsapp, whatsapp_telefono, consentimiento_whatsapp_en,
      consentimiento_whatsapp_texto, consentimiento_whatsapp_version, consentimiento_whatsapp_canal,
      lineas, subtotal_centavos, envio_centavos, total_centavos
    ) values (
      btrim(p_nombre), lower(btrim(p_correo)), v_tel,
      p_metodo_entrega,
      v_zona_id,
      case when p_metodo_entrega = 'domicilio' then btrim(p_departamento) end,
      case when p_metodo_entrega = 'domicilio' then nullif(btrim(p_municipio), '') end,
      case when p_metodo_entrega = 'domicilio' then p_zona end,
      case when p_metodo_entrega = 'domicilio' then nullif(btrim(p_direccion), '') end,
      case when p_metodo_entrega = 'domicilio' then nullif(btrim(p_referencias), '') end,
      v_nit,
      case when v_nit <> 'CF' then nullif(btrim(p_nombre_factura), '') end,
      nullif(btrim(p_notas), ''),
      now(), nullif(btrim(p_terminos_version), ''),
      coalesce(p_consentimiento_whatsapp, false),
      case when p_consentimiento_whatsapp then v_wa_tel end,
      case when p_consentimiento_whatsapp then now() end,
      case when p_consentimiento_whatsapp then btrim(p_consentimiento_texto) end,
      case when p_consentimiento_whatsapp then btrim(p_consentimiento_version) end,
      case when p_consentimiento_whatsapp then 'checkout_web' end,
      v_lineas, v_subtotal, v_envio, v_subtotal + v_envio
    )
    returning * into v_pedido;
  exception
    when check_violation or not_null_violation or string_data_right_truncation then
      get stacked diagnostics v_restriccion = constraint_name;
      raise exception 'datos_invalidos'
        using errcode = 'PT422',
              detail = jsonb_build_object('restriccion', coalesce(nullif(v_restriccion, ''), sqlerrm))::text;
  end;

  insert into public.eventos (tipo, origen, pedido_id, resultado, detalle)
  values ('pedido_creado', 'sistema', v_pedido.id, 'pendiente_pago',
          jsonb_build_object('total_centavos', v_pedido.total_centavos,
                             'lineas', jsonb_array_length(v_pedido.lineas)));

  return jsonb_build_object(
    'pedido_id',         v_pedido.id,
    'numero',            v_pedido.numero,
    'token_consulta',    v_pedido.token_consulta,
    'lineas',            v_pedido.lineas,
    'subtotal_centavos', v_pedido.subtotal_centavos,
    'envio_centavos',    v_pedido.envio_centavos,
    'total_centavos',    v_pedido.total_centavos,
    'moneda',            v_pedido.moneda,
    'expira_en',         v_pedido.expira_en);
end;
$$;

-- ---------------------------------------------------------------------------
-- registrar_checkout_pedido: guarda el id del checkout creado en la pasarela.
-- Idempotente si se repite con el mismo id; un pedido tiene un solo checkout
-- (si el cliente reintenta tras un rechazo, se crea un pedido nuevo).
-- ---------------------------------------------------------------------------
create or replace function public.registrar_checkout_pedido(
  p_pedido_id    uuid,
  p_checkout_id  text
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_pedido public.pedidos;
begin
  select * into v_pedido from public.pedidos where id = p_pedido_id for update;
  if not found then
    raise exception 'pedido_no_encontrado' using errcode = 'PT404';
  end if;
  if v_pedido.pasarela_checkout_id = p_checkout_id then
    return jsonb_build_object('pedido_id', v_pedido.id, 'numero', v_pedido.numero, 'resultado', 'ya_registrado');
  end if;
  if v_pedido.pasarela_checkout_id is not null or v_pedido.estado <> 'pendiente_pago' then
    raise exception 'checkout_no_asignable'
      using errcode = 'PT409',
            detail = jsonb_build_object('estado', v_pedido.estado,
                                        'tiene_checkout', v_pedido.pasarela_checkout_id is not null)::text;
  end if;

  update public.pedidos set pasarela_checkout_id = p_checkout_id where id = p_pedido_id;

  insert into public.eventos (tipo, origen, pedido_id, resultado, detalle)
  values ('checkout_creado', 'sistema', p_pedido_id, 'ok',
          jsonb_build_object('checkout_id', p_checkout_id));

  return jsonb_build_object('pedido_id', v_pedido.id, 'numero', v_pedido.numero, 'resultado', 'registrado');
end;
$$;

-- ---------------------------------------------------------------------------
-- marcar_pedido_pagado: lo llama webhook-pago DESPUÉS de verificar la firma.
--
-- Idempotente en dos niveles:
--   1. Por id de evento de la pasarela (eventos_id_externo_unico + advisory lock):
--      el mismo webhook dos veces → 'duplicado', sin cambios.
--   2. Por estado del pedido (fila bloqueada FOR UPDATE): otro evento para un
--      pedido ya pagado → 'ya_pagado', sin descontar existencias otra vez.
--
-- Resultados (campo «resultado»):
--   pagado                    pedido pasó a pagado y se descontaron existencias
--   ya_pagado                 el pedido ya estaba pagado con ese mismo pago
--   duplicado                 este id de evento ya se procesó (trae resultado_original)
--   pago_adicional_revisar    el pedido ya estaba pagado con OTRO id de pago (posible doble cobro)
--   monto_no_coincide         el monto o la moneda no cuadran con el pedido: NO se marca pagado
--   pedido_cancelado_revisar  pago para un pedido cancelado a mano: NO se marca pagado
--   pedido_no_encontrado      ningún pedido tiene ese checkout
-- Todos dejan constancia en eventos. Si al pagar faltan existencias, el pedido
-- se marca pagado igualmente (el dinero ya se cobró), las existencias se llevan
-- a 0, faltan_existencias = true y se registra 'existencias_insuficientes'.
-- ---------------------------------------------------------------------------
create or replace function public.marcar_pedido_pagado(
  p_evento_id       text,
  p_checkout_id     text,
  p_pago_id         text,
  p_monto_centavos  integer,
  p_moneda          text,
  p_detalle         jsonb default '{}'::jsonb
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_previo     public.eventos;
  v_pedido     public.pedidos;
  v_resultado  text;
  v_faltantes  jsonb := '[]'::jsonb;
  v_linea      record;
  v_disp       integer;
begin
  if nullif(btrim(p_evento_id), '') is null or nullif(btrim(p_checkout_id), '') is null
     or nullif(btrim(p_pago_id), '') is null or p_monto_centavos is null or p_moneda is null then
    raise exception 'datos_invalidos' using errcode = 'PT422';
  end if;

  -- Serializa el procesamiento del mismo id de evento.
  perform pg_advisory_xact_lock(hashtextextended('pasarela:' || p_evento_id, 0));

  select * into v_previo
  from public.eventos
  where origen = 'pasarela' and id_externo = p_evento_id;

  if found then
    return jsonb_build_object(
      'resultado',          'duplicado',
      'resultado_original', v_previo.resultado,
      'pedido_id',          v_previo.pedido_id,
      'numero',             (select numero from public.pedidos where id = v_previo.pedido_id));
  end if;

  select * into v_pedido
  from public.pedidos
  where pasarela_checkout_id = p_checkout_id
  for update;

  if not found then
    v_resultado := 'pedido_no_encontrado';
  elsif v_pedido.estado in ('pagado', 'en_preparacion', 'enviado', 'entregado', 'reembolsado') then
    v_resultado := case when v_pedido.pasarela_pago_id = p_pago_id
                        then 'ya_pagado' else 'pago_adicional_revisar' end;
  elsif v_pedido.estado = 'cancelado' and v_pedido.motivo_cancelacion <> 'expirado' then
    v_resultado := 'pedido_cancelado_revisar';
  elsif p_monto_centavos <> v_pedido.total_centavos or upper(p_moneda) <> v_pedido.moneda then
    v_resultado := 'monto_no_coincide';
  else
    -- Descuento de existencias, en orden de id para evitar interbloqueos.
    for v_linea in
      select (l ->> 'variante_id')::uuid as variante_id,
             sum((l ->> 'cantidad')::int) as cantidad
      from jsonb_array_elements(v_pedido.lineas) as l
      group by 1
      order by 1
    loop
      select existencias into v_disp
      from public.variantes
      where id = v_linea.variante_id
      for update;

      if not found then
        v_faltantes := v_faltantes || jsonb_build_object(
          'variante_id', v_linea.variante_id, 'pedidas', v_linea.cantidad, 'disponibles', 0,
          'motivo', 'variante_eliminada');
      else
        if v_disp < v_linea.cantidad then
          v_faltantes := v_faltantes || jsonb_build_object(
            'variante_id', v_linea.variante_id, 'pedidas', v_linea.cantidad, 'disponibles', v_disp);
        end if;
        update public.variantes
        set existencias = greatest(existencias - v_linea.cantidad, 0)
        where id = v_linea.variante_id;
      end if;
    end loop;

    update public.pedidos
    set estado             = 'pagado',
        motivo_cancelacion = null,
        cancelado_en       = null,
        pagado_en          = now(),
        pasarela_pago_id   = p_pago_id,
        faltan_existencias = jsonb_array_length(v_faltantes) > 0
    where id = v_pedido.id;

    v_resultado := 'pagado';
  end if;

  -- Constancia del webhook (reserva el id de evento: idempotencia).
  insert into public.eventos (tipo, origen, id_externo, pedido_id, resultado, detalle)
  values ('webhook_pago', 'pasarela', p_evento_id, v_pedido.id, v_resultado,
          jsonb_build_object(
            'checkout_id',     p_checkout_id,
            'pago_id',         p_pago_id,
            'monto_centavos',  p_monto_centavos,
            'moneda',          p_moneda,
            'total_pedido',    v_pedido.total_centavos,
            'estado_previo',   v_pedido.estado,
            'pasarela',        coalesce(p_detalle, '{}'::jsonb)));

  if v_resultado = 'pagado' then
    insert into public.eventos (tipo, origen, pedido_id, resultado, detalle)
    values ('pago_confirmado', 'sistema', v_pedido.id, 'pagado',
            jsonb_build_object('pago_id', p_pago_id, 'tras_expiracion', v_pedido.estado = 'cancelado'));
    if jsonb_array_length(v_faltantes) > 0 then
      insert into public.eventos (tipo, origen, pedido_id, resultado, detalle)
      values ('existencias_insuficientes', 'sistema', v_pedido.id, 'revisar',
              jsonb_build_object('faltantes', v_faltantes));
    end if;
  end if;

  return jsonb_build_object(
    'resultado',  v_resultado,
    'pedido_id',  v_pedido.id,
    'numero',     v_pedido.numero,
    'faltantes',  v_faltantes);
end;
$$;

-- ---------------------------------------------------------------------------
-- cambiar_estado_pedido: transiciones del panel (vía Edge Function de admin).
-- «pagado» no se puede poner a mano: solo marcar_pedido_pagado.
-- Las existencias NO se devuelven automáticamente al cancelar o reembolsar
-- (el encargado decide si el producto vuelve al estante y lo ajusta en el panel).
-- ---------------------------------------------------------------------------
create or replace function public.cambiar_estado_pedido(
  p_pedido_id  uuid,
  p_estado     text,
  p_actor      text,
  p_nota       text default null
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_pedido     public.pedidos;
  v_permitidos text[];
begin
  if nullif(btrim(p_actor), '') is null or char_length(p_actor) > 254
     or char_length(p_nota) > 500 then
    raise exception 'datos_invalidos' using errcode = 'PT422';
  end if;

  select * into v_pedido from public.pedidos where id = p_pedido_id for update;
  if not found then
    raise exception 'pedido_no_encontrado' using errcode = 'PT404';
  end if;

  v_permitidos := case v_pedido.estado
    when 'pendiente_pago' then array['cancelado']
    when 'pagado'         then array['en_preparacion', 'reembolsado']
    when 'en_preparacion' then array['enviado', 'entregado', 'reembolsado']   -- entregado = recogido en el gimnasio
    when 'enviado'        then array['entregado', 'reembolsado']
    when 'entregado'      then array['reembolsado']
    else array[]::text[]
  end;

  if not (p_estado = any (v_permitidos)) then
    raise exception 'transicion_no_permitida'
      using errcode = 'PT409',
            detail = jsonb_build_object('de', v_pedido.estado, 'a', p_estado,
                                        'permitidos', to_jsonb(v_permitidos))::text;
  end if;

  update public.pedidos
  set estado             = p_estado,
      motivo_cancelacion = case when p_estado = 'cancelado' then 'administrador' end,
      cancelado_en       = case when p_estado = 'cancelado' then now() else cancelado_en end
  where id = p_pedido_id;

  insert into public.eventos (tipo, origen, pedido_id, resultado, detalle)
  values ('estado_cambiado', 'admin', p_pedido_id, p_estado,
          jsonb_build_object('de', v_pedido.estado, 'a', p_estado, 'actor', p_actor, 'nota', p_nota));

  return jsonb_build_object('pedido_id', p_pedido_id, 'numero', v_pedido.numero,
                            'de', v_pedido.estado, 'a', p_estado);
end;
$$;

-- ---------------------------------------------------------------------------
-- cancelar_pedidos_vencidos: pendientes de pago con más de 60 min → cancelado
-- (motivo 'expirado'). Pensada para pg_cron cada 5–15 min. Un pago que llegue
-- después todavía se acepta en marcar_pedido_pagado.
-- ---------------------------------------------------------------------------
create or replace function public.cancelar_pedidos_vencidos()
returns integer
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_n integer;
begin
  with vencidos as (
    update public.pedidos
    set estado = 'cancelado', motivo_cancelacion = 'expirado', cancelado_en = now()
    where estado = 'pendiente_pago' and expira_en < now()
    returning id
  ), registrados as (
    insert into public.eventos (tipo, origen, pedido_id, resultado)
    select 'pedido_expirado', 'sistema', id, 'cancelado' from vencidos
    returning 1
  )
  select count(*) into v_n from registrados;
  return v_n;
end;
$$;

-- ---------------------------------------------------------------------------
-- registrar_evento: para las Edge Functions (WhatsApp enviado/fallido/estado,
-- webhooks de pasarela que no son de pago, firmas inválidas, errores).
-- Idempotente por (origen, id_externo): devuelve registrado=false si ya existía.
-- ---------------------------------------------------------------------------
create or replace function public.registrar_evento(
  p_tipo        text,
  p_origen      text,
  p_id_externo  text  default null,
  p_pedido_id   uuid  default null,
  p_resultado   text  default null,
  p_detalle     jsonb default '{}'::jsonb
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_id bigint;
begin
  if p_tipo in ('webhook_pago', 'pago_confirmado', 'estado_cambiado', 'pedido_creado') then
    -- Estos los escriben solo las funciones que hacen el cambio.
    raise exception 'tipo_reservado' using errcode = 'PT422';
  end if;

  begin
    insert into public.eventos (tipo, origen, id_externo, pedido_id, resultado, detalle)
    values (p_tipo, p_origen, nullif(btrim(p_id_externo), ''), p_pedido_id, p_resultado,
            coalesce(p_detalle, '{}'::jsonb))
    on conflict (origen, id_externo) do nothing
    returning id into v_id;
  exception
    when check_violation or not_null_violation or foreign_key_violation then
      raise exception 'datos_invalidos' using errcode = 'PT422', detail = sqlerrm;
  end;

  return jsonb_build_object('registrado', v_id is not null, 'evento_id', v_id);
end;
$$;

-- ---------------------------------------------------------------------------
-- registrar_baja_whatsapp: el cliente respondió «BAJA». Marca todos sus pedidos
-- con consentimiento para que whatsapp-notificar no le escriba más.
-- ---------------------------------------------------------------------------
create or replace function public.registrar_baja_whatsapp(
  p_telefono    text,
  p_id_externo  text default null
)
returns integer
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_tel text := privado.normalizar_telefono(p_telefono);
  v_n   integer;
begin
  if v_tel is null or v_tel !~ '^\+502[2-7][0-9]{7}$' then
    raise exception 'datos_invalidos' using errcode = 'PT422', detail = '{"campo":"telefono"}';
  end if;

  update public.pedidos
  set whatsapp_baja_en = now()
  where consentimiento_whatsapp and whatsapp_telefono = v_tel and whatsapp_baja_en is null;
  get diagnostics v_n = row_count;

  insert into public.eventos (tipo, origen, id_externo, resultado, detalle)
  values ('whatsapp_baja', 'whatsapp', nullif(btrim(p_id_externo), ''), 'ok',
          jsonb_build_object('pedidos_afectados', v_n))
  on conflict (origen, id_externo) do nothing;

  return v_n;
end;
$$;

-- ---------------------------------------------------------------------------
-- Permisos: solo service_role ejecuta estas funciones.
-- ---------------------------------------------------------------------------
revoke all on function privado.normalizar_telefono(text) from public, anon, authenticated;
grant execute on function privado.normalizar_telefono(text) to service_role;

revoke all on function public.crear_pedido_pendiente(jsonb, text, text, text, text, text, text, text, smallint, text, text, text, text, text, boolean, text, text, text)
  from public, anon, authenticated;
revoke all on function public.registrar_checkout_pedido(uuid, text)                       from public, anon, authenticated;
revoke all on function public.marcar_pedido_pagado(text, text, text, integer, text, jsonb) from public, anon, authenticated;
revoke all on function public.cambiar_estado_pedido(uuid, text, text, text)               from public, anon, authenticated;
revoke all on function public.cancelar_pedidos_vencidos()                                 from public, anon, authenticated;
revoke all on function public.registrar_evento(text, text, text, uuid, text, jsonb)        from public, anon, authenticated;
revoke all on function public.registrar_baja_whatsapp(text, text)                         from public, anon, authenticated;

grant execute on function public.crear_pedido_pendiente(jsonb, text, text, text, text, text, text, text, smallint, text, text, text, text, text, boolean, text, text, text)
  to service_role;
grant execute on function public.registrar_checkout_pedido(uuid, text)                       to service_role;
grant execute on function public.marcar_pedido_pagado(text, text, text, integer, text, jsonb) to service_role;
grant execute on function public.cambiar_estado_pedido(uuid, text, text, text)               to service_role;
grant execute on function public.cancelar_pedidos_vencidos()                                 to service_role;
grant execute on function public.registrar_evento(text, text, text, uuid, text, jsonb)        to service_role;
grant execute on function public.registrar_baja_whatsapp(text, text)                         to service_role;
