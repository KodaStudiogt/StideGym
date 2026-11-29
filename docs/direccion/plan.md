# Plan del proyecto: tienda en línea del gimnasio

Dirección de proyectos de Koda Studio · 2026-11-29 · Estado: propuesta (pendiente de aprobación del cliente y de Koda).

Documentos relacionados, que preparan otros agentes en paralelo y que este plan no repite:

| Documento | Agente | Qué decide |
| --- | --- | --- |
| `docs/marketing/productos-actuales.md` | (transcripción del cliente) | Los 16 productos de la tienda Wix |
| `docs/marketing/catalogo-propuesto.md` | estratega-marketing | Qué productos entran: los del gimnasio y los más vendidos del mercado |
| `docs/finanzas/pasarela-y-cotizacion.md` | analista-finanzas | Cotización, comisiones de la pasarela y de Meta, costos mensuales |
| `docs/legal/` | asesor-legal | Contrato, NDA, términos, privacidad, devoluciones, productos regulados |
| `docs/operaciones/cronograma-y-flujo.md` | coordinador-operaciones | Cronograma, proveedores (pasarela, envíos, Meta) y proceso de pedido |
| `docs/diseno/ux.md` | disenador-ui | Flujos, maquetas y tokens |

---

## 1. Objetivo y alcance

**Objetivo:** que el gimnasio venda en línea sus proteínas, suplementos y accesorios, con carrito, pago con tarjeta en una pasarela que opere en Guatemala (en quetzales) y avisos automáticos por WhatsApp, y que deje de depender de Wix.

### Entra en la versión 1

- Catálogo público con categorías (proteína, creatina, pre-entreno, quemadores, vitaminas y minerales, salud digestiva, accesorios), filtros y búsqueda simple. Incluye los productos del gimnasio y los más vendidos del mercado que apruebe el cliente (`catalogo-propuesto.md`).
- Ficha de producto con variantes (sabor y tamaño), precio en Q con IVA incluido, existencias y etiquetas («Nuevo», «Más vendido», «Agotado»).
- Carrito en el navegador, sin cuentas de usuario.
- Pago en el checkout alojado de la pasarela (los datos de tarjeta nunca pasan por nuestro sitio), con páginas de pago exitoso y de pago cancelado.
- Entrega a domicilio con tarifa fija por zona y recogida en el gimnasio. Las zonas y tarifas las define Operaciones.
- Botón de WhatsApp Business (enlace `wa.me` con un mensaje ya escrito según la página) para hacer consultas.
- WhatsApp Cloud API: al confirmarse el pago se envía una plantilla aprobada al cliente (solo si dio su consentimiento) y un aviso al gimnasio con el detalle del pedido.
- Panel de administración con inicio de sesión: productos, variantes, precios, existencias, fotos, publicar o despublicar, y lista de pedidos con cambio de estado (pagado, preparando, enviado, entregado).
- Páginas legales: términos, privacidad, cambios y devoluciones, y aviso sobre suplementos.
- SEO básico: metadatos, Open Graph, datos estructurados `Product` y sitemap.
- Migrar el dominio desde Wix y redirigir las URL viejas de producto.

### No entra en la versión 1 (queda para una versión 2)

- Cuentas de cliente, historial de compras y lista de deseos.
- Cupones, membresías o suscripciones recurrentes, puntos y programas de lealtad.
- Chatbot o respuestas automáticas a lo que el cliente escriba por WhatsApp. Las consultas las atiende una persona desde WhatsApp Business.
- Sincronización con el catálogo de Meta, Instagram Shopping o Google Merchant.
- Cálculo de envío en tiempo real con la API de una mensajería, y seguimiento de guías.
- Integración con el inventario o el punto de venta del gimnasio. En la v1 las existencias se ajustan en el panel.
- Emisión automática de factura FEL desde la tienda. En la v1 el gimnasio factura con su certificador actual; la integración se evalúa cuando Finanzas y Legal lo confirmen (ver bloqueos).
- Reseñas, blog y varias monedas.

---

## 2. Departamentos

Intervienen los seis.

