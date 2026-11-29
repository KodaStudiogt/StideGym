# Requisitos de seguridad: tienda en línea de StideGym

Seguridad (Koda Studio) · 2026-11-29 · Tarea T08 del plan · Estado: borrador para Desarrollo.

Este documento fija lo que Desarrollo debe cumplir y lo que Seguridad comprobará en la auditoría (T21). Cada requisito tiene un id estable (`S-xx`), una prioridad, su motivo (con el ataque que evita) y la forma de verificarlo. Un requisito no se da por cumplido hasta que su verificación pasa en staging.

**Prioridades**

| Prioridad | Significado | Efecto en el lanzamiento |
| --- | --- | --- |
| **Crítico** | Su fallo permite robar dinero o datos personales, enviar mensajes a nombre del gimnasio o tomar el control del panel | Bloquea el paso a producción (T27) |
| **Importante** | Su fallo causa pérdidas, fraude o exposición limitada, o deja sin detectar un ataque | Bloquea el lanzamiento salvo que el titular acepte el riesgo por escrito con fecha de cierre |
| **Menor** | Endurecimiento o buena práctica | Se puede cerrar después del lanzamiento |

Lo marcado **[VERIFICAR]** depende de la documentación vigente de un tercero (Recurrente, Meta, Supabase, Vercel) y hay que confirmarlo antes de implementar.

**Nombres que usa este documento.** `plan.md` y `cronograma-y-flujo.md` usan nombres distintos para las mismas funciones. Aquí se usan los de `plan.md`, más las dos que faltan en él:

| Edge Function | Quién la llama | `verify_jwt` |
| --- | --- | --- |
| `crear-pago` | El navegador (público) | Activado (clave publicable), pero no es una defensa: la clave es pública |
| `estado-pedido` | Las páginas de confirmación y de pago no completado | Activado |
| `webhook-pago` | Solo Recurrente | **Desactivado**: la autenticación es la firma |
| `conciliar-pagos` | Solo `pg_cron` / programador | Activado, con la clave secreta |
| `whatsapp-notificar` | Solo `webhook-pago` y `conciliar-pagos` (preferible: módulo compartido, no endpoint) | Activado, con secreto interno |
| `whatsapp-webhook` | Solo Meta | **Desactivado**: la autenticación es la firma |

---

## 0. Estado actual y hallazgos en los documentos

Revisión del repositorio `/home/user/stidegym` (rama `desarrollo/v1`, un solo commit `bcec400`) y de `plan.md`, `cronograma-y-flujo.md`, `ux.md`, `pasarela-y-cotizacion.md` y `legal/aviso-de-privacidad.md`.

- **Secretos en el repositorio y en el historial:** no se encontró ninguno (búsqueda de claves de Stripe/Recurrente, JWT, claves `sb_secret_`/`sb_publishable_`, tokens de Meta `EAA…`, claves privadas, `whsec_`, tokens de GitHub y de AWS en todos los commits). Hoy el repo solo tiene documentos y el esqueleto que crean otros agentes.
- **No existe `.gitignore` ni `vercel.json` todavía.** Se cubren con S-50 y S-30.

| # | Hallazgo | Prioridad | Escenario | Requisito que lo cierra |
| --- | --- | --- | --- | --- |
| H1 | `plan.md` dice que la página de éxito «consulta el estado del pedido», pero la RLS prohíbe al público leer `pedidos`. No está definido cómo se consulta | Crítico si se resuelve mal | Para que la página funcione, alguien añade una política `select` para `anon` en `pedidos`. La RLS no puede limitarla «al pedido de este cliente» sin un secreto, así que cualquiera con la clave publicable descarga todos los nombres, teléfonos y direcciones | S-07, S-42 |
| H2 | El panel entra con enlace mágico, pero ningún documento dice que haya que desactivar el registro abierto ni cómo se define «administrador» | Crítico | Con el registro abierto, un atacante pide un enlace mágico con su correo, obtiene una sesión `authenticated` y, si la RLS solo comprueba `auth.role() = 'authenticated'`, edita precios a Q0.01 o lee todos los pedidos | S-44, S-45 |
| H3 | `plan.md` define `whatsapp-notificar` como «interna», sin decir cómo se impide llamarla desde fuera | Crítico | La función se despliega con `verify_jwt` y nada más. Cualquiera con la clave publicable la llama con un teléfono y un texto, y envía plantillas pagadas por el gimnasio a miles de números: costo, bloqueos y suspensión de la WABA | S-21, S-22 |
| H4 | `cronograma-y-flujo.md` 3.7 crea el usuario del sistema con «control total», ambos permisos (`messaging` y `management`) y caducidad «Nunca», sin rotación periódica | Importante | Si el token se filtra (log, captura de pantalla, laptop), quien lo tenga puede enviar mensajes y además modificar plantillas y la configuración de la WABA, indefinidamente | S-24 |
| H5 | El pedido pendiente expira a los 60 min (`cronograma-y-flujo.md` 4.3), pero el webhook puede llegar después | Importante | El cliente paga en el minuto 59, el webhook llega en el 62, el pedido ya está CANCELADO y el pago se descarta o, al revés, se reactiva sin control de existencias | S-06 |
| H6 | No está decidido si las existencias se reservan al crear el pedido o se descuentan al pagar (`cronograma-y-flujo.md` dice «si se reservaron», `plan.md` descuenta en el webhook) | Importante | Si se reservan: un bot crea pedidos pendientes y deja todo el catálogo «agotado» durante horas. Si se descuentan sin atomicidad: dos pagos simultáneos venden la última unidad dos veces | S-05, S-62 |
| H7 | La bitácora `eventos` es «sin cambios posteriores», pero el aviso de privacidad promete borrado y plazos | Importante | Si `eventos` guarda las respuestas completas de Meta y de Recurrente, contiene teléfonos y correos que nunca se pueden borrar, y la promesa del aviso es falsa | S-51, S-52 |
| H8 | `ux.md` 2.8 muestra «el motivo que devuelve la pasarela» en la página de pago no completado | Menor | Un atacante envía por WhatsApp un enlace real de la tienda con `?motivo=Llame al 5xxx-xxxx para su reembolso`. Si el texto sale de la URL, la tienda muestra el mensaje del estafador | S-36 |
| H9 | `ux.md` 2.7 muestra «Le enviamos la confirmación a [correo]» en la página de confirmación | Menor | Quien tenga el enlace de confirmación (reenviado, en el historial de un equipo compartido) ve el correo completo del cliente | S-07 |
| H10 | Sitio sin build y panel con Supabase Auth: la tentación es cargar `supabase-js` desde un CDN | Importante | Se añade `https://esm.sh` o `cdn.jsdelivr.net` a `script-src`. Cualquier paquete de ese CDN pasa a poder ejecutarse en la tienda y en `/admin`, y un compromiso del CDN roba las sesiones de administrador | S-31 |
| H11 | El aviso de privacidad dice que se guardan marca y últimos 4 dígitos de la tarjeta | Menor | No hacen falta para operar. Si Recurrente los envía, guardarlos amplía lo que se expone en una filtración | S-51 |
| H12 | El aviso de privacidad cita el repositorio `/home/user/tienda-gimnasio` y `plan.md` cita `KodaStudiogt/tienda-gimnasio`; el repositorio real es `stidegym` | Menor | Sin impacto directo; Legal debe corregir la referencia | — |

