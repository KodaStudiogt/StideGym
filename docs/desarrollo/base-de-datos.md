# Base de datos (Supabase / Postgres)

Desarrollo backend, Koda Studio · 2026-11-29 · Estado: migraciones iniciales (T09), probadas en un Postgres 16 local de usar y tirar, **todavía no aplicadas en Supabase**.

Migraciones en `supabase/migrations/`:

| Archivo | Contenido |
| --- | --- |
| `20261129000100_catalogo.sql` | Esquema `privado`, dominios (`telefono_gt`, `departamento_gt`, `slug_url`), `categorias`, `marcas`, `productos`, `variantes`, `imagenes`, `zonas_envio` y la regla de publicación |
| `20261129000200_pedidos_eventos.sql` | `pedidos`, `eventos`, `whatsapp_bajas`, `limites_peticiones`, máquina de estados e inmutabilidad |
| `20261129000300_administradores_rls.sql` | `privado.administradores`, `es_admin()`, RLS forzada, políticas y permisos |
| `20261129000400_funciones_pedidos.sql` | Funciones `security definer` que usan las Edge Functions |
| `20261129000500_storage_productos.sql` | Bucket `productos` (fotos) con escritura solo de administradores |
| `20261129000600_semilla_catalogo.sql` | Los 8 productos disponibles, **sin publicar** |

Requisitos de `docs/desarrollo/seguridad.md` que cubren: S-01, S-02, S-03, S-05, S-06 (parte de base de datos), S-07, S-08 (no se guarda la tarjeta), S-21/S-22/S-23 (parte de base de datos), S-40, S-41, S-45, S-46, S-47, S-48, S-51, S-52, S-60 (tabla y función) y S-62.

---

## 1. Diagrama

```
                       ┌──────────────┐        ┌──────────────┐
                       │  categorias  │        │    marcas    │
                       │ slug, nombre │        │ slug, nombre │
                       │ requiere_    │        │ activa       │
                       │ registro_    │        └──────┬───────┘
                       │ sanitario    │               │ 1
                       └──────┬───────┘               │
                              │ 1                     │
                              │        N ┌────────────┴─────────────────────┐
                              └──────────┤            productos             │
                                         │ slug, nombre, descripcion,       │
                                         │ objetivos[], etiquetas[],        │
                                         │ aviso_legal, registro_sanitario, │
                                         │ registro_sanitario_vence,        │
                                         │ publicado                        │
                                         └──────┬──────────────────┬────────┘
                                                │ 1                │ 1
                                              N │                N │
                          ┌─────────────────────┴───┐     ┌────────┴────────┐
                          │        variantes        │ 1 N │     imagenes    │
                          │ sku, sabor, tamano,     ├─────┤ ruta (Storage), │
                          │ porciones,              │     │ alt, orden      │
                          │ precio_centavos,        │     └─────────────────┘
                          │ existencias >= 0, activa│
                          └────────────┬────────────┘
                                       ┆ copiada (precio congelado) en pedidos.lineas (jsonb)
 ┌──────────────┐ 1                  N ┆
 │ zonas_envio  ├──────────┐  ┌────────┴──────────────────────────────────────────┐
 │ departamento,│          └──┤                      pedidos                      │
 │ municipio,   │             │ numero SG-001001, estado, token_consulta_hash,    │
 │ zona,        │             │ contacto, entrega, nit, consentimiento WhatsApp,  │
 │ tarifa       │             │ lineas, subtotal/envio/total (centavos),          │
 └──────────────┘             │ pasarela_checkout_id, pasarela_pago_id            │
                              └────────┬──────────────────────────────────────────┘
                                       │ 1
                                     N │ (pedido_id, opcional)
                              ┌────────┴─────────────────┐    ┌──────────────────┐
                              │         eventos          │    │  whatsapp_bajas  │
                              │ tipo, origen, id_externo │    │ telefono_e164 PK │
                              │ (único por origen),      │    │ fecha, origen    │
                              │ detalle sin datos        │    └──────────────────┘
                              │ personales. Inmutable    │    ┌──────────────────┐
                              └──────────────────────────┘    │limites_peticiones│
                                                              │ ambito,          │
 privado.administradores (user_id → auth.users, exige_mfa)    │ clave_hash (HMAC)│
                                                              └──────────────────┘
```

