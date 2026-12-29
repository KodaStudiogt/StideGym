\set ON_ERROR_STOP 1
create schema pruebas;
grant usage on schema pruebas to anon, authenticated, service_role;
create function pruebas.falla(p_sql text, p_patron text default null) returns text language plpgsql as $$
declare m text; c text;
begin
  begin execute p_sql;
  exception when others then
    get stacked diagnostics m = message_text, c = returned_sqlstate;
    if p_patron is not null and (m || ' ' || c) !~* p_patron then
      raise exception 'falló con otro error: % (%) para %', m, c, p_sql; end if;
    return c || ' ' || m;
  end;
  raise exception 'DEBÍA FALLAR: %', p_sql;
end $$;
grant execute on function pruebas.falla(text, text) to anon, authenticated, service_role;
create table pruebas.res (k text primary key, v jsonb);
grant all on pruebas.res to anon, authenticated, service_role;

-- 1. Semilla
do $$ begin
  assert (select count(*) from public.productos) = 8, 'productos semilla';
  assert (select count(*) from public.variantes) = 8, 'variantes semilla';
  assert not exists (select 1 from public.productos where publicado), 'ninguno publicado';
  assert (select sum(precio_centavos) from public.variantes) = 24000+39000+32000+29000+30000+43000+25000+25000, 'precios';
end $$;
\i supabase/migrations/20261129000600_semilla_catalogo.sql
do $$ begin assert (select count(*) from public.variantes) = 8, 'semilla idempotente'; end $$;

-- 2. Regla de publicación
select pruebas.falla($$update public.productos set publicado = true where slug = 'whey-protein-33-servidas'$$, 'registro sanitario');
select pruebas.falla($$update public.productos set publicado = true, registro_sanitario = 'RS-1', registro_sanitario_vence = current_date - 1, aviso_legal = 'x' where slug = 'whey-protein-33-servidas'$$, 'venció');
select pruebas.falla($$update public.productos set publicado = true, registro_sanitario = 'RS-1', registro_sanitario_vence = current_date + 365 where slug = 'whey-protein-33-servidas'$$, 'aviso legal');
select pruebas.falla($$update public.productos set registro_sanitario = 'RS-1' where slug = 'whey-protein-33-servidas'$$, 'registro_completo');
update public.productos set publicado = true, registro_sanitario = 'RS-1', registro_sanitario_vence = current_date + 365, aviso_legal = 'Suplemento alimenticio…'
 where slug in ('whey-protein-33-servidas', 'creatine-beyond-160-serv');
update public.variantes set existencias = 5 where sku = 'BEY-WHEY-33';
update public.variantes set existencias = 1 where sku = 'BEY-CREA-160';
select pruebas.falla($$update public.variantes set existencias = -1 where sku = 'BEY-WHEY-33'$$, 'check');
select pruebas.falla($$update public.variantes set precio_centavos = -1 where sku = 'BEY-WHEY-33'$$, 'check');
insert into public.zonas_envio (nombre, departamento, municipio, zona, tarifa_centavos) values
  ('Guatemala zona 10', 'Guatemala', 'Guatemala', 10, 2500),
  ('Guatemala municipio', 'Guatemala', 'Guatemala', null, 3500),
  ('Sacatepéquez', 'Sacatepéquez', null, null, 5000);

-- 3. anon
set role anon;
do $$ begin
  assert (select count(*) from public.productos) = 2, 'anon ve 2 publicados';
  assert (select count(*) from public.variantes) = 2, 'anon ve 2 variantes';
  assert (select count(*) from public.zonas_envio) = 3, 'anon ve zonas';
end $$;
select pruebas.falla($$select * from public.pedidos$$, 'permission denied');
select pruebas.falla($$select * from public.eventos$$, 'permission denied');
select pruebas.falla($$select * from public.whatsapp_bajas$$, 'permission denied');
select pruebas.falla($$select * from public.limites_peticiones$$, 'permission denied');
select pruebas.falla($$select * from privado.administradores$$, 'permission denied');
select pruebas.falla($$insert into public.marcas (slug, nombre) values ('x','x')$$, 'permission denied');
select pruebas.falla($$update public.variantes set precio_centavos = 1$$, 'permission denied');
select pruebas.falla($$select public.crear_pedido_pendiente(gen_random_uuid(), '[]', 'a','b','c','recoger','v1')$$, 'permission denied');
select pruebas.falla($$select public.marcar_pedido_pagado('e','webhook',null,'c','p',1,'GTQ')$$, 'permission denied');
select pruebas.falla($$select public.consultar_pedido('x')$$, 'permission denied');
select pruebas.falla($$select public.soy_admin()$$, 'permission denied');
reset role;