---

## 1. Pagos (Recurrente, checkout alojado)

**S-01 · Crítico · Precio calculado solo en el servidor.**
`crear-pago` acepta únicamente `[{ variante_id, cantidad }]`, el tipo de entrega, la zona y los datos del cliente. Ignora (no lee) cualquier campo de precio, subtotal, envío, total o descuento que llegue en la petición. Lee de `variantes` el precio vigente en centavos (enteros, nunca `float`), rechaza las variantes inactivas, de productos no publicados o inexistentes, toma la tarifa de envío de una tabla de zonas (nunca del cliente), calcula el total y crea el checkout de Recurrente por ese monto exacto y en GTQ.
- *Motivo:* el carrito vive en `localStorage` y la petición se puede editar. Un atacante manda `{"precio": 100}` o modifica el total y paga Q1.00 por un pedido de Q1,250.
- *Verificación:* prueba automatizada que envía precio, total y envío alterados y comprueba que el pedido y el checkout tienen el monto del servidor; prueba con una variante despublicada (debe devolver 409/422); revisión de código: ningún campo de precio del cuerpo se usa.

**S-02 · Crítico · Cantidades y existencias validadas en el servidor.**
`cantidad` es entero entre 1 y 10 (el máximo de `ux.md`) y no mayor que las existencias; se rechazan variantes repetidas (se suman antes de validar) y carritos de más de 20 líneas. Si una variante está agotada o no alcanza, la respuesta es 409 con el detalle para que el front muestre el aviso de `ux.md` 2.4.
- *Motivo:* cantidades negativas, cero o decimales pueden producir totales negativos o descuentos involuntarios; cantidades enormes vacían el inventario al pagar.
- *Verificación:* pruebas con `cantidad` = -1, 0, 1.5, 11, `"3"`, `1e9`, variante duplicada y 21 líneas.

**S-03 · Crítico · El pedido pasa a PAGADO solo por un pago verificado en el servidor.**
Solo dos caminos cambian el estado a PAGADO, y los dos llaman a la misma función de base de datos (`marcar_pedido_pagado`): el webhook firmado (S-04) y la conciliación contra la API de Recurrente (S-06). Ningún parámetro de la URL de regreso, ninguna llamada del navegador y ningún otro endpoint puede hacerlo. Antes de marcarlo, se comprueba que el **monto, la moneda (GTQ) y el id del checkout** del evento coinciden con los guardados en el pedido; si no coinciden, el pedido pasa a `REVISION`, se registra el evento y se alerta al gimnasio, sin descontar existencias ni enviar WhatsApp.
- *Motivo:* la página de éxito la puede abrir cualquiera. Además, un atacante podría pagar un checkout barato propio y reenviar ese evento legítimo intentando aplicarlo a un pedido caro.
- *Verificación:* abrir `/compra/confirmacion/?pedido=…&estado=paid` sin pagar → el pedido sigue PENDIENTE_PAGO. Webhook válido con un monto distinto → `REVISION`. Revisión de grants: `anon` y `authenticated` no tienen `update` sobre `pedidos.estado` salvo el administrador para los estados posteriores a PAGADO (S-47).

**S-04 · Crítico · Verificación del webhook de Recurrente.**
`webhook-pago`:
1. Lee el **cuerpo crudo** (bytes) antes de parsear el JSON y verifica la firma sobre ese cuerpo, nunca sobre un JSON re-serializado. Según la documentación de Recurrente los webhooks se firman con Svix (cabeceras `svix-id`, `svix-timestamp`, `svix-signature`, secreto `whsec_…`) **[VERIFICAR]**; se usa la librería oficial de verificación o una implementación con HMAC-SHA256 y comparación en tiempo constante.
2. Rechaza con 401 las firmas inválidas o ausentes y con 400 las marcas de tiempo fuera de una **tolerancia de ±5 minutos**.
3. Es **idempotente por id de evento**: restricción `unique (proveedor, evento_id)` en `eventos`; el registro del evento, el cambio a PAGADO y el descuento de existencias ocurren en **una sola transacción**. Un evento repetido devuelve 200 sin efectos.
4. Solo procesa los tipos de evento esperados (pago exitoso, fallido, reembolso) **[VERIFICAR nombres]** e ignora el resto con 200.
5. Responde rápido (2xx) y deja el envío de WhatsApp fuera de la transacción, para que un fallo de Meta no haga que Recurrente reintente y no deshaga el pago.
6. Desplegada con `verify_jwt = false` (Recurrente no manda un JWT de Supabase); por eso la firma es su única autenticación.
- *Motivo:* sin firma, cualquiera hace `POST` a la URL pública con `{"type":"payment.succeeded","pedido":"…"}` y recibe mercancía sin pagar. Sin tolerancia, un evento capturado se puede reenviar meses después. Sin idempotencia, los reintentos normales de Recurrente descuentan existencias dos veces y mandan dos WhatsApp.
- *Verificación:* pruebas con firma alterada (401), sin cabeceras (401), cuerpo modificado tras firmar (401), marca de tiempo de hace 10 min (400), el mismo evento enviado 3 veces en paralelo (un solo cambio, existencias bajan una vez, un solo WhatsApp), evento válido de otro tipo (200 sin efecto).

**S-05 · Crítico · Descuento de existencias atómico.**
El descuento se hace dentro de `marcar_pedido_pagado` con `update variantes set existencias = existencias - n where id = $1 and existencias >= n` por línea, en la misma transacción. Si alguna línea no alcanza, el pedido queda PAGADO con la marca `sin_existencias` y alerta al gimnasio (excepción «Pagado pero sin existencias» de `cronograma-y-flujo.md` 4.3); nunca quedan existencias negativas (`check (existencias >= 0)`). En la v1 **no se reservan existencias** al crear el pedido pendiente (ver S-62).
- *Motivo:* dos clientes que pagan a la vez la última unidad la venderían dos veces; una reserva al crear el pendiente permite bloquear el inventario con pedidos falsos.
- *Verificación:* prueba de concurrencia con dos webhooks simultáneos por la última unidad; restricción `check` presente en la migración.