## 2. Tablas

Todos los importes van en **centavos de quetzal** (`integer`, IVA incluido): Q240.00 = `24000`. Los precios y las tarifas tienen un `check` de no negativos, las existencias `check (existencias >= 0)` y todos los textos tienen longitud máxima.

### Catálogo

- **`categorias`**: `requiere_registro_sanitario` (true para suplementos y false para accesorios).
- **`marcas`**.
- **`productos`**: `slug` único (formato URL), `objetivos` (subconjunto de `ganar-masa`, `definir`, `energia`, `recuperacion`), `etiquetas` (`nuevo`, `mas-vendido`; «Agotado» se deriva de las existencias), `aviso_legal`, `registro_sanitario` y `registro_sanitario_vence` (van juntos), y `publicado`.
  - **Regla de publicación** (trigger `privado.validar_publicacion_producto`): si la categoría exige registro, no se puede publicar sin número de registro, con el vencimiento pasado (fecha de Guatemala) ni sin aviso legal.
  - Si el registro vence **después** de publicar, la RLS deja de mostrarlo al público (`privado.producto_es_publico`) y `crear_pedido_pendiente` lo rechaza, aunque siga marcado como publicado.
- **`variantes`**: `sku` único (`[A-Z0-9-]`), combinación única de `(producto, sabor, tamano)`, `precio_centavos`, `precio_anterior_centavos` (oferta; debe ser mayor que el precio vigente), `existencias` y `activa`.
- **`imagenes`**: `ruta` relativa al bucket `productos`, `alt` obligatorio y `variante_id` opcional. Una FK compuesta garantiza que la variante sea del mismo producto.
- **`zonas_envio`**: tarifa fija por `departamento` (los 22), `municipio` opcional y `zona` opcional (1 a 25). Gana la regla más específica. «Recoger en el gimnasio» no es una zona: es `metodo_entrega = 'recoger'`, gratis.

### Pedidos

- **Número legible** `SG-001001`: es correlativo, **no sirve para consultar** el pedido.
- **`token_consulta_hash`**: SHA-256 de un token de 256 bits (`extensions.gen_random_bytes(32)`). El token en claro solo existe en la respuesta de `crear_pedido_pendiente` y en la `success_url`. Vale 30 días desde la creación y, una vez pagado el pedido, 30 días desde el pago. La purga diaria borra los hashes vencidos (S-07).
- **`clave_idempotencia`** (uuid del front): un doble clic devuelve el mismo pedido (S-62).
- **Contacto**: `nombre` (≤ 100), `correo` (≤ 254) y `telefono` (`+502` seguido de 8 dígitos que empiezan por 2 a 7).
- **Entrega**: `metodo_entrega` (`domicilio` | `recoger`), `zona_envio_id`, `departamento`, `municipio`, `zona`, `direccion` (≤ 200) y `referencias` (≤ 200). Un `check` exige la dirección completa a domicilio y ninguna dirección al recoger.
- **Facturación**: `nit` (`CF` o NIT normalizado, por ejemplo `1234567K`) y `nombre_factura` (obligatorio si el NIT no es CF). `notas` ≤ 300.
- **Términos**: `terminos_aceptados_en` y `terminos_version`.
- **Consentimiento de WhatsApp** (aviso de privacidad §6.4): `consentimiento_whatsapp`, `whatsapp_telefono`, `consentimiento_whatsapp_en` (hora del servidor), `consentimiento_whatsapp_texto` (texto exacto aceptado), `consentimiento_whatsapp_version` y `consentimiento_whatsapp_canal`. Un `check` obliga a que estén todos o ninguno. Para el aviso de privacidad («[CONFIRMAR CON BACKEND]»): estos son los nombres reales de los campos.
- **`lineas`** (jsonb, de 1 a 20): `{variante_id, producto_id, sku, producto, marca, sabor, tamano, precio_unitario_centavos, cantidad (1–10), subtotal_centavos}`. Hay `check` de forma, de `subtotal = Σ líneas` y de `total = subtotal + envío`.
- **Pasarela**: `pasarela_checkout_id` y `pasarela_pago_id` (únicos y asignables una sola vez). No se guarda la marca ni los últimos 4 dígitos de la tarjeta (S-08, H11).
- **Gestión**: `guia`, `notas_internas`, `sin_existencias` (S-05), `revision_motivo` (S-03), `expira_en` (60 min), `pagado_en`, `cancelado_en` y `anonimizado_en`.
- **Sin DELETE**: los pedidos se anonimizan, no se borran (conservación fiscal).