| Departamento | Por qué interviene |
| --- | --- |
| Desarrollo | Construye el sitio estático, la base de datos y las Edge Functions de pago y de WhatsApp. Además prueba, asegura y despliega. |
| Diseño | Se encarga de la experiencia de compra en móvil (carrito y checkout) y de adaptar la marca del gimnasio, que hoy solo existe en Wix y en las fotos de Beyond. |
| Marketing | Decide qué productos del mercado se suman al catálogo, escribe las fichas y el SEO, y lanza la tienda. |
| Finanzas | Compara las comisiones de las pasarelas y el costo por mensaje de Meta, prepara la cotización y comprueba que el monto cobrado coincide con el pedido. |
| Operaciones | Coordina a los proveedores externos (pasarela, Meta, mensajería y dominio en Wix) y el proceso diario de preparar y entregar pedidos. |
| Legal | Los suplementos son productos regulados (registro sanitario, caso «Precursor»). Además hay que tratar datos personales y pagos, y el consentimiento para WhatsApp, y redactar contrato y NDA. |

Dirección de proyectos (este plan) hace el seguimiento. No cuenta como departamento ni tiene tareas de producción.

---

## 3. Arquitectura a alto nivel

```
Navegador (sitio estático en Vercel: HTML + CSS + ES modules, sin build)
  │  lee el catálogo publicado (Supabase, clave pública + RLS de solo lectura)
  │  carrito en localStorage: [{ variante_id, cantidad }]
  │
  ├─► Edge Function  crear-pago ──────► Pasarela (checkout alojado)
  │     recalcula precios y existencias,          │
  │     crea el pedido «pendiente»,               │ el cliente paga en la pasarela
  │     devuelve la URL del checkout ◄────────────┘
  │
  │                  Pasarela ──► Edge Function  webhook-pago
  │                                 verifica la firma, idempotente,
  │                                 marca el pedido «pagado», descuenta existencias,
  │                                 registra el evento
  │                                        │
  │                                        ▼
  │                               Edge Function  whatsapp-notificar ──► WhatsApp Cloud API (Meta)
  │                                 plantilla aprobada al cliente          · confirmación al cliente
  │                                 aviso al número del gimnasio           · aviso al gimnasio
  │
  └─► /admin (mismo sitio) ── Supabase Auth + RLS de administrador ──► catálogo, fotos (Storage), pedidos
```

### Componentes

- **Sitio estático en Vercel.** Sigue el estándar de Koda: HTML, CSS por capas y ES modules sin build, con los colores como tokens en `css/base/tokens.css`, los `data-js` centralizados en un archivo de selectores y una CSP en `vercel.json` sin estilos ni scripts en línea. La CSP solo permite `connect-src` hacia Supabase y redirige a la pasarela con una navegación normal, no con un iframe ni con un script de la pasarela.
- **Supabase (Postgres)**, con estas tablas:
  - `productos`: nombre, marca, categoría, descripción, slug, fotos, etiquetas y publicado sí o no.
  - `variantes`: producto, sabor, tamaño, SKU, precio en centavos de quetzal, existencias y activa sí o no.
  - `pedidos`: datos del cliente, entrega (zona o recogida), líneas con precio congelado (`jsonb` con variante, nombre, precio unitario y cantidad), subtotal, envío, total, estado, referencia de la pasarela y consentimiento para WhatsApp con fecha.
  - `eventos`: bitácora sin cambios posteriores (webhooks recibidos, cambios de estado, mensajes de WhatsApp enviados o fallidos, con la respuesta del proveedor). Sirve para la idempotencia y para auditar.
  - RLS: el público solo lee los productos publicados y las variantes activas. Nadie sin sesión lee ni escribe `pedidos` ni `eventos`. Solo un administrador autenticado modifica el catálogo y los estados.
- **Edge Functions:**
  - `crear-pago`: es pública, limita la frecuencia de llamadas y valida la entrada.
  - `webhook-pago`: la llama solo la pasarela y verifica su firma.
  - `whatsapp-notificar`: es interna y la invoca `webhook-pago`.

  Los secretos de la pasarela, de Meta y la `service_role` viven solo como secretos de Supabase.
- **Catálogo administrable.** El panel `/admin` forma parte del mismo sitio. El gimnasio entra con un enlace mágico (Supabase Auth) y la RLS con rol de administrador protege los datos. Las fotos se guardan en un bucket de Storage.