**S-06 · Importante · Reconciliación y expiración.**
`conciliar-pagos` se ejecuta cada 15 minutos (`pg_cron`): para cada pedido PENDIENTE_PAGO de más de 10 minutos consulta el checkout en la API de Recurrente **[VERIFICAR que exista la consulta]** y, si está pagado, llama a `marcar_pedido_pagado` con el mismo control de monto (S-03). Un pedido solo pasa a CANCELADO por expiración (60 min) **después** de que la conciliación confirme que no hay pago; si llega un pago verificado para un pedido CANCELADO, pasa a PAGADO con existencias revalidadas (S-05) y alerta. Si Recurrente permite expirar el checkout, se expira al cancelar **[VERIFICAR]**. Si no hay API de consulta, el encargado revisa a diario el panel de Recurrente (proceso de `cronograma-y-flujo.md` 4.2, paso 10).
- *Motivo:* webhooks perdidos o tardíos dejan pedidos cobrados sin atender, o cancelados con el dinero ya cobrado (contracargos).
- *Verificación:* en sandbox, pagar con el webhook desactivado → el pedido pasa a PAGADO en ≤ 15 min; pagar en el minuto 59 y entregar el webhook en el 62 → PAGADO, sin perder el pago.

**S-07 · Crítico · La página de regreso no confirma nada y no expone datos.**
`/compra/confirmacion/` y `/compra/pago-no-completado/` solo **consultan**. Al crear el pedido, el servidor genera un `token_consulta` aleatorio (≥ 128 bits, `gen_random_bytes`), guarda solo su hash SHA-256 y lo incluye en la `success_url` de Recurrente. `estado-pedido` recibe ese token y devuelve únicamente: número de pedido, estado, líneas, totales, tipo de entrega y el correo **enmascarado** (`j***@gmail.com`). Nunca devuelve teléfono, dirección ni NIT. El número de pedido visible no sirve para consultar (puede ser correlativo; el token no). El token deja de servir 30 días después del pago. Las URL de regreso (`success_url`, `cancel_url`) las construye el servidor con el origen fijo de la tienda; no se aceptan del cliente.
- *Motivo:* ver H1 y H9. Con URL de regreso aceptadas del cliente, un atacante crea checkouts reales de la tienda que, tras pagar, mandan a la víctima a una página de phishing.
- *Verificación:* `estado-pedido` con un token inventado o con el número de pedido → 404 sin distinguir; respuesta sin teléfono ni dirección; `crear-pago` con `success_url` en el cuerpo → se ignora.

**S-08 · Crítico · Los datos de tarjeta nunca tocan nuestros sistemas.**
El sitio no tiene campos de tarjeta, no carga scripts ni iframes de Recurrente y redirige al checkout alojado con una navegación normal. Las Edge Functions no reciben, registran ni guardan número, vencimiento ni CVV. Del pago solo se guarda: id del checkout y del pago, estado, monto, moneda y fecha (no la marca ni los últimos 4 dígitos, salvo que Finanzas los necesite para contracargos: decisión escrita). El front solo redirige a URL cuyo origen sea el del checkout de Recurrente (lista fija **[VERIFICAR dominio]**).
- *Motivo:* mantiene a la tienda fuera del alcance de PCI DSS más allá del cuestionario mínimo (SAQ A) y evita un redireccionamiento abierto si alguien manipula la respuesta de `crear-pago`.
- *Verificación:* inspección del HTML, la CSP (S-30) y el esquema; prueba que simula una respuesta de `crear-pago` con `https://evil.example` → el front no navega.

**S-09 · Crítico · Claves de Recurrente solo en el servidor.**
La clave secreta, la pública de API y el secreto del webhook viven solo como secretos de Supabase (`RECURRENTE_SECRET_KEY`, `RECURRENTE_PUBLIC_KEY`, `RECURRENTE_WEBHOOK_SECRET`). El front no las necesita (no hay SDK de Recurrente en el navegador). Staging usa las claves de sandbox y producción las de producción; **nunca** se cargan claves de producción en staging.
- *Verificación:* `grep` del repo y del sitio desplegado; `supabase secrets list` en cada proyecto (solo nombres).

---

## 2. WhatsApp Cloud API

**S-20 · Crítico · Verificación del webhook de Meta.**
`whatsapp-webhook`:
- `GET` de verificación: responde `hub.challenge` solo si `hub.mode = subscribe` y `hub.verify_token` coincide (comparación en tiempo constante) con `WHATSAPP_VERIFY_TOKEN` (≥ 32 bytes aleatorios). Si no, 403.
- `POST`: calcula HMAC-SHA256 del **cuerpo crudo** con el App Secret (`WHATSAPP_APP_SECRET`) y lo compara en tiempo constante con `X-Hub-Signature-256` (`sha256=…`). Sin cabecera o con firma inválida → 401 y nada se procesa.
- Idempotencia por id de mensaje o de estado (`wamid`) con restricción única.
- `verify_jwt = false`; la firma es su única autenticación.
- *Motivo:* sin firma, cualquiera envía un «BAJA» falso para dar de baja a clientes, o un estado `delivered` falso que oculta fallos de entrega, o un mensaje entrante falso que dispare respuestas automáticas a números ajenos.
- *Verificación:* POST sin firma (401), con firma de otro secreto (401), con cuerpo alterado (401); GET con token incorrecto (403).

**S-21 · Crítico · `whatsapp-notificar` no se puede invocar desde fuera.**
Preferible: el envío es un módulo compartido (`supabase/functions/_compartido/whatsapp.ts`) que importan `webhook-pago` y `conciliar-pagos`, sin endpoint propio. Si se despliega como función, exige una cabecera con `WHATSAPP_INTERNO_SECRET` (comparación en tiempo constante) además del JWT, y no acepta la clave publicable. En ambos casos **solo recibe `pedido_id`**: el teléfono, el nombre y los datos del mensaje se leen de la base de datos, y solo se envía si el pedido está PAGADO (o en el estado que corresponda a la plantilla) y no se envió antes esa plantilla para ese pedido.
- *Motivo:* ver H3. Una función que acepta `{telefono, texto}` convierte la cuenta del gimnasio en un servicio de spam gratuito para el atacante.
- *Verificación:* llamada con la clave publicable (401/403); llamada con `telefono` en el cuerpo (se ignora); llamada con un pedido pendiente (no envía).

**S-22 · Crítico · Destinatarios limitados y número validado.**
- Teléfono del cliente: el servidor lo normaliza a E.164 y solo acepta `+502` seguido de 8 dígitos **[VERIFICAR prefijos móviles válidos en Guatemala]**; rechaza otros países en la v1. Se valida en `crear-pago`, no solo en el formulario.
- El cliente solo recibe mensajes de **su** pedido pagado, al número guardado en ese pedido.
- El número del gimnasio (`nuevo_pedido_interno`) es un secreto o una fila de configuración que solo cambia el administrador; nunca viene de una petición.
- La respuesta automática a mensajes entrantes (opción A de `cronograma-y-flujo.md` 3.4) solo va al remitente, como máximo **una vez cada 24 horas por número**, y no lleva datos de pedidos.
- *Motivo:* evita enviar mensajes a terceros arbitrarios y los bucles de respuesta automática (dos bots respondiéndose cuestan dinero por cada mensaje y bajan la calificación de calidad del número).
- *Verificación:* pruebas con `+1…`, `+502` con 7 y 9 dígitos, letras y espacios; dos mensajes entrantes seguidos → una sola respuesta automática.