-- 4. Usuarios: uno normal y un administrador
insert into auth.users values ('00000000-0000-0000-0000-00000000000a', 'admin@ejemplo.test'), ('00000000-0000-0000-0000-00000000000b', 'otro@ejemplo.test');
insert into privado.administradores (user_id, correo) values ('00000000-0000-0000-0000-00000000000a', 'admin@ejemplo.test');

set role authenticated;
set request.jwt.claims = '{"sub":"00000000-0000-0000-0000-00000000000b","role":"authenticated","user_metadata":{"role":"admin"}}';
do $$ begin
  assert not public.soy_admin(), 'no admin';
  assert (select count(*) from public.productos) = 2, 'no admin ve solo publicados';
end $$;
select pruebas.falla($$insert into public.marcas (slug, nombre) values ('x','x')$$, 'row-level security');
do $$ declare n int; begin
  update public.variantes set precio_centavos = 1; get diagnostics n = row_count; assert n = 0, 'no admin no actualiza';
  assert (select count(*) from public.pedidos) = 0, 'no admin no lee pedidos';
end $$;
reset role; reset request.jwt.claims;

-- 5. service_role: crear pedido (precio alterado ignorado, cantidades sumadas)
set role service_role;
do $$
declare r jsonb; v uuid := (select id from public.variantes where sku = 'BEY-WHEY-33');
begin
  r := public.crear_pedido_pendiente('11111111-1111-1111-1111-111111111111',
        jsonb_build_array(jsonb_build_object('variante_id', v, 'cantidad', 1, 'precio_centavos', 1),
                          jsonb_build_object('variante_id', v, 'cantidad', 1, 'total', 1)),
        ' Ana López ', 'Ana@Ejemplo.test', '5555-1234', 'domicilio', 'v1',
        'Guatemala', 'guatemala', 10::smallint, '6a avenida 1-23 zona 10', null, '1234567-k', 'Ana López', null,
        true, null, 'Quiero recibir por WhatsApp…', 'wa-v1');
  assert (r ->> 'total_centavos')::int = 48000 + 2500, 'total servidor ' || r;
  assert (r -> 'lineas' -> 0 ->> 'cantidad')::int = 2, 'cantidades sumadas';
  assert length(r ->> 'token_consulta') = 64, 'token 256 bits';
  insert into pruebas.res values ('p1', r);
end $$;
do $$ declare p public.pedidos; begin
  select * into p from public.pedidos where numero = (select v->>'numero' from pruebas.res where k='p1');
  assert p.telefono = '+50255551234' and p.whatsapp_telefono = '+50255551234', 'tel normalizado';
  assert p.nit = '1234567K' and p.correo = 'ana@ejemplo.test', 'nit/correo normalizados';
  assert p.token_consulta_hash = sha256(convert_to((select v->>'token_consulta' from pruebas.res where k='p1'),'UTF8')), 'solo hash';
  assert (select existencias from public.variantes where sku='BEY-WHEY-33') = 5, 'no reserva existencias';
end $$;
-- idempotencia: misma clave → mismo pedido, sin checkout → token rotado
do $$ declare r jsonb; begin
  r := public.crear_pedido_pendiente('11111111-1111-1111-1111-111111111111', '[]', 'x','x@x.x','55551234','recoger','v1');
  assert (r->>'repetido')::boolean and r->>'numero' = (select v->>'numero' from pruebas.res where k='p1'), 'idempotente';
  update pruebas.res set v = jsonb_set(v, '{token_consulta}', r->'token_consulta') where k='p1';