**Estados** (trigger `privado.pedidos_controlar_cambios`; cada cambio deja un evento `estado_cambiado`, con `actor` cuando lo hace un administrador):

```
pendiente_pago ──(marcar_pedido_pagado)──► pagado ──► en_preparacion ──► enviado ──► entregado
      │  │                                   │              │  └──────(recogido)──────►  │
      │  └──(marcar_pedido_pagado: monto,    └──────────────┴────────► reembolsado ◄─────┘
      │      moneda o checkout no coinciden)──► revision ──► cancelado | reembolsado
      └──► cancelado (administrador, expiración tras conciliar o reemplazo)
             └──(pago verificado tardío)──► pagado   (si lo canceló un administrador: revision)
```

- Nadie, ni el administrador ni `service_role` con un UPDATE directo, pasa un pedido a `pagado` o a `revision`. Solo puede hacerlo `marcar_pedido_pagado` (S-03, S-47).
- Las líneas, los importes, la moneda y las constancias (términos, consentimiento, clave de idempotencia) son **inmutables para todos**.
- `cronograma-y-flujo.md` menciona un estado `LISTO_RETIRO`, que no está en la lista acordada. Por ahora, una recogida va `en_preparacion → entregado`. Si se quiere el estado, se añade en una migración (afecta a la plantilla `pedido_listo_retiro`).

### Bitácora y apoyo

- **`eventos`**: `tipo` (lista cerrada), `origen` (`pasarela` | `whatsapp` | `sistema` | `admin`), `id_externo` (id del evento de Recurrente o `wamid` de Meta), `pedido_id`, `actor`, `resultado` y `detalle` (jsonb ≤ 16 KB).
  - `unique (origen, id_externo)` es la idempotencia.
  - Una firma inválida no reserva el id.
  - Sin UPDATE, sin TRUNCATE y sin DELETE (salvo la purga, ver H7).
  - `check (not privado.contiene_datos_personales(detalle))` rechaza, a cualquier profundidad, claves como `telefono`, `phone`, `wa_id`, `from`, `to`, `email`, `correo`, `nombre`, `name`, `direccion`, `address`, `nit`, `token`, `card`, `last4` o `ip` (S-51).
- **`whatsapp_bajas`**: `telefono_e164` (PK), `fecha` de la última baja y `origen` (S-23).
- **`limites_peticiones`**: una fila por petición, con `clave_hash` = HMAC-SHA256(ip, `LIMITE_SAL`) en hex. Nunca guarda la IP en claro (S-60).

## 3. Administradores (S-44, S-45, S-46)

Diseño: **Supabase Auth (enlace mágico) + una lista de administradores en la base**. No se usa un claim ni `user_metadata`.

- `privado.administradores (user_id → auth.users, correo, exige_mfa, nota)`. El esquema `privado` no está expuesto por la API y la tabla no tiene políticas, así que nadie se puede dar de alta a sí mismo.
- `privado.es_admin()` es `security definer` con `search_path = ''`. Devuelve true si `auth.uid()` está en la lista y, cuando `exige_mfa = true`, la sesión es `aal2`.
- Revocar a un administrador es borrar su fila, y tiene efecto inmediato (no hay que esperar a que caduque el JWT).
- `public.soy_admin()` sirve solo para que el panel decida si muestra `/admin`. No concede nada.

Alta de un administrador. La hace una persona autorizada en el SQL editor de cada proyecto, después de invitar al usuario desde Auth:

```sql
insert into privado.administradores (user_id, correo, exige_mfa, nota)
select id, email, true, 'Titular' from auth.users where email = '<correo del administrador>';
```