**S-23 · Crítico · Plantillas solo con opt-in registrado; baja con «BAJA».**
- La casilla de WhatsApp viene **desmarcada** y separada de los términos (aviso de privacidad 6.2). El servidor guarda `whatsapp_opt_in` (booleano), `whatsapp_opt_in_at` (hora del servidor, no del navegador), `whatsapp_opt_in_texto_version` y el canal. Sin opt-in, no se envía ninguna plantilla al cliente (el aviso interno al gimnasio sí sale).
- Tabla `whatsapp_bajas (telefono_e164, fecha, origen)`. `whatsapp-webhook` procesa el texto entrante normalizado (sin espacios, mayúsculas, sin tildes) igual a `BAJA` (y opcionalmente `STOP`): registra la baja, envía **una** confirmación y no envía nada más a ese número. Toda función que envía consulta `whatsapp_bajas` justo antes del envío. Una baja solo se levanta con un opt-in nuevo y explícito en un checkout posterior (decisión que debe confirmar Legal).
- Solo se usan plantillas aprobadas de la categoría «utilidad»; no hay mensajes promocionales en la v1.
- *Motivo:* política de WhatsApp Business y aviso de privacidad. Enviar sin consentimiento o tras una baja genera reportes y bloqueos que llevan a la restricción de la WABA.
- *Verificación:* pedido pagado sin opt-in → solo aviso interno; responder «baja » desde el número de prueba → registro en `whatsapp_bajas`, una confirmación, y el siguiente pedido pagado de ese número no recibe plantilla.

**S-24 · Importante · Token permanente con permisos mínimos y rotación.**
- El token del usuario del sistema existe **solo** como secreto de Supabase (`WHATSAPP_TOKEN`), lo genera y lo pega el administrador del portafolio del gimnasio en sesión acompañada (`cronograma-y-flujo.md` 3.7). No va a Vercel, al repositorio, a chats ni a correos.
- El usuario del sistema tiene rol **Empleado** (no Administrador), asignado solo a la WABA del gimnasio y a la app, con el permiso `whatsapp_business_messaging`. `whatsapp_business_management` solo si una función lo necesita de verdad (la v1 no gestiona plantillas por API: se crean en el WhatsApp Manager) **[VERIFICAR qué activos y permisos exige Meta hoy]**. Esto corrige H4.
- Si se elige caducidad «Nunca», la rotación es obligatoria: cada 6 meses, en el traspaso del proyecto, cuando sale una persona con acceso y ante cualquier sospecha. El App Secret se rota en los mismos casos. Cada rotación se anota (sin el valor) en el registro de decisiones.
- *Motivo:* un token filtrado con control total y sin caducidad permite operar la WABA del gimnasio indefinidamente.
- *Verificación:* captura del usuario del sistema (rol, activos, permisos) en la auditoría; prueba de rotación en staging documentada en el runbook (T24).

**S-25 · Importante · Límite de envíos y reintentos.**
- Restricción única `(pedido_id, plantilla)` en la tabla de mensajes: cada plantilla se envía como máximo una vez por pedido.
- Reintentos: hasta 3, con espera creciente (por ejemplo 1, 5 y 25 min), **solo** ante errores transitorios (5xx, 429, red). Los errores definitivos (número sin WhatsApp, plantilla inválida, 401) no se reintentan: se registra el código y se pasa al respaldo por correo y a la alerta al gimnasio (`cronograma-y-flujo.md` 4.3).
- Cortacircuitos global: si se superan **100 envíos por hora** o **500 por día** (ajustable por Finanzas según el volumen), se detienen los envíos al cliente, se avisa a Desarrollo y al gimnasio, y los pedidos siguen su curso.
- *Motivo:* un error de lógica o un ataque que genere pedidos pagados en bucle no debe convertirse en una factura de Meta ni en la suspensión del número.
- *Verificación:* forzar tres fallos 500 (tres reintentos y error registrado), un fallo 131026 o equivalente (sin reintento), y superar el límite en staging (envíos detenidos y alerta).

**S-26 · Menor · Contenido de los mensajes.**
Las variables de plantilla salen de la base de datos, recortadas a su longitud máxima, sin URL aportadas por el cliente. El aviso interno lleva número de pedido, total, entrega y el enlace al panel; no el teléfono ni la dirección completos (el gimnasio los ve en el panel con sesión).

---

## 3. Frontend

**S-30 · Crítico · CSP estricta en `vercel.json`.**
Cabeceras para todas las rutas (incluida `/admin`):

```
Content-Security-Policy:
  default-src 'none';
  script-src 'self';
  style-src 'self';
  img-src 'self' https://<ref>.supabase.co data:;
  font-src 'self';
  connect-src https://<ref>.supabase.co;
  manifest-src 'self';
  base-uri 'none';
  form-action 'self';
  frame-ancestors 'none';
  object-src 'none';
  upgrade-insecure-requests
Strict-Transport-Security: max-age=63072000; includeSubDomains
X-Content-Type-Options: nosniff
Referrer-Policy: strict-origin-when-cross-origin   (no-referrer en /compra/*)
Permissions-Policy: camera=(), microphone=(), geolocation=(), payment=()
```

Reglas: sin `'unsafe-inline'`, sin `'unsafe-eval'`, sin comodines (`https:`, `*.supabase.co`): se escribe el host exacto del proyecto de cada entorno (staging y producción tienen CSP distinta, o una lista con los dos). `data:` en `img-src` solo si hace falta para iconos; si no, se quita. Sin atributos `style="…"` ni manejadores `onclick` en el HTML; los estilos dinámicos se aplican con clases o con `element.style.prop` (CSSOM), no con `setAttribute('style', …)`. El JSON-LD de `Product` se genera como `<script type="application/ld+json">` con `textContent = JSON.stringify(…)` (no es ejecutable y no necesita excepción). Se recomienda además `require-trusted-types-for 'script'` si no rompe nada en staging **[VERIFICAR]**.
- *Motivo:* la sesión del administrador vive en `localStorage` en el mismo origen que la tienda: cualquier XSS en una ficha roba el panel. La CSP es la segunda barrera después de S-32.
- *Verificación:* `curl -sI` a cada ruta del preview; el navegador no muestra violaciones CSP en la suite e2e; revisión de cada fuente externa contra la tabla siguiente.

**Recursos externos permitidos** (cualquier otro necesita justificación escrita y revisión de Seguridad):

| Origen | Directiva | Por qué |
| --- | --- | --- |
| `https://<ref>.supabase.co` | `connect-src` | API de datos, Auth del panel y Edge Functions |
| `https://<ref>.supabase.co` | `img-src` | Fotos de producto del bucket público |
| Checkout de Recurrente | Ninguna (navegación de nivel superior, no la controla la CSP) | El pago ocurre fuera del sitio |
| `https://wa.me` | Ninguna (enlace con `target="_blank"`) | Botón de consultas |
| Captcha (solo si se activa S-61) | `script-src`, `frame-src`, `connect-src` del proveedor | Única excepción prevista; se documenta al activarla |