end $$;
-- validaciones
select pruebas.falla($$select public.crear_pedido_pendiente(gen_random_uuid(), jsonb_build_array(jsonb_build_object('variante_id', (select id from public.variantes where sku='BEY-WHEY-33'), 'cantidad', 1.5)), 'Ana','a@b.co','55551234','recoger','v1')$$, 'PT422');
select pruebas.falla($$select public.crear_pedido_pendiente(gen_random_uuid(), jsonb_build_array(jsonb_build_object('variante_id', (select id from public.variantes where sku='BEY-WHEY-33'), 'cantidad', '3')), 'Ana','a@b.co','55551234','recoger','v1')$$, 'PT422');
select pruebas.falla($$select public.crear_pedido_pendiente(gen_random_uuid(), jsonb_build_array(jsonb_build_object('variante_id', (select id from public.variantes where sku='BEY-WHEY-33'), 'cantidad', 1e9)), 'Ana','a@b.co','55551234','recoger','v1')$$, 'PT422');
select pruebas.falla($$select public.crear_pedido_pendiente(gen_random_uuid(), jsonb_build_array(jsonb_build_object('variante_id', (select id from public.variantes where sku='BEY-WHEY-33'), 'cantidad', 6)), 'Ana','a@b.co','55551234','recoger','v1')$$, 'PT409');
select pruebas.falla($$select public.crear_pedido_pendiente(gen_random_uuid(), jsonb_build_array(jsonb_build_object('variante_id', (select id from public.variantes where sku='BEY-ABS-65'), 'cantidad', 1)), 'Ana','a@b.co','55551234','recoger','v1')$$, 'PT409');
select pruebas.falla($$select public.crear_pedido_pendiente(gen_random_uuid(), jsonb_build_array(jsonb_build_object('variante_id', (select id from public.variantes where sku='BEY-WHEY-33'), 'cantidad', 1)), 'Ana','a@b.co','+1 555 123 4567','recoger','v1')$$, 'PT422');
select pruebas.falla($$select public.crear_pedido_pendiente(gen_random_uuid(), jsonb_build_array(jsonb_build_object('variante_id', (select id from public.variantes where sku='BEY-WHEY-33'), 'cantidad', 1)), 'Ana','a@b.co','5555123','recoger','v1')$$, 'PT422');
select pruebas.falla($$select public.crear_pedido_pendiente(gen_random_uuid(), jsonb_build_array(jsonb_build_object('variante_id', (select id from public.variantes where sku='BEY-WHEY-33'), 'cantidad', 1)), 'Ana','a@b.co','55551234','domicilio','v1','Petén','Flores',null,'Calle 1 casa 2')$$, 'sin_cobertura');
select pruebas.falla($$select public.crear_pedido_pendiente(gen_random_uuid(), jsonb_build_array(jsonb_build_object('variante_id', (select id from public.variantes where sku='BEY-WHEY-33'), 'cantidad', 1)), 'Ana','a@b.co','55551234','recoger','v1', p_nit => '12345', p_nombre_factura => null)$$, 'PT422');

-- 6. consulta por token
do $$ declare r jsonb; begin
  r := public.consultar_pedido((select v->>'token_consulta' from pruebas.res where k='p1'));
  assert r->>'correo_enmascarado' = 'a***@ejemplo.test', 'enmascarado ' || r;
  assert r ? 'numero' and not (r ? 'telefono') and not (r ? 'direccion') and not (r ? 'nit'), 'sin datos sensibles';
  assert public.consultar_pedido(repeat('0', 64)) is null, 'token inventado';
  assert public.consultar_pedido((select v->>'numero' from pruebas.res where k='p1')) is null, 'numero no sirve';
end $$;

-- 7. checkout y pago
do $$ declare id uuid := (select (v->>'pedido_id')::uuid from pruebas.res where k='p1'); r jsonb; begin
  perform public.registrar_checkout_pedido(id, 'ch_1');
  assert public.registrar_checkout_pedido(id, 'ch_1')->>'resultado' = 'ya_registrado', 'checkout idempotente';
  -- monto distinto → revision, sin descontar
  r := public.marcar_pedido_pagado('evt_1', 'webhook', id, 'ch_1', 'pay_1', 100, 'GTQ');
  assert r->>'resultado' = 'revision' and r->>'motivo' = 'monto_no_coincide', 'revision ' || r;
  assert (select existencias from public.variantes where sku='BEY-WHEY-33') = 5, 'revision no descuenta';