### Por qué el carrito vive en el navegador y el precio se recalcula en el servidor

- **El carrito en el navegador** (`localStorage`) no necesita cuentas, ni sesiones, ni escrituras en la base de datos mientras el cliente solo mira. Funciona igual en un sitio estático, sobrevive a que el cliente cierre la pestaña y no genera pedidos basura. El carrito guarda solo `variante_id` y `cantidad`. El precio que se muestra es orientativo.
- **El precio se recalcula en el servidor** porque todo lo que llega del navegador se puede manipular: cualquiera puede editar `localStorage` o la petición y mandar «Q 1.00». `crear-pago` ignora cualquier precio que venga del cliente. Lee de `variantes` el precio vigente y las existencias, rechaza las variantes inactivas o agotadas, suma el envío según la zona, guarda el pedido con ese precio congelado y crea el checkout en la pasarela por ese monto exacto. Así también se cubre el caso de un precio que cambió mientras el producto estaba en el carrito: el cliente ve el total correcto antes de pagar.
- **El pago se confirma solo por el webhook firmado**, no por la página de «pago exitoso», que cualquiera puede abrir. La página de éxito solo consulta el estado del pedido. El webhook es idempotente: si la misma notificación llega dos veces, ni se descuentan existencias de más ni se envían dos WhatsApp.

---

## 4. Tareas en orden de ejecución

Las tareas T01 a T05 ya están en curso en paralelo. Ningún agente tiene más de 3 tareas activas a la vez: Backend acumula 5 tareas, pero en secuencia (T09; luego T12 y T14 a la vez; luego T15; luego T18).