No se usan Google Fonts, analítica de terceros, píxel de Meta ni widgets externos en la v1. Si Marketing pide analítica (T26), se evalúa Vercel Web Analytics (mismo origen **[VERIFICAR]**) y Legal actualiza el aviso de cookies.

**S-31 · Importante · Sin dependencias desde CDN.**
Si el panel o la tienda usan `supabase-js`, se incluye una versión fijada y empaquetada como ES module dentro del repositorio (`js/vendor/`), con la versión y el hash SHA-256 anotados en `js/vendor/LEEME.md`, y se actualiza a mano. Alternativa: llamar a PostgREST y a las Edge Functions con `fetch`. Corrige H10.
- *Verificación:* `script-src` es solo `'self'`; ningún `import` apunta a un origen externo.

**S-32 · Crítico · Nada de `innerHTML` con datos.**
Todo dato que venga de Supabase (nombres, descripciones, marcas), de la URL, de `localStorage`/`sessionStorage` o de una respuesta de función se pinta con `textContent`, `createElement` y atributos (`setAttribute` con valores validados). Prohibidos `innerHTML`, `outerHTML`, `insertAdjacentHTML`, `document.write` y `eval`/`new Function` con datos. Las descripciones del producto son texto plano (los párrafos se separan por saltos de línea, no con HTML). Los `href` construidos con datos se validan: solo `https://wa.me/…` con `encodeURIComponent` o rutas internas.
- *Motivo:* un administrador comprometido (o con una cuenta robada) que guarda `<img src=x onerror=…>` en una descripción ejecutaría código en el navegador de todos los clientes y de los demás administradores.
- *Verificación:* `grep -rnE "innerHTML|outerHTML|insertAdjacentHTML|document\.write|eval\(|new Function" js/` sin resultados (o cada uno justificado con contenido estático); prueba e2e con un producto cuyo nombre es `<img src=x onerror=alert(1)>` → se ve el texto.

**S-33 · Crítico · Carrito y almacenamiento local como datos no confiables.**
El carrito en `localStorage` guarda solo `[{ variante_id, cantidad }]`, con una versión de esquema. Al leerlo se valida: JSON válido, como máximo 20 líneas, `variante_id` con formato UUID, `cantidad` entero 1–10; lo inválido se descarta sin romper la página. El precio que se muestra se toma siempre del catálogo recién leído, nunca del almacenamiento. `sessionStorage` (datos del formulario, `ux.md` 2.5) se borra al confirmar el pago y no guarda nada que no esté en el formulario. Ningún secreto, token de consulta ni sesión de cliente va al almacenamiento local (la sesión de Supabase del panel es la única excepción, ver S-30).
- *Motivo:* el usuario o una extensión puede escribir cualquier cosa; un valor malformado no debe romper el sitio ni llegar sin validar a `crear-pago` (que de todos modos lo vuelve a validar, S-01/S-02).
- *Verificación:* prueba e2e que siembra en `localStorage` precios, cantidades negativas, JSON roto y 500 líneas.

**S-34 · Crítico · Protección contra manipulación de precios (prueba de extremo a extremo).**
Además de S-01, la suite e2e (T22) incluye un caso que modifica el precio en `localStorage` y en la petición interceptada, y comprueba que el checkout de sandbox muestra el monto del servidor. Es condición de aceptación de T12 y de T21.

**S-35 · Importante · CORS de las Edge Functions.**
`crear-pago` y `estado-pedido` devuelven `Access-Control-Allow-Origin` con el origen exacto de la petición **solo** si está en la lista `ORIGENES_PERMITIDOS` (secreto por entorno: en producción el dominio de la tienda y su variante `www`; en staging el dominio de staging y el patrón de previews del proyecto de Vercel). Nunca `*`, nunca reflejar cualquier `Origin`. `Vary: Origin`, métodos `POST, OPTIONS`, cabeceras `content-type, authorization, apikey, x-client-info`. Las funciones de webhook y las internas no devuelven cabeceras CORS. Los previews de Vercel nunca se permiten en el proyecto de producción.
- *Motivo:* evita que otra web use el navegador del visitante contra nuestras funciones. CORS no es autenticación: la validación del servidor (S-01, S-60) sigue siendo la defensa real ante `curl`.
- *Verificación:* `curl -H "Origin: https://evil.example" -X OPTIONS …` → sin `Access-Control-Allow-Origin`; desde el dominio de la tienda → el origen exacto.

**S-36 · Menor · Textos de la URL.**
Los parámetros de la URL (filtros, variante, motivo de rechazo) se validan contra listas cerradas. El motivo de rechazo de `ux.md` 2.8 sale de un código conocido devuelto por `estado-pedido` y se traduce con una tabla de textos propia; nunca se pinta un texto libre de la URL. Corrige H8.

**S-37 · Menor · Enlaces externos.**
Todos los `target="_blank"` llevan `rel="noopener noreferrer"`.

---

## 4. Supabase

**S-40 · Crítico · RLS activada en todas las tablas.**
Toda tabla de `public` (y de cualquier esquema expuesto) tiene `enable row level security` y `force row level security`. Matriz mínima:

| Tabla | `anon` | `authenticated` no admin | Administrador | Edge Functions (clave secreta) |
| --- | --- | --- | --- | --- |
| `productos` | `select` donde `publicado` | igual que `anon` | todo | lectura |
| `variantes` | `select` donde `activa` y producto publicado; sin columnas internas (costo, notas) | igual que `anon` | todo | lectura y descuento de existencias |
| `zonas_envio` | `select` donde `activa` | igual que `anon` | todo | lectura |
| `pedidos` | nada | nada | `select`; `update` solo de `estado` y notas internas (S-47) | todo |
| `eventos` | nada | nada | `select` | `insert` (sin `update` ni `delete`, salvo la purga de S-52) |
| `mensajes_whatsapp`, `whatsapp_bajas` | nada | nada | `select` | todo |
| `limites_peticiones` | nada | nada | nada | todo |
| `administradores` | nada | nada | `select` de su propia fila | lectura |

Las vistas usan `security_invoker = true`. Se revocan los privilegios por defecto que no hagan falta (`revoke all on … from anon, authenticated` y se concede solo lo de la tabla).
- *Motivo:* la clave publicable está en el sitio; sin RLS, cualquiera lee y escribe todas las tablas con ella.
- *Verificación:* prueba automatizada (criterio de T09) con la clave publicable: lee el catálogo publicado, no ve productos despublicados, y recibe 0 filas o error en `pedidos`, `eventos`, `mensajes_whatsapp`, `whatsapp_bajas`, `limites_peticiones` y `administradores`; inserts y updates rechazados. Consulta `select relname from pg_class where relkind='r' and relnamespace='public'::regnamespace and not relrowsecurity` vacía. Advisor de seguridad de Supabase sin alertas.