end $$;
do $$ begin assert (select estado from public.pedidos where numero = (select v->>'numero' from pruebas.res where k='p1')) = 'revision'; end $$;

-- pedido 2: pago correcto, duplicado y otro pago
do $$
declare r jsonb; p jsonb; v uuid := (select id from public.variantes where sku = 'BEY-WHEY-33');
begin
  p := public.crear_pedido_pendiente(gen_random_uuid(), jsonb_build_array(jsonb_build_object('variante_id', v, 'cantidad', 3)),
        'Luis Pérez', 'luis@ejemplo.test', '44441234', 'recoger', 'v1');
  assert (p->>'total_centavos')::int = 72000;
  perform public.registrar_checkout_pedido((p->>'pedido_id')::uuid, 'ch_2');
  perform pruebas.falla($q$select public.marcar_pedido_pagado('evt_x', 'webhook', null, 'ch_2', 'pay_2', 72000, 'GTQ', '{"customer":{"email":"x@y.z"}}')$q$, 'datos_personales');
  r := public.marcar_pedido_pagado('evt_otro_checkout', 'webhook', (p->>'pedido_id')::uuid, 'ch_1', 'pay_x', 72000, 'GTQ');
  assert r->>'resultado' = 'revision' and r->>'motivo' = 'checkout_no_coincide', 'checkout ajeno ' || r;
  insert into pruebas.res values ('p2', p);
end $$;
do $$
declare r jsonb; p jsonb; v uuid := (select id from public.variantes where sku = 'BEY-WHEY-33');
begin
  p := public.crear_pedido_pendiente(gen_random_uuid(), jsonb_build_array(jsonb_build_object('variante_id', v, 'cantidad', 3)),
        'Luis Pérez', 'luis@ejemplo.test', '44441234', 'recoger', 'v1');
  perform public.registrar_checkout_pedido((p->>'pedido_id')::uuid, 'ch_3');
  r := public.marcar_pedido_pagado('evt_3', 'webhook', null, 'ch_3', 'pay_3', 72000, 'gtq', '{"tipo":"payment_intent.succeeded"}');
  assert r->>'resultado' = 'pagado', 'pagado ' || r;
  assert (select existencias from public.variantes where sku='BEY-WHEY-33') = 2, 'descuento 3';
  r := public.marcar_pedido_pagado('evt_3', 'webhook', null, 'ch_3', 'pay_3', 72000, 'GTQ');
  assert r->>'resultado' = 'duplicado' and r->>'resultado_original' = 'pagado', 'duplicado';
  r := public.marcar_pedido_pagado('evt_3b', 'conciliacion', null, 'ch_3', 'pay_3', 72000, 'GTQ');
  assert r->>'resultado' = 'ya_pagado', 'ya pagado';
  r := public.marcar_pedido_pagado('evt_3c', 'webhook', null, 'ch_3', 'pay_otro', 72000, 'GTQ');
  assert r->>'resultado' = 'pago_adicional_revisar', 'adicional';
  assert (select existencias from public.variantes where sku='BEY-WHEY-33') = 2, 'una sola vez';
  insert into pruebas.res values ('p3', p);
end $$;
-- service_role no puede saltarse la función ni tocar importes
select pruebas.falla($$update public.pedidos set estado = 'pagado' where numero = (select v->>'numero' from pruebas.res where k='p2')$$, 'Transición');
select pruebas.falla($$update public.pedidos set total_centavos = 1 where numero = (select v->>'numero' from pruebas.res where k='p3')$$, 'importes');
select pruebas.falla($$delete from public.pedidos$$, 'permission denied');

-- 8. H5: pago tardío tras expiración, existencias revalidadas (última unidad)
do $$
declare r jsonb; p jsonb; v uuid := (select id from public.variantes where sku = 'BEY-CREA-160');
begin
  p := public.crear_pedido_pendiente(gen_random_uuid(), jsonb_build_array(jsonb_build_object('variante_id', v, 'cantidad', 1)),
        'Eva Ruiz', 'eva@ejemplo.test', '33331234', 'recoger', 'v1');
  perform public.registrar_checkout_pedido((p->>'pedido_id')::uuid, 'ch_4');
  assert public.expirar_pedido((p->>'pedido_id')::uuid)->>'resultado' = 'no_aplica', 'no expira antes de tiempo';
  insert into pruebas.res values ('p4', p);