| # | Tarea | Agente | Depende de | Criterio de aceptación |
| --- | --- | --- | --- | --- |
| T01 | Catálogo propuesto: productos del gimnasio y más vendidos del mercado, con categorías, variantes y precio de referencia | estratega-marketing | — (en curso) | `docs/marketing/catalogo-propuesto.md` con una lista cerrada para la v1, marcando qué productos tienen proveedor confirmado por el gimnasio |
| T02 | Cotización del proyecto y comparación de costos: comisiones de las pasarelas en Guatemala, Meta por conversación, Supabase, Vercel y dominio | analista-finanzas | — (en curso) | `docs/finanzas/pasarela-y-cotizacion.md` con la cotización y el costo mensual estimado con 50, 200 y 500 pedidos al mes |
| T03 | Contrato, NDA, términos, privacidad, devoluciones, aviso de suplementos y revisión de productos regulados («Precursor», registros sanitarios) | asesor-legal | — (en curso) | En `docs/legal/` están los borradores y un dictamen por producto dudoso (se puede vender o no) |
| T04 | Cronograma, elección de proveedores (pasarela, mensajería, Meta), zonas y tarifas de envío, y proceso de pedido | coordinador-operaciones | — (en curso) | `docs/operaciones/cronograma-y-flujo.md` con el cronograma, la pasarela recomendada y la tabla de zonas y tarifas |
| T05 | Flujos y maquetas: inicio, catálogo, ficha, carrito, datos de entrega, éxito o cancelado, y panel `/admin` | disenador-ui | — (en curso) | `docs/diseno/ux.md` con maquetas móvil y escritorio y tokens con contraste AA verificado |
| T06 | Kit de marca de la tienda: logotipo en SVG, paleta, guía de fotos de producto e imagen Open Graph | disenador-marca | T05, archivos del logo del cliente | Hay archivos en `assets/marca/` y una guía de una página. Los tokens de color son coherentes con `ux.md` |
| T07 | Crear el repositorio `KodaStudiogt/tienda-gimnasio`, las ramas, el proyecto en Vercel con previews y Supabase de pruebas y de producción | devops-despliegue | Aprobación de Koda para crear el repositorio | Un PR genera un preview y `main` despliega a staging. Los dos proyectos de Supabase existen |
| T08 | Requisitos de seguridad: CSP, gestión de secretos, matriz de RLS, verificación de firmas, validación de entradas y límite de frecuencia | seguridad | Este plan, T07 | `docs/desarrollo/seguridad.md` con una lista de requisitos que se pueda verificar uno por uno |
| T09 | Migraciones: `productos`, `variantes`, `pedidos`, `eventos`, con sus RLS e índices | desarrollador-backend | T01, T07, T08 | Las migraciones se aplican desde cero. Una prueba demuestra que la clave pública lee el catálogo publicado y no puede leer `pedidos` ni `eventos` |
| T10 | Textos de las fichas y categorías, metadatos, Open Graph y datos estructurados `Product` | contenido-seo | T01, T03 | Existe un archivo semilla (CSV o JSON) con los textos de todos los productos de la v1, sin afirmaciones de salud que Legal haya vetado |
| T11 | Maquetar el sitio público: inicio, catálogo con filtros, ficha con variantes, carrito en `localStorage` y botón de WhatsApp | desarrollador-frontend | T05, T06, T09 | Las páginas leen el catálogo de staging, el carrito sobrevive a una recarga y no hay estilos ni scripts en línea |
| T12 | Edge Function `crear-pago`: valida la entrada, recalcula precio, existencias y envío, crea el pedido pendiente y el checkout en la pasarela | desarrollador-backend | T09, pasarela elegida (T04) con credenciales de sandbox | Si se manda un precio alterado, se ignora. Si la variante está agotada, devuelve 409. Devuelve una URL de checkout de sandbox por el monto del servidor |
| T13 | Textos de las plantillas de WhatsApp (confirmación al cliente y aviso al gimnasio), texto del consentimiento y mensajes del botón `wa.me` | contenido-seo | T03 | Las plantillas cumplen la categoría «utilidad» de Meta y quedan enviadas a aprobación |
| T14 | Auth de administrador, RLS de administrador, bucket de fotos y carga inicial del catálogo | desarrollador-backend | T09, T10 | El administrador entra con un enlace mágico y la carga inicial está en staging. Un usuario que no es administrador no puede escribir |
| T15 | Edge Function `webhook-pago`: firma, idempotencia, pedido pagado, descuento de existencias y registro en `eventos` | desarrollador-backend | T12 | Una firma inválida devuelve 401. Si el mismo evento se repite, se procesa una sola vez. Las existencias bajan una sola vez |
| T16 | Integrar el checkout en el front: datos de entrega, consentimiento para WhatsApp, redirección a la pasarela, y páginas de éxito y cancelado que consultan el estado | desarrollador-frontend | T11, T12 | Un pago completo en sandbox termina en la página de éxito con el pedido «pagado», que confirma el webhook y no la URL de retorno |
| T17 | Panel `/admin`: productos, variantes, precios, existencias, fotos, publicación y lista de pedidos con cambio de estado | desarrollador-frontend | T05, T14 | El gimnasio puede crear un producto con dos variantes y foto y marcar un pedido como enviado sin ayuda |
| T18 | Edge Function `whatsapp-notificar`: plantilla al cliente si dio su consentimiento, aviso al gimnasio, reintento y registro en `eventos` | desarrollador-backend | T15, T13 con plantillas aprobadas, número de Meta verificado | En sandbox, un pago genera los dos mensajes. Si Meta falla, queda un evento de error y el pedido sigue pagado |
| T19 | Revisión visual de la implementación frente a las maquetas | disenador-ui | T11, T16, T17 | Hay una lista de diferencias y todas quedaron cerradas o aceptadas |
| T20 | Publicar las páginas legales y comprobar el consentimiento y los avisos en el checkout | asesor-legal | T03, T16 | Términos, privacidad, devoluciones y aviso de suplementos están enlazados en el pie y en el checkout, y Legal da su visto bueno |
| T21 | Auditoría de seguridad: CSP, secretos fuera del repositorio, RLS, firmas, intento de manipular el precio y límite de frecuencia | seguridad | T08, T15, T16, T17, T18 | Todos los puntos de `docs/desarrollo/seguridad.md` están verificados y no queda ningún hallazgo alto abierto |
| T22 | Pruebas e2e con Playwright en sandbox: carrito, pago, webhook, WhatsApp de prueba y panel. Además responsive, teclado, lectores de pantalla y contraste AA | qa-accesibilidad | T16, T17, T18 | La suite pasa en CI sobre el preview, sin errores de accesibilidad críticos ni graves (axe) |
| T23 | Conciliación: pedido, cobro en la pasarela, comisión y depósito neto en un pago de prueba. Validar los precios finales con IVA y el costo real de Meta | analista-finanzas | T22 | El monto del pedido, el de la pasarela y el depósito esperado coinciden, y la diferencia con la cotización queda documentada |
| T24 | README, runbook (agregar producto, qué hacer si falla el webhook o WhatsApp, rotación de secretos), changelog y `graphify update` | documentacion | T17, T18 | El README permite levantar el proyecto desde cero y el runbook está probado por QA |
| T25 | Capacitar al gimnasio (panel y proceso de pedidos), redirecciones desde Wix y plan de entrega | coordinador-operaciones | T17, T24 | Hay un acta de capacitación firmada y la tabla de redirecciones de las URL de Wix está lista |
| T26 | Plan de lanzamiento: anuncio en redes, UTMs, métricas (conversión y ticket medio) y campaña de apertura | estratega-marketing | T01, T22 | El calendario de lanzamiento está aprobado por el cliente y las UTMs y la analítica funcionan en el preview |
| T27 | Paso a producción: dominio, variables de producción, pasarela y Meta en modo real, redirecciones y checklist de publicación | devops-despliegue | T20, T21, T22, T23, T25 | El sitio responde en el dominio con HTTPS, se hace un pago real de bajo monto que después se reembolsa y la lista de verificación queda completa |