**S-41 · Crítico · Funciones `security definer` seguras.**
Toda función `security definer` declara `set search_path = ''` (y usa nombres calificados, `public.tabla`) o `set search_path = public, pg_temp`; tiene `revoke execute … from public, anon, authenticated` y solo concede `execute` al rol que la usa. Las funciones que cambian el estado de pagos (`marcar_pedido_pagado`) solo las ejecuta `service_role`. Ninguna función expuesta por RPC acepta SQL dinámico con datos del usuario.
- *Motivo:* una función `security definer` sin `search_path` fijo puede ejecutar objetos creados por un atacante con el mismo nombre; una función en `public` sin `revoke` es invocable por cualquiera vía `/rest/v1/rpc/…`, y si es `marcar_pedido_pagado` el atacante marca sus pedidos como pagados.
- *Verificación:* consulta a `pg_proc` de las funciones con `prosecdef` y su `proconfig`; llamada RPC con la clave publicable a cada función → 401/403/404.

**S-42 · Crítico · `service_role` (clave secreta) solo en Edge Functions.**
La clave `service_role` / `sb_secret_…` solo existe como variable de entorno de las Edge Functions (Supabase la inyecta). No está en el front, en `vercel.json`, en variables de Vercel, en el repositorio ni en scripts del navegador. El front usa solo la clave publicable (`anon` / `sb_publishable_…`). Si se usan las claves nuevas de Supabase, se revoca la clave `service_role` antigua cuando deje de usarse **[VERIFICAR estado de la migración de claves]**.
- *Verificación:* búsqueda de `service_role`, `sb_secret_` y del valor JWT con `role":"service_role` en el repo, en el sitio desplegado (`wget -r` del preview) y en las variables de Vercel.

**S-43 · Importante · Las Edge Functions con clave secreta validan antes de escribir.**
Como la clave secreta salta la RLS, cada función valida su entrada con un esquema explícito y escribe solo las columnas previstas. Ninguna función pasa un objeto del cliente directamente a `insert`/`update` (asignación masiva).
- *Escenario:* `crear-pago` hace `insert(body)` y el atacante añade `"estado": "PAGADO"` o `"total": 1`.
- *Verificación:* revisión de código y prueba con campos extra en el cuerpo.

**S-44 · Crítico · Panel `/admin` con Supabase Auth y registro cerrado.**
- En Auth → Settings: **registro de usuarios nuevos desactivado** (`enable_signup = false` en `supabase/config.toml` y en el panel de cada proyecto). Los administradores se invitan desde el panel de Supabase.
- Enlace mágico con **SMTP propio** del dominio del gimnasio (el SMTP integrado es solo para pruebas y tiene límites bajos **[VERIFICAR]**), plantilla de correo en español y caducidad del enlace corta (≤ 1 hora).
- *Site URL* y *Redirect URLs* con las URL exactas de `/admin/` de cada entorno; sin comodines en producción.
- Proveedores de inicio de sesión no usados (contraseña, OAuth, teléfono) desactivados.
- *Motivo:* ver H2. Con redirecciones con comodín, un enlace mágico manipulado puede entregar el token de sesión a un dominio del atacante.
- *Verificación:* intento de `signUp` / `signInWithOtp` con un correo nuevo con `shouldCreateUser` → rechazado; revisión de la configuración de Auth en staging y producción.

**S-45 · Crítico · Lista de administradores, no «cualquier usuario autenticado».**
Tabla `administradores (user_id uuid primary key references auth.users)` y función `es_admin()` (`security definer`, `search_path` fijo, S-41) que comprueba `auth.uid()` en esa tabla. Todas las políticas de escritura y de lectura de datos personales usan `es_admin()`. Prohibido decidir el rol con `auth.jwt() -> 'user_metadata'` (el usuario puede modificarlo). Alternativa aceptable: `app_metadata`, que solo cambia la clave secreta.
- *Verificación:* prueba con un usuario autenticado que no está en `administradores`: no puede leer `pedidos` ni escribir el catálogo (criterio de T14); prueba que modifica su `user_metadata` a `{"role":"admin"}` y sigue sin acceso.

**S-46 · Importante · MFA para administradores (recomendado, y obligatorio para el titular).**
Activar MFA TOTP en Supabase Auth; el panel pide registrar el factor en el primer acceso. Si el gimnasio lo acepta, `es_admin()` exige además `auth.jwt() ->> 'aal' = 'aal2'`, de modo que una sesión obtenida solo con el enlace mágico (por ejemplo, con el correo del gimnasio comprometido) no basta.
- *Escenario:* alguien con acceso al correo del encargado (contraseña reutilizada) pide un enlace mágico y entra al panel con los datos de todos los clientes.
- *Verificación:* sesión con `aal1` → sin acceso a `pedidos` (si se adopta la regla).

**S-47 · Importante · El administrador no reescribe los importes de un pedido.**
El administrador solo puede cambiar `estado` (y entre transiciones válidas: PAGADO → EN_PREPARACION → ENVIADO/LISTO_RETIRO → ENTREGADO, o CANCELADO con reembolso), la guía y las notas internas. Las columnas de líneas, totales, datos de pago y consentimiento no son editables por el administrador (`grant update (estado, guia, notas_internas)` o trigger). Ningún rol de cliente puede pasar un pedido a PAGADO.
- *Escenario:* una sesión de administrador robada cambia el total de pedidos para encubrir un fraude o marca como PAGADO un pedido no cobrado para que se despache.
- *Verificación:* `update pedidos set total = 1` con sesión de administrador → rechazado; transición PENDIENTE_PAGO → PAGADO desde el panel → rechazada.

**S-48 · Importante · Storage de imágenes de solo lectura pública.**
Bucket `productos` público para lectura. `insert`/`update`/`delete` en `storage.objects` solo con `es_admin()`. Límite por archivo de 2 MB y tipos permitidos `image/jpeg`, `image/png`, `image/webp` (sin SVG ni HTML). Nombres de archivo generados por el panel (UUID), no los del usuario. Ningún otro bucket es público; si hay comprobantes o exportaciones, van en buckets privados.
- *Escenario:* sin restricción de tipo, un administrador comprometido sube un SVG o HTML con JavaScript al dominio de Supabase y lo usa como página de phishing «oficial» de la tienda; sin restricción de escritura, cualquiera con la clave publicable reemplaza las fotos.
- *Verificación:* subida con la clave publicable → rechazada; subida de un `.svg` o de 5 MB con sesión de administrador → rechazada.

**S-49 · Menor · Configuración del proyecto.**
Esquemas expuestos por la API: solo `public` (y `graphql_public` si se usa; si no, se desactiva GraphQL). Pool de conexiones y contraseña de la base de datos larga y guardada en el gestor de contraseñas del gimnasio. Advisor de seguridad y de rendimiento revisado antes de cada paso a producción.

---

## 5. Repositorio y secretos