Configuración que no está en estas migraciones y que se debe hacer en cada proyecto (DevOps):

- `enable_signup = false` en Auth y en `supabase/config.toml`.
- Redirect URLs exactas.
- SMTP propio.
- MFA TOTP activado.
- `[functions.webhook-pago] verify_jwt = false`.

## 4. RLS y permisos (S-40, S-41)

La RLS está **activa y forzada** (`force row level security`) en todas las tablas, también en `privado.administradores`. Además, se revocan los privilegios por defecto que Supabase concede en `public` y se dan solo los de esta tabla:

| Tabla | `anon` | `authenticated` sin ser admin | Administrador (`es_admin()`) | `service_role` (Edge Functions) |
| --- | --- | --- | --- | --- |
| `categorias`, `marcas`, `zonas_envio` | `select` de las activas | igual que `anon` | todo | todo |
| `productos` | `select` de los públicos (publicado, categoría y marca activas, registro vigente) | igual que `anon` | todo | todo |
| `variantes`, `imagenes` | `select` (variante activa) de productos públicos | igual que `anon` | todo | todo |
| `pedidos` | nada | nada | `select` de todas las columnas menos `token_consulta_hash` y `clave_idempotencia`; `update` solo de `estado`, `guia` y `notas_internas`, con la máquina de estados | `select`, `insert` y `update` (sin `delete`) |
| `eventos` | nada | nada | `select` | `select` e `insert` |
| `whatsapp_bajas` | nada | nada | `select` | todo |
| `limites_peticiones` | nada | nada | nada | todo |
| `privado.administradores` | nada | nada | nada (por la API) | nada |

**No existe ninguna política de lectura anónima sobre `pedidos`** (H1). La página de confirmación consulta el pedido a través de la Edge Function `estado-pedido`, que llama a `consultar_pedido(token)`.

`FORCE RLS` también afecta al dueño de las tablas. Las funciones `security definer` se ejecutan como `postgres`, que en Supabase tiene `BYPASSRLS`. La migración 03 **se detiene** si el rol que la aplica no tiene `BYPASSRLS`, para no dejar funciones que no vean los pedidos.

## 5. Funciones (las llaman las Edge Functions con `service_role`)

Todas son `security definer` con `search_path = ''`. Tienen `execute` revocado a `public`, `anon` y `authenticated`, y concedido solo a `service_role`. La única excepción es `soy_admin()`, que se concede a `authenticated`. Además, `alter default privileges` impide que una función nueva en `public` quede abierta por defecto.

Errores: los `SQLSTATE` `PT422`, `PT409`, `PT404` y `PT503` los traduce PostgREST a esos códigos HTTP. El `detail` es un JSON con el campo o con la lista de variantes.