---

## 5. Bloqueos

### Dependen del cliente (el gimnasio)

1. **Cuenta en la pasarela de pago.** La afiliación exige NIT, patente de comercio, RTU, cuenta bancaria monetaria en quetzales y DPI del representante legal. Sin credenciales de sandbox no puede empezar T12, y sin la aprobación de la cuenta no hay paso a producción. Es la ruta crítica: la aprobación puede tardar semanas.
2. **Meta Business verificado y número para la WhatsApp Cloud API.** El negocio tiene que estar verificado en Meta y el número dedicado no puede estar en uso en la app de WhatsApp, o hay que habilitar la coexistencia con WhatsApp Business. Además falta el número donde el gimnasio recibirá los avisos y la aprobación de las plantillas (T13). Bloquea T18.
3. **Datos del catálogo:** precios de los productos agotados, de «Precursor» y de los marcados con «(verificar)», sabores y tamaños, existencias reales y fotos originales. También qué productos agotados se reponen o se retiran.
4. **Proveedor de los más vendidos del mercado.** Solo se pueden publicar los productos que el gimnasio pueda conseguir de verdad, con precio y existencias. Bloquea el cierre de T01.
5. **Registros sanitarios y caso «Precursor».** Hacen falta los documentos de cada suplemento para el dictamen de Legal (T03). Si un producto no se puede vender legalmente, no entra en el catálogo.
6. **Entrega:** zonas, tarifas, mensajería o reparto propio, horario de recogida en el gimnasio y política de cambios y devoluciones.
7. **Facturación FEL:** quién factura, con qué certificador y si basta con facturar a mano después de cada venta en la v1.
8. **Dominio y Wix:** quién tiene el dominio. Si está registrado en Wix, hay que transferirlo, y eso puede tardar entre 5 y 7 días y requiere desbloquearlo. Además faltan los archivos originales del logotipo.
9. **Aprobación de la cotización y firma del contrato y el NDA** (T02 y T03).

### Dependen de Koda

1. **Crear el repositorio** `KodaStudiogt/tienda-gimnasio` (T07). Hoy no existe y bloquea todo el desarrollo.
2. **Decidir quién es dueño de las cuentas** de Vercel, Supabase, la pasarela y Meta: el cliente con Koda como colaborador (es lo recomendado, para que el cliente pueda irse) o Koda revendiendo el servicio. Afecta a T02 y T07.
3. **Elegir la pasarela junto con el cliente**, a partir de T02 y T04. Requisitos: checkout alojado, webhooks firmados, quetzales y sandbox.
4. **Registrar el proyecto en la oficina** (`oficina/datos/proyectos.js`), que le toca al coordinador.
5. **Decidir si FEL y el cálculo de envío en tiempo real** se quedan fuera de la v1 tal como se propone aquí.