**S-50 · Crítico · Ningún secreto en el repositorio.**
- `.gitignore` con `.env`, `.env.*`, `supabase/.env*`, `supabase/.temp/`, `.vercel/` y `*.local`.
- Un archivo `supabase/functions/.env.ejemplo` con los **nombres** de las variables y valores vacíos.
- Protección contra *push* de secretos y escaneo de secretos activados en GitHub; `gitleaks` (o equivalente) en CI sobre cada PR y sobre todo el historial antes del lanzamiento.
- Si un secreto llega a un commit, se **rota** de inmediato (reescribir el historial no basta: puede estar en clones y forks).
- *Verificación:* `gitleaks detect` sobre todo el historial sin hallazgos; configuración del repositorio revisada.

---

## 6. Datos personales

**S-51 · Importante · Minimización.**
Se piden solo los datos del formulario de `ux.md` 2.5 (nombre, correo, teléfono, entrega, NIT o CF, nombre de factura si no es CF, notas). No se pide CUI ni fecha de nacimiento. No se guardan datos de tarjeta (S-08). Las respuestas de los proveedores se guardan en `eventos` **recortadas** a los campos necesarios (id de evento, tipo, estado, monto, código de error), sin teléfono, correo ni nombre. Las notas del pedido tienen 300 caracteres como máximo y el panel advierte que no son para datos de salud.
- *Verificación:* revisión del esquema y de una muestra de `eventos` en staging tras un flujo completo.

**S-52 · Importante · Plazos de borrado (tarea programada).**
Tarea `pg_cron` diaria, con registro de lo que borra (conteos, sin datos):

| Dato | Plazo | Acción |
| --- | --- | --- |
| Pedidos PENDIENTE_PAGO o CANCELADO sin pago | 30 días | Borrar o anonimizar los datos personales |
| Pedidos pagados (datos fiscales) | El que fije el contador para la conservación de documentos **[VERIFICAR con el contador / Legal]** | Después, anonimizar |
| `limites_peticiones` | 48 horas | Borrar |
| Mensajes de WhatsApp (registro de envíos) | 12 meses | Borrar |
| `whatsapp_bajas` y constancias de opt-in | Mientras dure la relación y el plazo que fije Legal | Conservar como prueba |
| `token_consulta` | 30 días tras el pago | Invalidar |

`eventos` es de solo inserción para los roles de la aplicación, pero la purga la hace un rol de mantenimiento; como `eventos` no contiene datos personales (S-51), no choca con el aviso de privacidad (H7). Las solicitudes de acceso, corrección o borrado (aviso, sección 7) las atiende el administrador con un procedimiento del runbook.
- *Verificación:* ejecutar la tarea en staging con fechas simuladas.

**S-53 · Importante · Logs sin datos personales ni tokens.**
Las Edge Functions registran `pedido_id`, id de evento, tipo, duración y códigos de error. Nunca registran el cuerpo completo de peticiones o respuestas, cabeceras `Authorization`/`apikey`/firmas, el token de WhatsApp, claves, `token_consulta`, teléfonos, correos, direcciones ni IP en claro. Los errores se registran con un mensaje propio, no con el objeto de error completo de un SDK que pueda incluir la petición.
- *Escenario:* un `console.log(req.headers)` deja la clave secreta de Recurrente en los logs de Supabase, que ve cualquier miembro del proyecto.
- *Verificación:* revisión de código (`grep console.` en `supabase/functions/`) y de los logs de staging tras la suite e2e.

**S-54 · Importante · Copias de seguridad.**
Producción en un plan con copias diarias **[VERIFICAR plan y retención de Supabase]**; se valora PITR según el volumen. Una prueba de restauración en un proyecto aparte antes del lanzamiento, y luego una vez por semestre, documentada en el runbook. Las copias contienen datos personales: solo acceden los administradores de la organización. Los borrados de S-52 desaparecen de las copias cuando estas caducan; el aviso de privacidad lo menciona.
- *Verificación:* acta de la prueba de restauración.

---

## 7. Abuso

**S-60 · Crítico · Límite de peticiones por IP en las funciones públicas.**
`crear-pago` y `estado-pedido` limitan por IP con una ventana deslizante guardada en `limites_peticiones`:
- La IP se identifica con `HMAC-SHA256(ip, LIMITE_SAL)`; **la sal es obligatoria**: si `LIMITE_SAL` no está definida o tiene menos de 32 bytes, la función **no arranca o responde 500 sin procesar** (falla cerrada, nunca sin límite ni con un hash sin sal). La IP en claro no se guarda.
- La IP se toma de la cabecera que fija la plataforma **[VERIFICAR cuál es fiable en Supabase Edge Functions]**, no de un valor que el cliente pueda inyectar a la izquierda de `X-Forwarded-For`.
- Límites iniciales: `crear-pago` 5 por minuto y 20 por hora por IP; `estado-pedido` 30 por minuto por IP. Exceso → 429 con `Retry-After`.
- Tamaño de cuerpo: se rechaza con 413 todo cuerpo de más de **16 KB** (comprobando `Content-Length` y la longitud leída), y con 415 lo que no sea `application/json`. Longitudes máximas por campo (nombre 100, correo 254, dirección 200, referencias 200, notas 300, NIT 15).
- *Motivo:* sin límite, un script crea miles de pedidos y checkouts, llena la base y puede hacer que Recurrente marque la cuenta como fraudulenta. Con un hash sin sal, las ~4 mil millones de IPv4 se recuperan por fuerza bruta en minutos y la tabla deja de ser anónima.
- *Verificación:* 6 llamadas en un minuto → la sexta da 429; función desplegada sin `LIMITE_SAL` → no procesa; cuerpo de 17 KB → 413; la tabla no contiene IP en claro.

**S-61 · Importante · Captcha si hace falta.**
No se activa en el lanzamiento. Se activa (Cloudflare Turnstile o hCaptcha, verificado en el servidor dentro de `crear-pago`) si aparece cualquiera de estas señales: más de 20 pedidos pendientes por hora sin pago durante 2 horas, rechazos de tarjeta en ráfaga (prueba de tarjetas robadas) o un aviso de Recurrente. Activarlo exige ampliar la CSP con los orígenes exactos del proveedor (S-30), actualizar el aviso de privacidad y que Seguridad lo revise. El código queda preparado para activarlo con una variable.
- *Escenario:* un grupo usa el checkout de la tienda para probar tarjetas robadas: cada intento crea un pedido y un checkout; Recurrente puede retener los fondos o cerrar la cuenta del gimnasio.

**S-62 · Importante · Protección contra la creación masiva de pedidos pendientes.**
- Sin reserva de existencias en el pendiente (S-05), para que los pedidos falsos no dejen el catálogo «agotado».
- Como máximo **3 pedidos PENDIENTE_PAGO a la vez por teléfono o por correo**; el cuarto reutiliza o reemplaza el más reciente.
- **Clave de idempotencia** generada por el front al llegar a revisión: un doble clic o un reintento devuelve el mismo pedido y el mismo checkout, sin crear otro.
- Tope global: si hay más de **200** pedidos pendientes en la última hora, `crear-pago` responde 503, avisa a Desarrollo y al gimnasio, y se activa S-61.
- Expiración a los 60 min con conciliación previa (S-06).
- *Verificación:* doble envío con la misma clave → un solo pedido; cuarto pedido con el mismo teléfono → no crea un quinto pendiente; simulación del tope global en staging.