| Función | Quién la usa | Qué hace |
| --- | --- | --- |
| `crear_pedido_pendiente(p_clave_idempotencia, p_lineas, p_nombre, p_correo, p_telefono, p_metodo_entrega, p_terminos_version, p_departamento, p_municipio, p_zona, p_direccion, p_referencias, p_nit, p_nombre_factura, p_notas, p_consentimiento_whatsapp, p_whatsapp_telefono, p_consentimiento_texto, p_consentimiento_version)` | `crear-pago` | Ver los detalles debajo de la tabla |
| `registrar_checkout_pedido(pedido_id, checkout_id)` | `crear-pago` | Guarda el id del checkout de Recurrente una sola vez. Es idempotente |
| `marcar_pedido_pagado(p_evento_id, p_via, p_pedido_id, p_checkout_id, p_pago_id, p_monto_centavos, p_moneda, p_detalle)` | `webhook-pago` (después de verificar la firma) y `conciliar-pagos` | Ver los detalles debajo de la tabla |
| `pedidos_por_conciliar(minutos = 10, limite = 100)` | `conciliar-pagos` | Pendientes de más de 10 minutos, con la marca `vencido` |
| `expirar_pedido(pedido_id)` | `conciliar-pagos`, **después** de confirmar en Recurrente que no hay pago | Pasa a `cancelado` (motivo `expirado`) un pendiente cuyo plazo ya venció |
| `consultar_pedido(token)` | `estado-pedido` | Ver los detalles debajo de la tabla |
| `whatsapp_destino_cliente(pedido_id, plantilla)` | `whatsapp-notificar` (justo antes de enviar) | Ver los detalles debajo de la tabla |
| `registrar_baja_whatsapp(telefono, origen, id_externo)` | `whatsapp-webhook` | Registra la baja. Devuelve `confirmar = true` solo la primera vez (una sola confirmación) |
| `registrar_evento(tipo, origen, id_externo, pedido_id, resultado, detalle)` | Todas | Envíos y fallos de WhatsApp, estados de Meta, otros webhooks, firmas inválidas y errores. Es idempotente por `(origen, id_externo)`. Los tipos que escriben las funciones de arriba están reservados |
| `consumir_limite(ambito, clave_hash, maximo, ventana_seg)` | `crear-pago`, `estado-pedido` | Ventana deslizante. Devuelve `false` si la petición supera el límite (S-60) |
| `anonimizar_pedido(pedido_id, motivo)` | Runbook (solicitud del titular) y purga | Borra nombre, correo, teléfonos, dirección, NIT, notas y token. Conserva importes, líneas, estado y la constancia de que hubo consentimiento |
| `purgar_datos_vencidos(meses_fiscales = null, meses_eventos = null)` | `pg_cron`, una vez al día | Anonimiza los pedidos sin pago de más de 30 días, borra los hashes de token vencidos y los límites de más de 48 h. Los pedidos pagados y los eventos solo se tocan si se le pasa un plazo. Registra solo conteos |

Detalles de las funciones principales:

- **`crear_pedido_pendiente`**
  - De cada línea lee solo `variante_id` y `cantidad`. Una cantidad debe ser un entero JSON de 1 a 10, así que rechaza `1.5`, `"3"` y `1e9`.
  - Suma las variantes repetidas y rechaza los carritos de más de 20 líneas.
  - Lee de la base el precio, las existencias y la tarifa de envío de la zona. Cualquier precio o total que venga en la petición se ignora.
  - Devuelve 409 con el detalle si una variante no está disponible o no alcanzan las existencias.
  - Normaliza el teléfono (`+502…`), el correo y el NIT.
  - Crea el pedido `pendiente_pago` y devuelve **una vez** el `token_consulta` en claro.
  - No reserva existencias.
  - Hay como máximo 3 pendientes por teléfono o por correo: los más antiguos pasan a `cancelado` con motivo `reemplazado`.
  - Si hay 200 pendientes en la última hora, devuelve `PT503`.
- **`marcar_pedido_pagado`**: es el **único camino a `pagado`**. Todo ocurre en una transacción:
  - Idempotencia por id de evento, con un advisory lock y la unicidad en `eventos`.
  - Comprueba que el checkout, el monto y la moneda coinciden con el pedido. Si no coinciden, el pedido pasa a `revision`.
  - Descuenta las existencias de forma atómica: `update … set existencias = existencias - n where id = … and existencias >= n`. Si alguna línea no alcanza, el pedido queda pagado con `sin_existencias = true` y se registra un evento.
  - Devuelve `resultado` con uno de estos valores: `pagado`, `revision`, `duplicado`, `ya_pagado`, `pago_adicional_revisar` o `pedido_no_encontrado`.
- **`consultar_pedido`**: devuelve número, estado, líneas, totales, tipo de entrega y el correo enmascarado (`a***@dominio`). Nunca devuelve teléfono, dirección ni NIT. Con un token inventado o vencido, o con el número de pedido, devuelve `null`, y `estado-pedido` responde 404 sin distinguir el caso.
- **`whatsapp_destino_cliente`**: recibe solo el `pedido_id` y saca el número de la base. Comprueba que haya consentimiento, que el estado corresponda a la plantilla, que no haya una baja posterior al consentimiento y que esa plantilla no se haya enviado ya para el pedido. Devuelve el número solo si se puede enviar.

### Qué hacen las Edge Functions con cada resultado de `marcar_pedido_pagado`

