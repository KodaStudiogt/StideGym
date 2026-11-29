-- =============================================================================
-- StideGym · 04 · Funciones de pedidos (security definer, search_path = '').
--
-- Todas: EXECUTE revocado a public, anon y authenticated; concedido solo a
-- service_role (S-41). Las llaman las Edge Functions con la clave secreta.
--
-- Errores (PostgREST traduce SQLSTATE «PTxxx» a HTTP xxx):
--   PT422  datos inválidos   (detail = JSON con el campo o la restricción)
--   PT409  variante no disponible o sin existencias (detail = JSON con la lista)
--   PT404  pedido no encontrado
--   PT503  tope global de pedidos pendientes (S-62)
-- =============================================================================

-- Normaliza a +502XXXXXXXX («5555 1234», «5555-1234», «+502 5555 1234», «502…»).
create or replace function privado.normalizar_telefono(p text)
returns text
language sql
immutable
set search_path = ''
as $$
  with t as (select regexp_replace(coalesce(p, ''), '[\s().-]', '', 'g') as v)
  select case
    when v = ''                     then null
    when v ~ '^[0-9]{8}$'           then '+502' || v
    when v ~ '^502[0-9]{8}$'        then '+' || v
    when v ~ '^00502[0-9]{8}$'      then '+' || substr(v, 3)
    else v
  end
  from t;
$$;

create or replace function privado.hash_token(p text)
returns bytea
language sql
immutable
set search_path = ''
as $$
  select pg_catalog.sha256(convert_to(p, 'UTF8'));
$$;

-- 256 bits aleatorios en hex (64 caracteres).
create or replace function privado.nuevo_token()
returns text
language sql
volatile
set search_path = ''
as $$
  select encode(extensions.gen_random_bytes(32), 'hex');
$$;