---

## 8. Cuentas y accesos

**S-70 · Importante · Cuentas a nombre del gimnasio, con segundo administrador.**
Meta Business (portafolio, WABA, app, número), Recurrente, dominio y DNS, Supabase (organización) y Vercel (equipo) se abren a nombre del gimnasio o se transfieren a él antes del traspaso (`cronograma-y-flujo.md` 6.1). Cada una tiene **dos administradores del gimnasio** (titular y una segunda persona de confianza) y **2FA obligatorio** para todos sus miembros. El correo de recuperación es uno del dominio del gimnasio, no el personal de un empleado ni uno de Koda.
- *Escenario:* la única persona con acceso a Meta o a Recurrente se va, pierde su teléfono o es víctima de phishing, y la tienda queda sin cobrar o sin mensajes durante semanas.

**S-71 · Importante · Koda como colaborador, con el mínimo de permisos.**
Koda entra como socio en Meta (con acceso a la app y a la WABA, no al portafolio entero), como desarrollador en Recurrente para el sandbox, como miembro (no propietario) en Supabase y Vercel **[VERIFICAR qué rol puede ver o cambiar secretos en cada plataforma]**, y como administrador del repositorio solo mientras el contrato lo diga. En el traspaso se hace el inventario de accesos y Koda baja al nivel del contrato de mantenimiento (`cronograma-y-flujo.md` 6.3). Ningún acceso se comparte entre personas: cada uno tiene su usuario.

**S-72 · Crítico · Entrega de secretos: nunca por chat ni por correo.**
- Los secretos de producción (claves de Recurrente, secreto del webhook, token de WhatsApp, App Secret, verify token, `LIMITE_SAL`, `WHATSAPP_INTERNO_SECRET`) los **genera o copia una persona autorizada del gimnasio y los pega directamente** en Supabase → Edge Functions → Secrets, en una sesión acompañada por Desarrollo. Koda no los recibe ni los guarda.
- Los secretos generados por nosotros (`LIMITE_SAL`, verify token, secreto interno) se generan con `openssl rand -base64 48` en la misma sesión y no se guardan fuera de Supabase.
- Las credenciales de sandbox que necesite Desarrollo se comparten solo por el gestor de contraseñas del equipo (bóveda compartida con permisos por persona), nunca por WhatsApp, Slack, correo, Trello, documentos o capturas de pantalla.
- Si un secreto se envía por un canal no permitido, se trata como filtrado: se rota (S-24, S-50).
- El registro de decisiones anota quién cargó cada secreto y cuándo, sin el valor.
- *Verificación:* acta de la sesión de carga; `supabase secrets list` muestra los nombres esperados en cada entorno.

---

## 9. Lista de comprobación previa al lanzamiento

Seguridad la marca en T21; T27 no empieza con un punto crítico abierto.

**Pagos**
- [ ] S-01/S-34: el precio alterado en `localStorage` y en la petición se ignora; el checkout muestra el monto del servidor.
- [ ] S-02: cantidades inválidas y variantes agotadas rechazadas.
- [ ] S-03: abrir la página de éxito sin pagar no cambia el estado; monto distinto en el webhook → `REVISION`.
- [ ] S-04: firma inválida → 401; marca de tiempo vieja → 400; evento repetido en paralelo → un solo efecto.
- [ ] S-05: concurrencia por la última unidad sin existencias negativas.
- [ ] S-06: pago con el webhook desactivado → PAGADO por conciliación; pago tardío tras la expiración no se pierde.
- [ ] S-07: `estado-pedido` no responde a números de pedido ni a tokens inventados y no devuelve teléfono ni dirección.
- [ ] S-08/S-09: sin campos de tarjeta ni scripts de Recurrente; claves de producción solo en el proyecto de producción.
- [ ] Pago real de bajo monto cobrado y reembolsado (T27) con el webhook de producción verificado.

**WhatsApp**
- [ ] S-20: webhook de Meta sin firma → 401; verify token incorrecto → 403.
- [ ] S-21: `whatsapp-notificar` inaccesible desde fuera y sin aceptar teléfonos.
- [ ] S-22/S-23: solo `+502` válidos; sin opt-in no hay plantilla; «BAJA» funciona y se respeta.
- [ ] S-24: usuario del sistema con rol Empleado, solo la WABA y la app, permisos mínimos; fecha de la próxima rotación anotada.
- [ ] S-25: reintentos solo en errores transitorios; cortacircuitos probado.

**Frontend**
- [ ] S-30: cabeceras de seguridad presentes en todas las rutas del dominio de producción; CSP sin `unsafe-inline`, sin `unsafe-eval`, sin comodines; ninguna violación CSP en la suite e2e.
- [ ] S-31: ningún script ni `import` externo.
- [ ] S-32: búsqueda de `innerHTML` y similares sin resultados con datos; prueba con un nombre de producto con HTML.
- [ ] S-33: carrito corrupto no rompe el sitio.
- [ ] S-35: CORS solo para los orígenes de la tienda; previews no permitidos en producción.

**Supabase**
- [ ] S-40: prueba con la clave publicable sobre todas las tablas; advisor de seguridad sin alertas.
- [ ] S-41: todas las `security definer` con `search_path` fijo y `execute` revocado.
- [ ] S-42: la clave secreta no aparece en el repo, el sitio ni Vercel.
- [ ] S-44/S-45: registro desactivado, redirecciones exactas, SMTP propio; usuario no administrador sin acceso.
- [ ] S-46: MFA activado para el titular (y para todos los administradores si se acepta).
- [ ] S-47: el administrador no cambia importes ni marca PAGADO.
- [ ] S-48: bucket con escritura solo de administrador, tipos y tamaño limitados.

**Datos, abuso y accesos**
- [ ] S-50: `gitleaks` sobre todo el historial sin hallazgos; protección de *push* activada.
- [ ] S-51/S-53: `eventos` y logs de staging sin datos personales ni secretos.
- [ ] S-52: tarea de borrado probada.
- [ ] S-54: restauración de copia probada.
- [ ] S-60: 429 al exceder el límite; 413 con cuerpos grandes; función sin sal no procesa.
- [ ] S-62: idempotencia del checkout y tope de pendientes probados.
- [ ] S-70/S-71: inventario de accesos con dos administradores del gimnasio y 2FA en todas las cuentas.
- [ ] S-72: acta de la sesión de carga de secretos de producción.
- [ ] El aviso de privacidad coincide con lo implementado (datos, plazos, proveedores, almacenamiento local) y Legal lo aprobó (T20).
- [ ] El runbook (T24) incluye: rotación de cada secreto, qué hacer si falla el webhook, cómo responder a una solicitud de borrado y a qué número/correo avisar ante un incidente.