end $$;
reset role;
alter table public.pedidos disable trigger pedidos_controlar_cambios;
update public.pedidos set expira_en = now() - interval '1 minute', creado_en = now() - interval '61 minutes' where pasarela_checkout_id = 'ch_4';
alter table public.pedidos enable trigger pedidos_controlar_cambios;
set role service_role;
do $$ declare r jsonb; id uuid := (select (v->>'pedido_id')::uuid from pruebas.res where k='p4'); begin
  assert exists (select 1 from public.pedidos_por_conciliar() where pedido_id = id and vencido), 'por conciliar';
  assert public.expirar_pedido(id)->>'resultado' = 'expirado';
  r := public.marcar_pedido_pagado('evt_4', 'webhook', null, 'ch_4', 'pay_4', 29000, 'GTQ');
  assert r->>'resultado' = 'pagado' and (r->>'tras_cancelacion')::boolean, 'tardío aceptado ' || r;
  assert (select existencias from public.variantes where sku='BEY-CREA-160') = 0, 'ultima unidad';
end $$;

-- 9. eventos inmutables y sin datos personales
select pruebas.falla($$update public.eventos set resultado = 'x'$$, 'permission denied');
select pruebas.falla($$delete from public.eventos$$, 'permission denied');
select pruebas.falla($$select public.registrar_evento('whatsapp_enviado', 'whatsapp', 'wamid.1', null, 'ok', '{"to":"50255551234"}')$$, 'PT422');
reset role;
select pruebas.falla($$update public.eventos set resultado = 'x'$$, 'inmutable');
select pruebas.falla($$delete from public.eventos$$, 'inmutable');
select pruebas.falla($$truncate public.eventos$$, 'inmutable');
set role service_role;
do $$ begin
  assert (public.registrar_evento('whatsapp_enviado', 'whatsapp', 'wamid.1', (select (v->>'pedido_id')::uuid from pruebas.res where k='p1'), 'ok', '{"plantilla":"pedido_confirmado"}')->>'registrado')::boolean;
  assert not (public.registrar_evento('whatsapp_enviado', 'whatsapp', 'wamid.1', null, 'ok', '{}')->>'registrado')::boolean, 'idempotente';
end $$;
select pruebas.falla($$select public.registrar_evento('pago_confirmado', 'sistema')$$, 'tipo_reservado');

-- 10. WhatsApp: consentimiento, bajas, ya enviada
do $$ declare r jsonb; p3 uuid := (select (v->>'pedido_id')::uuid from pruebas.res where k='p3'); begin
  assert public.whatsapp_destino_cliente(p3, 'pedido_confirmado')->>'motivo' = 'sin_consentimiento', 'sin opt-in';
end $$;
do $$
declare r jsonb; p jsonb; v uuid := (select id from public.variantes where sku = 'BEY-WHEY-33');
begin
  p := public.crear_pedido_pendiente(gen_random_uuid(), jsonb_build_array(jsonb_build_object('variante_id', v, 'cantidad', 1)),
        'Sara Gil', 'sara@ejemplo.test', '22221234', 'recoger', 'v1', p_consentimiento_whatsapp => true,
        p_consentimiento_texto => 'Quiero recibir…', p_consentimiento_version => 'wa-v1');
  perform public.registrar_checkout_pedido((p->>'pedido_id')::uuid, 'ch_5');
  perform public.marcar_pedido_pagado('evt_5', 'webhook', null, 'ch_5', 'pay_5', 24000, 'GTQ');
  r := public.whatsapp_destino_cliente((p->>'pedido_id')::uuid, 'pedido_confirmado');
  assert (r->>'enviar')::boolean and r->>'telefono' = '+50222221234', 'puede enviar ' || r;
  assert (public.registrar_baja_whatsapp('2222 1234', 'respuesta_whatsapp', 'wamid.baja1')->>'confirmar')::boolean, 'baja';
  assert not (public.registrar_baja_whatsapp('22221234', 'respuesta_whatsapp', 'wamid.baja1')->>'confirmar')::boolean, 'baja repetida';
  assert public.whatsapp_destino_cliente((p->>'pedido_id')::uuid, 'pedido_confirmado')->>'motivo' = 'baja', 'respeta baja';