| Resultado | Respuesta a Recurrente | Acción |
| --- | --- | --- |
| `pagado` | 200 | Fuera de la transacción: WhatsApp al cliente (si `whatsapp_destino_cliente` lo permite) y aviso al gimnasio. Si `sin_existencias`, el aviso lo dice |
| `duplicado`, `ya_pagado` | 200 | Ninguna |
| `revision`, `pago_adicional_revisar` | 200 | Alerta al gimnasio, sin WhatsApp al cliente |
| `pedido_no_encontrado` | 200 | Alerta a Desarrollo |
| Error de la base | 500 | Recurrente reintenta. Como la transacción se deshizo, no hay éxito falso |

## 6. H5 y H7: cómo se resuelven

**H5: expiración frente a webhooks tardíos.**

1. No se reservan existencias en el pendiente, así que expirar no tiene que liberar nada.
2. Ningún proceso cancela por tiempo a ciegas. `conciliar-pagos` (cada 15 minutos) pide `pedidos_por_conciliar()` y consulta cada checkout en Recurrente. Si está pagado, llama a `marcar_pedido_pagado`. Solo si Recurrente confirma que no hay pago y `vencido = true`, llama a `expirar_pedido()`.
3. Si aun así llega un pago verificado para un pedido `cancelado` por expiración o por reemplazo, se acepta: pasa a `pagado` con las existencias revalidadas, se registra `tras_cancelacion: true` y se alerta al gimnasio. Si el pedido lo canceló un administrador, pasa a `revision`.
4. Si Recurrente no tiene API de consulta, `expirar_pedido` la dispara el encargado después de revisar el panel de Recurrente. El punto 3 cubre el caso de que se equivoque.

Probado: un pedido expirado recibe el webhook después y termina `pagado`, con la última unidad descontada.

**H7: bitácora inmutable frente al borrado prometido en el aviso de privacidad.**

1. `eventos` no guarda datos personales. Lo impone un `check` que rechaza las claves personales a cualquier profundidad (S-51), así que las Edge Functions tienen que recortar las respuestas de Recurrente y de Meta. Para WhatsApp se guardan el `wamid`, la plantilla, el estado y el código de error, nunca el número.
2. Los datos personales viven solo en `pedidos` (se anonimizan con `anonimizar_pedido`) y en `whatsapp_bajas` (se conservan como prueba de la baja, S-52).
3. `eventos` no admite UPDATE, DELETE ni TRUNCATE para ningún rol. La única excepción es `purgar_datos_vencidos(…, p_meses_eventos)`, que borra los eventos más antiguos que el plazo, registra el conteo y no se ejecuta mientras Legal no fije ese plazo (`null` por defecto).

Así, la promesa de borrado del aviso se cumple sobre `pedidos`, y la bitácora sigue sirviendo para auditar e impedir el doble procesamiento.

## 7. Semilla

`20261129000600_semilla_catalogo.sql` crea 7 categorías (todas exigen registro sanitario salvo «Accesorios»), la marca Beyond y los 8 productos disponibles de `productos-actuales.md`, cada uno con una variante. Todos quedan **sin publicar**, con existencias en 0 y sin aviso legal ni registro sanitario:

| SKU | Producto | Tamaño / sabor | Precio |
| --- | --- | --- | --- |
| BEY-WHEY-33 | Whey Protein 33 Servidas | 33 servidas | Q240.00 |
| BEY-NEBULA-2200 | Nebula Hidrolized 2.2 kg | 2.2 kg · 57 servidas | Q390.00 |
| BEY-CREA-MONO-200 | Creatine Monohidratada 200 Serv. | 200 servidas · Natural | Q320.00 |
| BEY-CREA-160 | Creatine Beyond 160 Serv. («nuevo») | 160 servidas · Punch (verificar) | Q290.00 |
| BEY-SHOCK-NO-80 | Shock Nitric Oxide 3.0 | 80 servidas · Limonada | Q300.00 |
| BEY-ABS-65 | ABS Burner 65 Servidas | 65 servidas | Q430.00 |
| BEY-CROMO-60 | Picolinato de Cromo 60 caps | 60 cápsulas | Q250.00 (verificar) |
| BEY-MAGNESIO-90 | Citrato de Magnesio 90 caps | 90 cápsulas | Q250.00 (verificar) |

Quedan por confirmar:

- La marca de cada producto (se asumió Beyond, según `catalogo-propuesto.md` §2).
- Los sabores y los tamaños reales.
- Los objetivos de cada producto (los asigna un entrenador).
- Las existencias.
- Las zonas y las tarifas de envío: la semilla no crea ninguna, así que **hasta cargarlas, solo funciona «Recoger en el gimnasio»**.

La semilla es idempotente. Va como migración, así que también se aplica en producción, lo que es deseable porque es el catálogo inicial sin publicar. Si DevOps prefiere `supabase/seed.sql`, se puede mover tal cual.

## 8. Cómo aplicar las migraciones

Hay que aplicarlas siempre como `postgres`, por la CLI. Nunca se pegan a mano por partes.

```bash
# Local (Docker): levanta Postgres, Auth y Storage y aplica migrations/ desde cero
supabase start
supabase db reset

# Staging y producción (proyecto enlazado; pide la contraseña de la base)
supabase link --project-ref <ref del proyecto>
supabase db push --dry-run   # revisar lo que se va a aplicar
supabase db push
```

Después de aplicarlas en cada proyecto:

1. Dar de alta a los administradores (sección 3) y configurar Auth (registro cerrado, redirecciones exactas, SMTP y MFA).
2. Programar con `pg_cron` las tareas `purgar_datos_vencidos()` (diaria) y la llamada a `conciliar-pagos` (cada 15 minutos, cuando exista la función).
3. Ejecutar el advisor de seguridad de Supabase y la consulta de S-40, que debe devolver 0 filas:
   ```sql
   select relname from pg_class
   where relkind = 'r' and relnamespace = 'public'::regnamespace
     and not (relrowsecurity and relforcerowsecurity);
   ```
4. Cargar las zonas de envío, las existencias y los datos de registro sanitario. Publicar cada producto solo cuando Legal lo apruebe.

## 9. Qué se verificó

Las migraciones se aplicaron desde cero en un **Postgres 16 local de usar y tirar**, con una imitación mínima de Supabase: roles `anon`, `authenticated` y `service_role` (este último con BYPASSRLS), `auth.users`, `auth.uid()` y `auth.jwt()`, y los privilegios por defecto abiertos de Supabase en `public`. Pasó una batería de pruebas con aserciones:

- Semilla: 8 productos y 8 variantes sin publicar, con los precios correctos. La semilla es idempotente.
- Publicación rechazada sin registro, con registro vencido o sin aviso legal. Un producto publicado cuyo registro vence desaparece para `anon`.
- `anon`: lee solo el catálogo público. Recibe «permission denied» en `pedidos`, `eventos`, `whatsapp_bajas`, `limites_peticiones`, `administradores`, en las escrituras y en todas las funciones.
- Usuario autenticado que no es administrador, incluso con `user_metadata.role = admin`: no escribe el catálogo y ve 0 pedidos.
- Administrador:
  - Lee pedidos y eventos, pero no `token_consulta_hash`.
  - No cambia importes, no pone `pagado` ni salta estados. Las transiciones válidas registran eventos con su `actor`.
  - Con `exige_mfa` y una sesión `aal1` pierde el acceso; con `aal2` lo recupera.
- `crear_pedido_pendiente`:
  - Ignora un precio y un total alterados y suma las variantes duplicadas.
  - Rechaza `1.5`, `"3"`, `1e9`, existencias insuficientes, productos no publicados, teléfonos `+1` y de 7 dígitos, municipios sin cobertura y un NIT sin nombre de factura.
  - Normaliza el teléfono, el correo y el NIT.
  - Es idempotente con la misma clave.
  - Deja como máximo 3 pendientes por teléfono.
- `consultar_pedido`: funciona con el token. Devuelve `null` con un token inventado o con el número de pedido. No devuelve teléfono, dirección ni NIT.
- `marcar_pedido_pagado`:
  - Con un monto distinto o un checkout ajeno, el pedido pasa a `revision` sin descontar existencias.
  - Con un pago correcto, el pedido pasa a `pagado` y descuenta existencias.
  - Un evento repetido devuelve `duplicado`; otro pago para un pedido pagado devuelve `pago_adicional_revisar`.
  - Rechaza un `detalle` con datos personales.
  - Un UPDATE directo a `pagado`, incluso con `service_role`, se rechaza.