create or replace function privado.enmascarar_correo(p text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when p is null or position('@' in p) < 2 then null
    else left(p, 1) || '***' || substr(p, position('@' in p))
  end;
$$;

-- ---------------------------------------------------------------------------
-- crear_pedido_pendiente (S-01, S-02, S-07, S-22, S-23, S-43, S-62)
-- p_lineas lleva SOLO ids de variante y cantidades:
--   [{ "variante_id": "<uuid>", "cantidad": 2 }, …]
-- Cualquier otra clave (precio, total…) se ignora. Precio, existencias, nombres
-- y envío se leen de la base. No reserva ni descuenta existencias (S-05).
-- Devuelve token_consulta EN CLARO una sola vez: la Edge Function lo pone en la
-- success_url y no lo registra en logs. En la base solo queda su hash.
-- Con la misma p_clave_idempotencia devuelve el mismo pedido (repetido = true).
-- ---------------------------------------------------------------------------
create or replace function public.crear_pedido_pendiente(
  p_clave_idempotencia      uuid,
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
  v_correo        text;
  v_wa_tel        text;
  v_token         text;
  v_repetido      boolean := false;
  v_pedido        public.pedidos;
  v_restriccion   text;
  r               record;
begin
  if p_clave_idempotencia is null then
    raise exception 'datos_invalidos' using errcode = 'PT422', detail = '{"campo":"clave_idempotencia"}';
  end if;

  -- 0. Idempotencia (doble clic o reintento) -----------------------------------
  perform pg_advisory_xact_lock(hashtextextended('pedido:' || p_clave_idempotencia::text, 0));
  select * into v_pedido from public.pedidos where clave_idempotencia = p_clave_idempotencia for update;
  if found then
    v_repetido := true;
    if v_pedido.estado <> 'pendiente_pago' then
      raise exception 'pedido_no_pendiente'
        using errcode = 'PT409', detail = jsonb_build_object('estado', v_pedido.estado)::text;
    end if;
    -- Si aún no tiene checkout, la primera llamada falló antes de crearlo: se
    -- rota el token para que la Edge Function pueda construir la success_url.
    if v_pedido.pasarela_checkout_id is null then
      v_token := privado.nuevo_token();
      update public.pedidos
      set token_consulta_hash = privado.hash_token(v_token)
      where id = v_pedido.id;
    end if;
  else
    -- 1. Forma de p_lineas ---------------------------------------------------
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

    -- 2. Tope global de pendientes (S-62) --------------------------------------
    if (select count(*) from public.pedidos
        where estado = 'pendiente_pago' and creado_en > now() - interval '1 hour') >= 200 then
      raise exception 'demasiados_pendientes' using errcode = 'PT503';
    end if;

    -- 3. Precios y existencias desde la base (cantidades sumadas por variante)
    for r in
      with pedidas as (
        select (value ->> 'variante_id')::uuid as variante_id,
               sum((value ->> 'cantidad')::int)  as cantidad,
               min(ordinality)                   as posicion
        from jsonb_array_elements(p_lineas) with ordinality
        group by 1
      )
      select pe.variante_id, pe.cantidad, pe.posicion,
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
        v_problemas := v_problemas || jsonb_build_object('variante_id', r.variante_id, 'motivo', 'no_disponible');
      elsif r.cantidad > 10 then
        v_problemas := v_problemas || jsonb_build_object('variante_id', r.variante_id, 'motivo', 'maximo_10_unidades');
      elsif r.existencias < r.cantidad then
        v_problemas := v_problemas || jsonb_build_object('variante_id', r.variante_id,
                         'motivo', 'existencias_insuficientes', 'disponibles', r.existencias);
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
      raise exception 'variantes_no_disponibles' using errcode = 'PT409', detail = v_problemas::text;
    end if;

    -- 4. Entrega y envío (la tarifa sale de zonas_envio, nunca del cliente) ----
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
      raise exception 'datos_invalidos' using errcode = 'PT422', detail = '{"campo":"metodo_entrega"}';
    end if;

    -- 5. Normalización ---------------------------------------------------------
    v_nit := upper(regexp_replace(coalesce(p_nit, ''), '[\s-]', '', 'g'));
    if v_nit = '' then v_nit := 'CF'; end if;
    v_tel    := privado.normalizar_telefono(p_telefono);
    v_correo := lower(btrim(p_correo));
    if coalesce(p_consentimiento_whatsapp, false) then
      v_wa_tel := coalesce(privado.normalizar_telefono(p_whatsapp_telefono), v_tel);
      if nullif(btrim(p_consentimiento_texto), '') is null
         or nullif(btrim(p_consentimiento_version), '') is null then
        raise exception 'datos_invalidos'
          using errcode = 'PT422', detail = '{"campo":"consentimiento_whatsapp","motivo":"falta texto o versión"}';
      end if;
    end if;

    -- 6. Como máximo 3 pendientes por teléfono o correo (S-62): se cancelan
    --    los más antiguos (motivo «reemplazado»; un pago tardío se sigue aceptando).
    perform set_config('stidegym.contexto', 'sistema', true);
    with sobrantes as (
      select id from public.pedidos
      where estado = 'pendiente_pago' and (telefono = v_tel or correo = v_correo)
      order by creado_en desc
      offset 2
    )
    update public.pedidos p
    set estado = 'cancelado', motivo_cancelacion = 'reemplazado'
    from sobrantes s
    where p.id = s.id;
    perform set_config('stidegym.contexto', '', true);

    -- 7. Inserción (las restricciones de la tabla validan el resto) ------------
    v_token := privado.nuevo_token();
    begin
      insert into public.pedidos (
        clave_idempotencia, token_consulta_hash, token_consulta_vence_en,
        nombre, correo, telefono,
        metodo_entrega, zona_envio_id, departamento, municipio, zona, direccion, referencias,
        nit, nombre_factura, notas,
        terminos_aceptados_en, terminos_version,
        consentimiento_whatsapp, whatsapp_telefono, consentimiento_whatsapp_en,
        consentimiento_whatsapp_texto, consentimiento_whatsapp_version, consentimiento_whatsapp_canal,
        lineas, subtotal_centavos, envio_centavos, total_centavos
      ) values (
        p_clave_idempotencia, privado.hash_token(v_token), now() + interval '30 days',
        btrim(p_nombre), v_correo, v_tel,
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
      when check_violation or not_null_violation or string_data_right_truncation
           or invalid_text_representation then
        get stacked diagnostics v_restriccion = constraint_name;
        raise exception 'datos_invalidos'
          using errcode = 'PT422',
                detail = jsonb_build_object('restriccion', coalesce(nullif(v_restriccion, ''), 'formato')) ::text;
    end;

    insert into public.eventos (tipo, origen, pedido_id, resultado, detalle)
    values ('pedido_creado', 'sistema', v_pedido.id, 'pendiente_pago',
            jsonb_build_object('total_centavos', v_pedido.total_centavos,
                               'lineas', jsonb_array_length(v_pedido.lineas)));
  end if;

  return jsonb_build_object(
    'pedido_id',          v_pedido.id,
    'numero',             v_pedido.numero,
    'repetido',           v_repetido,
    'token_consulta',     v_token,          -- null si se repite y ya tiene checkout
    'pasarela_checkout_id', v_pedido.pasarela_checkout_id,
    'lineas',             v_pedido.lineas,
    'subtotal_centavos',  v_pedido.subtotal_centavos,
    'envio_centavos',     v_pedido.envio_centavos,
    'total_centavos',     v_pedido.total_centavos,
    'moneda',             v_pedido.moneda,
    'expira_en',          v_pedido.expira_en);
end;
$$;

-- ---------------------------------------------------------------------------
-- registrar_checkout_pedido: guarda el id del checkout creado en Recurrente.
-- Idempotente con el mismo id; un pedido tiene un solo checkout.
-- ---------------------------------------------------------------------------
create or replace function public.registrar_checkout_pedido(p_pedido_id uuid, p_checkout_id text)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_pedido public.pedidos;
begin
  if nullif(btrim(p_checkout_id), '') is null or char_length(p_checkout_id) > 200 then
    raise exception 'datos_invalidos' using errcode = 'PT422', detail = '{"campo":"checkout_id"}';
  end if;
  select * into v_pedido from public.pedidos where id = p_pedido_id for update;
  if not found then
    raise exception 'pedido_no_encontrado' using errcode = 'PT404';
  end if;
  if v_pedido.pasarela_checkout_id = p_checkout_id then
    return jsonb_build_object('pedido_id', v_pedido.id, 'resultado', 'ya_registrado');
  end if;
  if v_pedido.pasarela_checkout_id is not null or v_pedido.estado <> 'pendiente_pago' then
    raise exception 'checkout_no_asignable'
      using errcode = 'PT409',
            detail = jsonb_build_object('estado', v_pedido.estado,
                                        'tiene_checkout', v_pedido.pasarela_checkout_id is not null)::text;
  end if;

  update public.pedidos set pasarela_checkout_id = p_checkout_id where id = p_pedido_id;

  insert into public.eventos (tipo, origen, pedido_id, resultado, detalle)
  values ('checkout_creado', 'sistema', p_pedido_id, 'ok', jsonb_build_object('checkout_id', p_checkout_id));

  return jsonb_build_object('pedido_id', v_pedido.id, 'resultado', 'registrado');
end;
$$;

-- ---------------------------------------------------------------------------
-- marcar_pedido_pagado (S-03, S-04, S-05, S-06): ÚNICO camino a «pagado».
-- La llaman webhook-pago (tras verificar la firma) y conciliar-pagos (tras
-- consultar la API de Recurrente), en una sola transacción.
--
--   p_evento_id   id del evento (svix-id) o, en conciliación, 'conciliacion:<pago_id>'
--   p_via         'webhook' | 'conciliacion'
--   p_pedido_id   el pedido que dice el evento (metadata); si es null se busca por checkout
--   p_checkout_id, p_pago_id, p_monto_centavos, p_moneda: los del evento
--
-- Idempotencia: (origen, id_externo) único + advisory lock por id de evento, y
-- la fila del pedido bloqueada FOR UPDATE.
--
-- resultado:
--   pagado                   pasó a pagado; existencias descontadas (o sin_existencias = true)
--   revision                 checkout, monto o moneda no coinciden → estado «revision», sin
--                            descontar existencias ni WhatsApp; la Edge Function alerta al gimnasio
--   duplicado                ese id de evento ya se procesó (trae resultado_original)
--   ya_pagado                el pedido ya estaba pagado con ese mismo pago
--   pago_adicional_revisar   pedido ya pagado (o en revisión) y llega otro pago: alertar
--   pedido_no_encontrado     ningún pedido coincide
-- Un pago verificado para un pedido cancelado por expiración o reemplazo se
-- acepta (H5): pasa a pagado con las existencias revalidadas. Si lo canceló un
-- administrador, pasa a «revision».
-- ---------------------------------------------------------------------------
create or replace function public.marcar_pedido_pagado(
  p_evento_id       text,
  p_via             text,
  p_pedido_id       uuid,
  p_checkout_id     text,
  p_pago_id         text,
  p_monto_centavos  bigint,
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
  v_motivo     text;
  v_faltantes  jsonb := '[]'::jsonb;
  v_linea      record;
  v_n          integer;
  v_disp       integer;
begin
  if nullif(btrim(p_evento_id), '') is null or char_length(p_evento_id) > 200
     or p_via not in ('webhook', 'conciliacion')
     or nullif(btrim(p_checkout_id), '') is null
     or nullif(btrim(p_pago_id), '') is null or char_length(p_pago_id) > 200
     or p_monto_centavos is null or p_moneda is null then
    raise exception 'datos_invalidos' using errcode = 'PT422';
  end if;
  if privado.contiene_datos_personales(p_detalle) then
    raise exception 'detalle_con_datos_personales' using errcode = 'PT422';
  end if;

  perform pg_advisory_xact_lock(hashtextextended('pasarela:' || p_evento_id, 0));

  select * into v_previo from public.eventos where origen = 'pasarela' and id_externo = p_evento_id;
  if found then
    return jsonb_build_object('resultado', 'duplicado', 'resultado_original', v_previo.resultado,
                              'pedido_id', v_previo.pedido_id);
  end if;

  if p_pedido_id is not null then
    select * into v_pedido from public.pedidos where id = p_pedido_id for update;
  else
    select * into v_pedido from public.pedidos where pasarela_checkout_id = p_checkout_id for update;
  end if;

  if v_pedido.id is null then
    v_resultado := 'pedido_no_encontrado';
  elsif v_pedido.estado in ('pagado', 'en_preparacion', 'enviado', 'entregado', 'reembolsado') then
    v_resultado := case when v_pedido.pasarela_pago_id = p_pago_id then 'ya_pagado'
                        else 'pago_adicional_revisar' end;
  elsif v_pedido.estado = 'revision' then
    v_resultado := 'pago_adicional_revisar';
  else
    -- pendiente_pago o cancelado: comprobaciones de S-03.
    if v_pedido.pasarela_checkout_id is distinct from p_checkout_id then
      v_motivo := 'checkout_no_coincide';
    elsif p_monto_centavos <> v_pedido.total_centavos then
      v_motivo := 'monto_no_coincide';
    elsif upper(btrim(p_moneda)) <> v_pedido.moneda then
      v_motivo := 'moneda_no_coincide';
    elsif v_pedido.estado = 'cancelado' and v_pedido.motivo_cancelacion = 'administrador' then
      v_motivo := 'pago_tras_cancelacion_manual';
    end if;

    perform set_config('stidegym.contexto', 'pago', true);

    if v_motivo is not null then
      update public.pedidos
      set estado = 'revision', revision_motivo = v_motivo,
          pasarela_pago_id = coalesce(pasarela_pago_id, p_pago_id)
      where id = v_pedido.id;
      v_resultado := 'revision';
    else
      -- Descuento atómico por línea (S-05), en orden de id para evitar interbloqueos.
      for v_linea in
        select (l ->> 'variante_id')::uuid as variante_id, sum((l ->> 'cantidad')::int) as cantidad
        from jsonb_array_elements(v_pedido.lineas) as l
        group by 1 order by 1
      loop
        update public.variantes
        set existencias = existencias - v_linea.cantidad
        where id = v_linea.variante_id and existencias >= v_linea.cantidad;
        get diagnostics v_n = row_count;
        if v_n = 0 then
          select existencias into v_disp from public.variantes where id = v_linea.variante_id;
          v_faltantes := v_faltantes || jsonb_build_object(
            'variante_id', v_linea.variante_id, 'pedidas', v_linea.cantidad,
            'disponibles', coalesce(v_disp, 0));
        end if;
      end loop;

      update public.pedidos
      set estado                  = 'pagado',
          pagado_en               = now(),
          pasarela_pago_id        = p_pago_id,
          sin_existencias         = jsonb_array_length(v_faltantes) > 0,
          token_consulta_vence_en = now() + interval '30 days'
      where id = v_pedido.id;
      v_resultado := 'pagado';
    end if;

    perform set_config('stidegym.contexto', '', true);
  end if;

  -- Constancia del evento (reserva el id: idempotencia).
  insert into public.eventos (tipo, origen, id_externo, pedido_id, resultado, detalle)
  values ('webhook_pago', 'pasarela', p_evento_id, v_pedido.id, v_resultado,
          jsonb_build_object(
            'via',            p_via,
            'checkout_id',    p_checkout_id,
            'pago_id',        p_pago_id,
            'monto_centavos', p_monto_centavos,
            'moneda',         p_moneda,
            'total_pedido',   v_pedido.total_centavos,
            'estado_previo',  v_pedido.estado,
            'motivo',         v_motivo,
            'pasarela',       coalesce(p_detalle, '{}'::jsonb)));

  if v_resultado = 'pagado' then
    insert into public.eventos (tipo, origen, pedido_id, resultado, detalle)
    values ('pago_confirmado', 'sistema', v_pedido.id, 'pagado',
            jsonb_build_object('pago_id', p_pago_id, 'via', p_via,
                               'tras_cancelacion', v_pedido.estado = 'cancelado'));
    if jsonb_array_length(v_faltantes) > 0 then
      insert into public.eventos (tipo, origen, pedido_id, resultado, detalle)
      values ('existencias_insuficientes', 'sistema', v_pedido.id, 'revisar',
              jsonb_build_object('faltantes', v_faltantes));
    end if;
  elsif v_resultado = 'revision' then
    insert into public.eventos (tipo, origen, pedido_id, resultado, detalle)
    values ('pago_en_revision', 'sistema', v_pedido.id, v_motivo,
            jsonb_build_object('monto_centavos', p_monto_centavos, 'total_pedido', v_pedido.total_centavos));
  elsif v_resultado = 'pago_adicional_revisar' then
    insert into public.eventos (tipo, origen, pedido_id, resultado, detalle)
    values ('pago_adicional_revisar', 'sistema', v_pedido.id, 'revisar',
            jsonb_build_object('pago_id', p_pago_id, 'pago_registrado', v_pedido.pasarela_pago_id));
  end if;

  return jsonb_build_object(
    'resultado',        v_resultado,
    'pedido_id',        v_pedido.id,
    'numero',           v_pedido.numero,
    'motivo',           v_motivo,
    'sin_existencias',  jsonb_array_length(v_faltantes) > 0,
    'faltantes',        v_faltantes,
    'tras_cancelacion', coalesce(v_pedido.estado = 'cancelado', false));
end;
$$;

-- ---------------------------------------------------------------------------
-- Expiración con conciliación previa (S-06, H5)
-- conciliar-pagos (pg_cron cada 15 min):
--   1. pedidos_por_conciliar() → pendientes de más de 10 min con checkout.
--   2. Consulta cada checkout en Recurrente. Si está pagado → marcar_pedido_pagado
--      (via 'conciliacion'). Si no hay pago y vencido = true → expirar_pedido().
-- Ningún pedido se cancela por tiempo sin que alguien haya confirmado que no
-- hay pago. Si Recurrente no ofrece API de consulta, la llamada a
-- expirar_pedido la hace el encargado desde el panel tras revisar Recurrente.
-- ---------------------------------------------------------------------------
create or replace function public.pedidos_por_conciliar(p_minutos integer default 10, p_limite integer default 100)
returns table (pedido_id uuid, numero text, pasarela_checkout_id text, total_centavos integer,
               creado_en timestamptz, expira_en timestamptz, vencido boolean)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, p.numero, p.pasarela_checkout_id, p.total_centavos, p.creado_en, p.expira_en,
         p.expira_en < now()
  from public.pedidos p
  where p.estado = 'pendiente_pago'
    and p.creado_en < now() - make_interval(mins => greatest(p_minutos, 0))
  order by p.creado_en
  limit least(greatest(p_limite, 1), 500);
$$;

create or replace function public.expirar_pedido(p_pedido_id uuid)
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
  if v_pedido.estado <> 'pendiente_pago' or v_pedido.expira_en >= now() then
    return jsonb_build_object('pedido_id', p_pedido_id, 'resultado', 'no_aplica', 'estado', v_pedido.estado);
  end if;

  perform set_config('stidegym.contexto', 'sistema', true);
  update public.pedidos set estado = 'cancelado', motivo_cancelacion = 'expirado' where id = p_pedido_id;
  perform set_config('stidegym.contexto', '', true);

  insert into public.eventos (tipo, origen, pedido_id, resultado)
  values ('pedido_expirado', 'sistema', p_pedido_id, 'cancelado');

  return jsonb_build_object('pedido_id', p_pedido_id, 'resultado', 'expirado');
end;
$$;

-- ---------------------------------------------------------------------------
-- consultar_pedido (S-07, H1, H9): para la Edge Function estado-pedido.
-- Recibe el token en claro, compara su hash y devuelve solo datos no sensibles.
-- Token inventado, vencido o número de pedido → null (la función responde 404
-- sin distinguir). Nunca devuelve teléfono, dirección ni NIT.
-- ---------------------------------------------------------------------------
create or replace function public.consultar_pedido(p_token text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
           'numero',            p.numero,
           'estado',            p.estado,
           'metodo_entrega',    p.metodo_entrega,
           'lineas',            (select coalesce(jsonb_agg(jsonb_build_object(
                                    'producto', l ->> 'producto', 'marca', l ->> 'marca',
                                    'sabor', l ->> 'sabor', 'tamano', l ->> 'tamano',
                                    'cantidad', (l ->> 'cantidad')::int,
                                    'precio_unitario_centavos', (l ->> 'precio_unitario_centavos')::int,
                                    'subtotal_centavos', (l ->> 'subtotal_centavos')::bigint)), '[]'::jsonb)
                                 from jsonb_array_elements(p.lineas) as l),
           'subtotal_centavos', p.subtotal_centavos,
           'envio_centavos',    p.envio_centavos,
           'total_centavos',    p.total_centavos,
           'moneda',            p.moneda,
           'correo_enmascarado', privado.enmascarar_correo(p.correo),
           'creado_en',         p.creado_en)
  from public.pedidos p
  where p_token ~ '^[0-9a-f]{64}$'
    and p.token_consulta_hash = privado.hash_token(p_token)
    and p.token_consulta_vence_en > now()
    and p.anonimizado_en is null;
$$;

-- ---------------------------------------------------------------------------
-- registrar_evento: para las Edge Functions (WhatsApp enviado/fallido/estado,
-- webhooks no de pago, firmas inválidas, límites, errores). Idempotente por
-- (origen, id_externo): registrado = false si ya existía. El detalle no puede
-- llevar datos personales (S-51).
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
  if p_tipo in ('pedido_creado', 'pedido_reemplazado', 'checkout_creado', 'webhook_pago',
                'pago_confirmado', 'pago_en_revision', 'pago_adicional_revisar',
                'existencias_insuficientes', 'estado_cambiado', 'pedido_expirado',
                'whatsapp_baja', 'purga', 'pedido_anonimizado') or p_origen = 'admin' then
    raise exception 'tipo_reservado' using errcode = 'PT422';
  end if;

  begin
    insert into public.eventos (tipo, origen, id_externo, pedido_id, resultado, detalle)
    values (p_tipo, p_origen, nullif(btrim(p_id_externo), ''), p_pedido_id, p_resultado,
            coalesce(p_detalle, '{}'::jsonb))
    on conflict (origen, id_externo) do nothing
    returning id into v_id;
  exception
    when check_violation or not_null_violation or foreign_key_violation or string_data_right_truncation then
      raise exception 'datos_invalidos' using errcode = 'PT422';
  end;

  return jsonb_build_object('registrado', v_id is not null, 'evento_id', v_id);
end;
$$;

-- ---------------------------------------------------------------------------
-- WhatsApp (S-21, S-22, S-23)
-- ---------------------------------------------------------------------------

-- El cliente respondió «BAJA» (o la pidió por otro canal). Idempotente por
-- id de mensaje. Devuelve confirmar = true solo la primera vez, para que
-- whatsapp-webhook mande UNA confirmación.
create or replace function public.registrar_baja_whatsapp(
  p_telefono    text,
  p_origen      text default 'respuesta_whatsapp',
  p_id_externo  text default null
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_tel      text := privado.normalizar_telefono(p_telefono);
  v_evento   bigint;
begin
  if v_tel is null or v_tel !~ '^\+502[2-7][0-9]{7}$' then
    raise exception 'datos_invalidos' using errcode = 'PT422', detail = '{"campo":"telefono"}';
  end if;

  insert into public.eventos (tipo, origen, id_externo, resultado)
  values ('whatsapp_baja', 'whatsapp', nullif(btrim(p_id_externo), ''), p_origen)
  on conflict (origen, id_externo) do nothing
  returning id into v_evento;

  if v_evento is null then
    return jsonb_build_object('registrada', true, 'confirmar', false);   -- mensaje repetido
  end if;

  insert into public.whatsapp_bajas (telefono_e164, fecha, origen)
  values (v_tel, now(), p_origen)
  on conflict (telefono_e164) do update set fecha = excluded.fecha, origen = excluded.origen;

  return jsonb_build_object('registrada', true, 'confirmar', true);
end;
$$;

-- ¿Se puede enviar la plantilla p_plantilla de este pedido al cliente?
-- Solo recibe pedido_id: el número sale de la base (S-21). Devuelve el número
-- únicamente cuando la respuesta es sí. Se llama justo antes de cada envío.
create or replace function public.whatsapp_destino_cliente(p_pedido_id uuid, p_plantilla text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_pedido public.pedidos;
  v_baja   timestamptz;
  v_estados text[];
begin
  v_estados := case p_plantilla
    when 'pedido_confirmado'   then array['pagado', 'en_preparacion']
    when 'pedido_listo_retiro' then array['en_preparacion']
    when 'pedido_enviado'      then array['enviado']
    else null end;
  if v_estados is null then
    return jsonb_build_object('enviar', false, 'motivo', 'plantilla_desconocida');
  end if;

  select * into v_pedido from public.pedidos where id = p_pedido_id;
  if not found then
    return jsonb_build_object('enviar', false, 'motivo', 'pedido_no_encontrado');
  end if;
  if not v_pedido.consentimiento_whatsapp or v_pedido.whatsapp_telefono is null then
    return jsonb_build_object('enviar', false, 'motivo', 'sin_consentimiento');
  end if;
  if not (v_pedido.estado = any (v_estados)) then
    return jsonb_build_object('enviar', false, 'motivo', 'estado_no_corresponde');
  end if;

  select fecha into v_baja from public.whatsapp_bajas where telefono_e164 = v_pedido.whatsapp_telefono;
  if v_baja is not null and v_baja >= v_pedido.consentimiento_whatsapp_en then
    return jsonb_build_object('enviar', false, 'motivo', 'baja');
  end if;

  if exists (select 1 from public.eventos e
             where e.pedido_id = p_pedido_id and e.tipo = 'whatsapp_enviado'
               and e.detalle ->> 'plantilla' = p_plantilla) then
    return jsonb_build_object('enviar', false, 'motivo', 'ya_enviada');
  end if;

  return jsonb_build_object('enviar', true, 'telefono', v_pedido.whatsapp_telefono,
                            'numero', v_pedido.numero, 'total_centavos', v_pedido.total_centavos,
                            'metodo_entrega', v_pedido.metodo_entrega, 'guia', v_pedido.guia,
                            'nombre', split_part(v_pedido.nombre, ' ', 1));
end;
$$;

-- ---------------------------------------------------------------------------
-- consumir_limite (S-60): true si la petición entra en el límite y la anota.
-- p_clave_hash = HMAC-SHA256(ip, LIMITE_SAL) en hex (lo calcula la Edge Function).
-- ---------------------------------------------------------------------------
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
  if p_maximo < 1 or p_ventana_seg not between 1 and 86400 then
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

-- ---------------------------------------------------------------------------
-- Datos personales (S-52, H7)
-- ---------------------------------------------------------------------------

-- Borra los datos personales de un pedido y conserva importes, líneas,
-- estado y la constancia de que hubo consentimiento (sin el número).
create or replace function public.anonimizar_pedido(p_pedido_id uuid, p_motivo text)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_n integer;
begin
  if p_motivo not in ('solicitud_titular', 'plazo_vencido') then
    raise exception 'datos_invalidos' using errcode = 'PT422', detail = '{"campo":"motivo"}';
  end if;
  perform set_config('stidegym.contexto', 'anonimizar', true);
  update public.pedidos
  set nombre = null, correo = null, telefono = null, whatsapp_telefono = null,
      direccion = null, referencias = null, zona = null,
      nit = 'CF', nombre_factura = null, notas = null, notas_internas = null,
      token_consulta_hash = null, token_consulta_vence_en = null,
      anonimizado_en = now()
  where id = p_pedido_id and anonimizado_en is null;
  get diagnostics v_n = row_count;
  perform set_config('stidegym.contexto', '', true);

  if v_n > 0 then
    insert into public.eventos (tipo, origen, pedido_id, resultado)
    values ('pedido_anonimizado', 'sistema', p_pedido_id, p_motivo);
  end if;
  return jsonb_build_object('pedido_id', p_pedido_id, 'anonimizado', v_n > 0);
end;
$$;

-- Tarea diaria (pg_cron). Registra solo conteos.
--   * pedidos pendientes/cancelados sin pago de más de 30 días → anonimizar
--   * pedidos pagados → anonimizar tras p_meses_fiscales (null = no se toca
--     hasta que el contador fije el plazo) [VERIFICAR con el contador / Legal]
--   * tokens de consulta vencidos → se borra el hash
--   * limites_peticiones de más de 48 h → borrar
--   * eventos de más de p_meses_eventos (null = no se purgan) → borrar
create or replace function public.purgar_datos_vencidos(
  p_meses_fiscales integer default null,
  p_meses_eventos  integer default null
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_sin_pago  integer := 0;
  v_fiscales  integer := 0;
  v_tokens    integer := 0;
  v_limites   integer := 0;
  v_eventos   integer := 0;
  r           record;
begin
  for r in
    select id from public.pedidos
    where anonimizado_en is null and pagado_en is null
      and estado in ('pendiente_pago', 'cancelado')
      and creado_en < now() - interval '30 days'
  loop
    perform public.anonimizar_pedido(r.id, 'plazo_vencido');
    v_sin_pago := v_sin_pago + 1;
  end loop;

  if p_meses_fiscales is not null then
    for r in
      select id from public.pedidos
      where anonimizado_en is null and pagado_en is not null
        and pagado_en < now() - make_interval(months => p_meses_fiscales)
    loop
      perform public.anonimizar_pedido(r.id, 'plazo_vencido');
      v_fiscales := v_fiscales + 1;
    end loop;
  end if;

  update public.pedidos
  set token_consulta_hash = null, token_consulta_vence_en = null
  where token_consulta_hash is not null and token_consulta_vence_en < now();
  get diagnostics v_tokens = row_count;

  delete from public.limites_peticiones where creado_en < now() - interval '48 hours';
  get diagnostics v_limites = row_count;

  if p_meses_eventos is not null then
    perform set_config('stidegym.contexto', 'purga', true);
    delete from public.eventos where creado_en < now() - make_interval(months => p_meses_eventos);
    get diagnostics v_eventos = row_count;
    perform set_config('stidegym.contexto', '', true);
  end if;

  insert into public.eventos (tipo, origen, resultado, detalle)
  values ('purga', 'sistema', 'ok', jsonb_build_object(
    'pedidos_sin_pago', v_sin_pago, 'pedidos_fiscales', v_fiscales,
    'tokens', v_tokens, 'limites', v_limites, 'eventos', v_eventos));

  return jsonb_build_object('pedidos_sin_pago', v_sin_pago, 'pedidos_fiscales', v_fiscales,
                            'tokens', v_tokens, 'limites', v_limites, 'eventos', v_eventos);
end;
$$;

-- ---------------------------------------------------------------------------
-- Permisos: solo service_role ejecuta estas funciones.
-- ---------------------------------------------------------------------------
revoke all on function privado.normalizar_telefono(text) from public, anon, authenticated;
revoke all on function privado.hash_token(text)          from public, anon, authenticated;
revoke all on function privado.nuevo_token()             from public, anon, authenticated;
revoke all on function privado.enmascarar_correo(text)   from public, anon, authenticated;

revoke all on function public.crear_pedido_pendiente(uuid, jsonb, text, text, text, text, text, text, text, smallint, text, text, text, text, text, boolean, text, text, text) from public, anon, authenticated;
revoke all on function public.registrar_checkout_pedido(uuid, text)                                 from public, anon, authenticated;
revoke all on function public.marcar_pedido_pagado(text, text, uuid, text, text, bigint, text, jsonb) from public, anon, authenticated;
revoke all on function public.pedidos_por_conciliar(integer, integer)                               from public, anon, authenticated;
revoke all on function public.expirar_pedido(uuid)                                                  from public, anon, authenticated;
revoke all on function public.consultar_pedido(text)                                                from public, anon, authenticated;
revoke all on function public.registrar_evento(text, text, text, uuid, text, jsonb)                 from public, anon, authenticated;
revoke all on function public.registrar_baja_whatsapp(text, text, text)                             from public, anon, authenticated;
revoke all on function public.whatsapp_destino_cliente(uuid, text)                                  from public, anon, authenticated;
revoke all on function public.consumir_limite(text, text, integer, integer)                         from public, anon, authenticated;
revoke all on function public.anonimizar_pedido(uuid, text)                                         from public, anon, authenticated;
revoke all on function public.purgar_datos_vencidos(integer, integer)                               from public, anon, authenticated;

grant execute on function privado.normalizar_telefono(text) to service_role;
grant execute on function public.crear_pedido_pendiente(uuid, jsonb, text, text, text, text, text, text, text, smallint, text, text, text, text, text, boolean, text, text, text) to service_role;
grant execute on function public.registrar_checkout_pedido(uuid, text)                                 to service_role;
grant execute on function public.marcar_pedido_pagado(text, text, uuid, text, text, bigint, text, jsonb) to service_role;
grant execute on function public.pedidos_por_conciliar(integer, integer)                               to service_role;
grant execute on function public.expirar_pedido(uuid)                                                  to service_role;
grant execute on function public.consultar_pedido(text)                                                to service_role;
grant execute on function public.registrar_evento(text, text, text, uuid, text, jsonb)                 to service_role;
grant execute on function public.registrar_baja_whatsapp(text, text, text)                             to service_role;
grant execute on function public.whatsapp_destino_cliente(uuid, text)                                  to service_role;
grant execute on function public.consumir_limite(text, text, integer, integer)                         to service_role;
grant execute on function public.anonimizar_pedido(uuid, text)                                         to service_role;
grant execute on function public.purgar_datos_vencidos(integer, integer)                               to service_role;