end $$;
select pg_sleep(0.01);
do $$
declare r jsonb; p jsonb; v uuid := (select id from public.variantes where sku = 'BEY-WHEY-33');
begin
  -- opt-in nuevo posterior (otra transacción): el nuevo pedido sí puede
  p := public.crear_pedido_pendiente(gen_random_uuid(), jsonb_build_array(jsonb_build_object('variante_id', v, 'cantidad', 1)),
        'Sara Gil', 'sara@ejemplo.test', '22221234', 'recoger', 'v1', p_consentimiento_whatsapp => true,
        p_consentimiento_texto => 'Quiero recibir…', p_consentimiento_version => 'wa-v1');
  perform public.registrar_checkout_pedido((p->>'pedido_id')::uuid, 'ch_6');
  perform public.marcar_pedido_pagado('evt_6', 'webhook', null, 'ch_6', 'pay_6', 24000, 'GTQ');
  assert (public.whatsapp_destino_cliente((p->>'pedido_id')::uuid, 'pedido_confirmado')->>'enviar')::boolean, 'nuevo opt-in';
  perform public.registrar_evento('whatsapp_enviado', 'whatsapp', 'wamid.6', (p->>'pedido_id')::uuid, 'ok', '{"plantilla":"pedido_confirmado"}');
  assert public.whatsapp_destino_cliente((p->>'pedido_id')::uuid, 'pedido_confirmado')->>'motivo' = 'ya_enviada', 'no repite';
end $$;

reset role; update public.variantes set existencias = 50 where sku = 'BEY-WHEY-33'; set role service_role;
-- 11. S-62: máximo 3 pendientes por teléfono
do $$ declare v uuid := (select id from public.variantes where sku = 'BEY-WHEY-33'); i int; begin
  for i in 1..4 loop
    perform public.crear_pedido_pendiente(gen_random_uuid(), jsonb_build_array(jsonb_build_object('variante_id', v, 'cantidad', 1)),
        'Bot', 'bot' || i || '@ejemplo.test', '66661234', 'recoger', 'v1');
  end loop;
  assert (select count(*) from public.pedidos where telefono = '+50266661234' and estado = 'pendiente_pago') = 3, 'max 3';
  assert (select count(*) from public.pedidos where telefono = '+50266661234' and motivo_cancelacion = 'reemplazado') = 1, 'reemplazado';
end $$;

-- 12. límites de peticiones
do $$ declare h text := repeat('ab', 32); i int; ok boolean; begin
  for i in 1..5 loop assert public.consumir_limite('crear-pago', h, 5, 60); end loop;
  assert not public.consumir_limite('crear-pago', h, 5, 60), 'sexta rechazada';
end $$;
reset role;

-- 13. administrador
set role authenticated;
set request.jwt.claims = '{"sub":"00000000-0000-0000-0000-00000000000a","role":"authenticated"}';
do $$ declare n int; begin
  assert public.soy_admin(), 'admin';
  assert (select count(*) from public.pedidos) >= 5, 'admin lee pedidos';
  assert (select count(*) from public.eventos) > 0, 'admin lee eventos';
  assert (select count(*) from public.productos) = 8, 'admin ve todo el catálogo';
  insert into public.marcas (slug, nombre) values ('optimum-nutrition', 'Optimum Nutrition');
end $$;
select pruebas.falla($$select token_consulta_hash from public.pedidos$$, 'permission denied');
select pruebas.falla($$update public.pedidos set total_centavos = 1$$, 'permission denied');
select pruebas.falla($$update public.pedidos set estado = 'pagado' where numero = (select v->>'numero' from pruebas.res where k='p2')$$, 'Transición');
select pruebas.falla($$update public.pedidos set estado = 'enviado' where numero = (select v->>'numero' from pruebas.res where k='p3')$$, 'Transición');
update public.pedidos set estado = 'en_preparacion', notas_internas = 'listo' where numero = (select v->>'numero' from pruebas.res where k='p3');
update public.pedidos set estado = 'entregado' where numero = (select v->>'numero' from pruebas.res where k='p3');
update public.pedidos set estado = 'cancelado' where numero = (select v->>'numero' from pruebas.res where k='p1');
reset role; reset request.jwt.claims;
do $$ begin
  assert (select count(*) from public.eventos where tipo = 'estado_cambiado' and origen = 'admin' and actor = '00000000-0000-0000-0000-00000000000a') = 3, 'eventos de admin';
  assert (select motivo_cancelacion from public.pedidos where numero = (select v->>'numero' from pruebas.res where k='p1')) = 'administrador';