- **Concurrencia** (procesos en paralelo): tres pagos por la última unidad dejan las existencias en 0, nunca negativas. Uno se queda la unidad y dos quedan `sin_existencias`. El mismo evento enviado 3 veces en paralelo se procesa una sola vez.
- H5: un pedido expirado tras la conciliación termina `pagado` si el webhook llega tarde.
- `eventos`: UPDATE, DELETE y TRUNCATE rechazados, incluso para el dueño. Un `detalle` con `to` (teléfono) se rechaza. Es idempotente por `id_externo`.
- WhatsApp:
  - Sin consentimiento, no se envía.
  - Después de «BAJA», no se envía, y una baja repetida no genera una segunda confirmación.
  - Un opt-in nuevo posterior habilita solo el pedido nuevo.
  - Una plantilla ya enviada no se repite.
- `consumir_limite`: la sexta petición en un minuto se rechaza.
- Anonimización y purga se ejecutan.
- Migración 07 (2026-12-29): `consumir_limite` rechaza un máximo o una ventana nulos. Las funciones, tablas y secuencias nuevas de `public` nacen cerradas para `anon` y `authenticated`: **cada migración nueva debe conceder sus permisos de forma explícita**.
- Auditoría: todas las tablas de `public` y `privado` con RLS activa y forzada. Todas las `security definer` con `search_path` fijo. Ninguna función de `public`, salvo `soy_admin`, es ejecutable por `anon` o `authenticated`.

Para repetirlas: `PGHOST=localhost PGUSER=postgres supabase/tests/correr.sh` contra un Postgres local de usar y tirar. También corren en cada PR (`.github/workflows/seguridad.yml`).

## 10. Qué no se verificó

- **No se aplicaron en Supabase**, ni local con `supabase start` ni remoto. Falta comprobar en Supabase real:
  - Que `postgres` tiene BYPASSRLS. Si no lo tiene, la migración 03 se detiene a propósito.
  - Que `pgcrypto` está en `extensions`.
  - El bucket de Storage: la migración 05 se omitió en local porque no había esquema `storage`.
  - El advisor de seguridad.
  - Que PostgREST traduce `PT409`/`PT422`/`PT503` y los errores del trigger.
  - El comportamiento real de `auth.uid()` y de `aal` con sesiones de Supabase Auth.
- La prueba de T09 «con la clave publicable», hecha por HTTP contra PostgREST. En local se probó con `set role anon`, que es equivalente a nivel de base pero no prueba la API.
- Las Edge Functions (`crear-pago`, `webhook-pago`, `conciliar-pagos`, `estado-pedido`, `whatsapp-notificar`, `whatsapp-webhook`) no existen todavía. El contrato de arriba es lo que deben cumplir.
- Los formatos de Recurrente: nombres de los eventos, si los montos vienen en centavos, el id del checkout y del pago y la metadata con `pedido_id` **[VERIFICAR]**.
- Los prefijos de teléfono válidos en Guatemala: se aceptan los que empiezan por 2 a 7 **[VERIFICAR]**.

## 11. Decisiones pendientes

| Decisión | Quién | Valor provisional |
| --- | --- | --- |
| Plazo de conservación de pedidos pagados (`p_meses_fiscales`) | Contador / Legal | Sin anonimizar |
| Plazo de conservación de `eventos` (`p_meses_eventos`) | Legal | Sin purga |
| Levantar una baja de WhatsApp con un opt-in nuevo en un checkout posterior | Legal | Se levanta solo para el pedido nuevo |
| Estado `listo_retiro` para la recogida | Operaciones | No existe; se usa `en_preparacion → entregado` |
| Si el administrador puede pasar un pedido de `revision` a `pagado` tras verificar | Seguridad / Finanzas | No (S-47): solo `cancelado` o `reembolsado` |
| Si al cancelar o reembolsar se devuelven las existencias | Operaciones | No: el encargado las ajusta en el panel |
| MFA obligatorio para todos los administradores | Titular | `exige_mfa` por administrador (true para el titular) |