end $$;
-- MFA exigido: sin aal2 deja de ser admin
update privado.administradores set exige_mfa = true;
set role authenticated;
set request.jwt.claims = '{"sub":"00000000-0000-0000-0000-00000000000a","aal":"aal1"}';
do $$ begin assert not public.soy_admin() and (select count(*) from public.pedidos) = 0, 'aal1 sin acceso'; end $$;
set request.jwt.claims = '{"sub":"00000000-0000-0000-0000-00000000000a","aal":"aal2"}';
do $$ begin assert public.soy_admin(), 'aal2'; end $$;
reset role; reset request.jwt.claims;

-- 14. registro vencido oculta el producto publicado
update public.productos set registro_sanitario_vence = current_date - 1 where slug = 'creatine-beyond-160-serv' and false; -- (el trigger lo impediría con publicado)
alter table public.productos disable trigger productos_validar_publicacion;
update public.productos set registro_sanitario_vence = current_date - 1 where slug = 'creatine-beyond-160-serv';
alter table public.productos enable trigger productos_validar_publicacion;
set role anon;
do $$ begin assert (select count(*) from public.productos) = 1, 'vencido oculto'; end $$;
reset role;

-- 15. anonimización y purga (S-52)
set role service_role;
do $$ declare v_id uuid := (select (v->>'pedido_id')::uuid from pruebas.res where k='p3'); begin
  assert (public.anonimizar_pedido(v_id, 'solicitud_titular')->>'anonimizado')::boolean;
  assert (select nombre is null and telefono is null and total_centavos = 72000 from public.pedidos where pedidos.id = v_id), 'anonimizado';
  perform public.purgar_datos_vencidos();
end $$;
reset role;

-- 16. Auditoría de catálogo del sistema
do $$ begin
  assert not exists (select 1 from pg_class where relkind = 'r' and relnamespace in ('public'::regnamespace, 'privado'::regnamespace) and not (relrowsecurity and relforcerowsecurity)), 'RLS forzada en todo';
  assert not exists (select 1 from pg_proc where prosecdef and pronamespace in ('public'::regnamespace,'privado'::regnamespace)
                     and not coalesce(proconfig::text like '%search_path=%', false)), 'search_path fijo';
  assert not exists (select 1 from pg_proc p where pronamespace = 'public'::regnamespace and p.proname <> 'soy_admin'
                     and (has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('authenticated', p.oid, 'execute'))), 'sin execute para anon/authenticated';
end $$;
-- 17. Endurecimiento (migración 07): límites nulos rechazados y objetos nuevos cerrados
set role service_role;
select pruebas.falla($$select public.consumir_limite('crear-pago', repeat('cd', 32), null, 60)$$, 'PT422');
select pruebas.falla($$select public.consumir_limite('crear-pago', repeat('cd', 32), 5, null)$$, 'PT422');
reset role;
create function public.prueba_futura() returns int language sql security definer set search_path = '' as 'select 1';
create table public.prueba_futura_t (id int);
create sequence public.prueba_futura_s;
do $$ declare r text; begin
  foreach r in array array['anon', 'authenticated'] loop
    assert not has_function_privilege(r, 'public.prueba_futura()', 'execute'), 'función nueva cerrada para ' || r;
    assert not has_table_privilege(r, 'public.prueba_futura_t', 'select, insert, update, delete, truncate'), 'tabla nueva cerrada para ' || r;
    assert not has_sequence_privilege(r, 'public.prueba_futura_s', 'usage, select, update'), 'secuencia nueva cerrada para ' || r;
  end loop;
end $$;
drop function public.prueba_futura(); drop table public.prueba_futura_t; drop sequence public.prueba_futura_s;

select 'TODAS LAS PRUEBAS PASARON' as resultado;
