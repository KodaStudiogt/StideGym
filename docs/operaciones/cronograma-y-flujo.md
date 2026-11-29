# Operaciones: tienda en línea del gimnasio

**Responsable:** Operaciones (Koda Studio) | **Constancia:** Documentación | **Última revisión:** 2026-11-29 | **Revisión:** semanal mientras dure el proyecto

> Documento de proceso y calendario. Aquí no hay credenciales ni claves, y no debe haberlas nunca. Donde dice **[VERIFICAR]**, el dato depende de una política de un tercero (Meta, pasarela, SAT, MSPAS) que puede cambiar. Hay que confirmarlo con la fuente oficial antes de comprometerlo con el cliente.

## 0. Contexto y supuestos

- **Producto:** tienda en línea de un gimnasio en Guatemala (proteínas, suplementos, accesorios) con carrito, pago con tarjeta mediante pasarela, botón de WhatsApp Business para consultas y confirmación automática de pedidos con la WhatsApp Cloud API de Meta.
- **Stack:** sitio estático en Vercel. Supabase para la base de pedidos y para las Edge Functions que reciben los webhooks de la pasarela y de WhatsApp. Repositorio nuevo en la organización de GitHub `KodaStudiogt`, que crea una persona con permisos de administración.
- **Departamentos de Koda:** Desarrollo (DEV), Diseño (DIS), Marketing (MKT), Finanzas (FIN), Operaciones (OPS), Legal (LEG) y Documentación (DOC).
- **Roles del gimnasio (por confirmar los nombres en el arranque):**
  - **Titular:** representante legal o dueño. Firma contratos y es el único que puede verificar el negocio.
  - **Encargado de tienda:** prepara y entrega pedidos y atiende WhatsApp.
  - **Contador:** NIT, régimen fiscal y facturación FEL.
- **Principio de propiedad:** todas las cuentas que generan obligaciones o que identifican al negocio (Meta Business, pasarela, dominio, facturación de WhatsApp) se abren **a nombre del gimnasio**. Koda recibe acceso delegado (rol de socio o de usuario) y no recibe contraseñas.
- **Duraciones:** en días hábiles (DH), lunes a viernes, sin feriados. Si el proyecto arranca en diciembre de 2026, hay que descontar el 24 y el 31 de diciembre (medio día, según la costumbre local), el 25 de diciembre y el 1 de enero. Además, la disponibilidad del gimnasio y de los proveedores suele bajar en esas fechas.

---

## 1. Cronograma por fases

Se cuenta en días relativos (D1 = día del arranque). Las fechas reales se fijan cuando el gimnasio firme y nombre a sus responsables.

### Resumen

| Fase | Días | Duración (DH) | Hito de salida | Aprueba |
|---|---|---|---|---|
| F0 Arranque | D1–D2 | 2 | Repositorio creado, responsables nombrados, solicitudes a terceros iniciadas | OPS + Titular |
| F1 Descubrimiento | D3–D7 | 5 | Catálogo inicial, reglas de envío y retiro, pasarela elegida, decisión sobre el número de WhatsApp | Titular |
| F2 Diseño | D6–D13 | 8 (se solapa 2 con F1) | Diseño de las pantallas clave aprobado (inicio, catálogo, ficha, carrito, checkout, confirmación) | Titular |
| F3 Desarrollo | D12–D25 | 14 (se solapa 2 con F2) | Tienda funcionando en *preview* con pago simulado | DEV lead |
| F4 Integraciones | D18–D29 | 12 (en paralelo con F3) | Pago en *sandbox* y WhatsApp (plantillas aprobadas) funcionando de punta a punta | DEV lead + OPS |
| F5 Pruebas | D28–D33 | 6 | Acta de pruebas aprobada; pedido real de prueba cobrado y reembolsado | Titular + OPS |
| F6 Lanzamiento | D34–D35 | 2 | Dominio en producción, claves de producción cargadas, primer pedido real | Titular |
| Acompañamiento | D36–D45 | 10 | Traspaso firmado (sección 6) | Titular + OPS |

**Total hasta el lanzamiento: unos 35 DH (7 semanas), más 2 semanas de acompañamiento.** Esta duración **solo se cumple si la verificación del negocio en Meta y el alta comercial en la pasarela se piden en F0**. Ambos trámites son lentos y externos, y forman la ruta crítica real del proyecto.

### Ruta crítica (lo que no se puede comprimir)

```
F0 Titular pide el alta en la pasarela (revisión KYC del banco o procesador: de 1 a 3 semanas) [VERIFICAR con el proveedor]
   └─> F4 claves de sandbox ──> F5 claves de producción ──> F6 lanzamiento

F0 Titular crea el portafolio en Meta Business y envía la verificación (de días a semanas) [VERIFICAR]
   └─> F4 número registrado + plantillas aprobadas + token permanente ──> F5 prueba real ──> F6

F1 Catálogo con precios y fotos ──> F2 diseño de catálogo y ficha ──> F3 carga de productos
```

### Detalle por fase

#### F0 Arranque (2 DH)
| Tarea | Responsable | Depende de |
|---|---|---|
| Reunión de arranque. Nombrar al titular, al encargado de tienda y al contador. Acordar el canal de comunicación | OPS | Contrato firmado |
| Crear el repositorio en `KodaStudiogt` y dar acceso al equipo | **Persona con rol de administración en la organización de GitHub** (no lo hace un agente) | — |
| Crear los proyectos de Vercel y Supabase (staging y producción) y decidir de quién son las cuentas (sección 6) | DEV + FIN | Decisión de propiedad |
| Enviar al gimnasio la lista de accesos y datos (sección 2) | OPS | — |
| **El titular inicia el alta en la pasarela** | Titular (FIN de Koda acompaña) | Pasarela preseleccionada (ver F1) |
| **El titular crea o confirma el portafolio de Meta Business y envía la verificación** | Titular (OPS acompaña) | Documentos legales a mano |
| DOC abre el registro de decisiones del proyecto | DOC | — |

#### F1 Descubrimiento (5 DH)
| Tarea | Responsable | Depende de |
|---|---|---|
| Inventario de productos: nombre, variante (sabor o talla), precio en GTQ, existencias, fotos | Encargado de tienda → OPS consolida | Gimnasio entrega datos |
| Reglas de envío: zonas, tarifas, courier, plazos, retiro en el gimnasio, horario | Titular + OPS | — |
| Comparar pasarelas y preparar la decisión (sección 6.2) | FIN + DEV | — |
| Revisión regulatoria de la venta de suplementos (registro sanitario, etiquetado, advertencias) **[VERIFICAR con LEG]** | LEG | Lista de productos |
| Decisión sobre el número de WhatsApp: número dedicado, migración o coexistencia (sección 3.4) | Titular, con la recomendación de OPS y DEV | — |
| Mensajes y tono: textos de las plantillas, de la confirmación y de la página de gracias | MKT | Reglas de envío |
| Modelo de datos de pedidos y estados (sección 4) | DEV + OPS | Reglas de envío |

#### F2 Diseño (8 DH)
| Tarea | Responsable | Depende de |
|---|---|---|
| Sistema visual a partir del logotipo y la marca del gimnasio | DIS | Logotipo en vector (sección 2) |
| Pantallas: inicio, catálogo, ficha, carrito, checkout, confirmación, error de pago, páginas legales | DIS | Catálogo (F1) y reglas de envío (F1) |
| Textos de la interfaz y de las fichas de producto | MKT | Catálogo |
| Textos legales: términos, privacidad, envíos y devoluciones, consentimiento para recibir WhatsApp | LEG | Reglas de envío y datos fiscales |
| Aprobación del diseño por parte del titular (máximo 2 rondas) | Titular | Pantallas |

#### F3 Desarrollo (14 DH)
| Tarea | Responsable | Depende de |
|---|---|---|
| Maquetación estática y catálogo cargado desde Supabase | DEV | Diseño aprobado |
| Carrito en el cliente. **El precio se recalcula siempre en el servidor** (Edge Function) a partir de la tabla de productos | DEV | Modelo de datos |
| Esquema de Supabase: productos, pedidos, líneas, eventos de pago, mensajes enviados, con RLS | DEV | Modelo de datos |
| Botón de WhatsApp para consultas (enlace `wa.me` al número de atención) | DEV | Número de atención decidido |
| Panel mínimo para el gimnasio: lista de pedidos y cambio de estado | DEV | Estados definidos |
| Carga de productos y fotos | DEV + Encargado de tienda | Catálogo completo |

#### F4 Integraciones (12 DH, en paralelo con F3)
| Tarea | Responsable | Depende de |
|---|---|---|
| Pasarela en *sandbox*: creación del cobro, redirección y webhook firmado | DEV | **Claves de sandbox de la pasarela (las da el titular)** |
| Alta de la app en Meta for Developers y del número en la WhatsApp Business Platform (sección 3) | Titular + DEV | **Portafolio de Meta y número decididos** |
| Envío y aprobación de las plantillas | MKT redacta, Titular o DEV envía | App y WABA creadas |
| Webhook de WhatsApp: estados de entrega y mensajes entrantes | DEV | App creada |
| Token permanente de usuario del sistema cargado como *secret* en Supabase | **Titular o administrador del portafolio** | Usuario del sistema creado |
| Método de pago para la facturación de WhatsApp en el WhatsApp Manager | **Titular** (tarjeta del gimnasio) | WABA creada |

#### F5 Pruebas (6 DH)
| Tarea | Responsable | Depende de |
|---|---|---|
| Pruebas de punta a punta: pago aprobado, rechazado, abandonado, webhook duplicado, webhook tardío | DEV + OPS | F3 + F4 |
| Pruebas de WhatsApp: entrega al cliente, aviso al gimnasio, número inválido, fallo del token | DEV + OPS | Plantillas aprobadas |
| Pruebas en móvil (Android e iOS) y accesibilidad básica | DIS + DEV | — |
| Simulacro operativo con el encargado de tienda: recibir, preparar, despachar y marcar como entregado | OPS + Encargado de tienda | Panel listo |
| **Pedido real de bajo monto, cobrado y reembolsado** con claves de producción | Titular + DEV | **Claves de producción de la pasarela** |
| Revisión legal de las páginas publicadas | LEG | — |

#### F6 Lanzamiento (2 DH)
| Tarea | Responsable | Depende de |
|---|---|---|
| Apuntar el dominio a Vercel (DNS) y verificar HTTPS | DEV + **quien administre el DNS** | Acceso al registrador o a la zona DNS |
| Cambiar a las claves de producción (pasarela y WhatsApp) | **Titular o administrador** carga los *secrets*; DEV verifica | — |
| Anuncio (redes del gimnasio, recepción) | MKT + Titular | Sitio en línea |
| Guardia del primer día | DEV + OPS | — |

---

## 2. Accesos y datos que entrega el gimnasio

Regla general: el gimnasio **no envía contraseñas ni claves por correo ni por chat**. Las cuentas de terceros se comparten con acceso delegado (rol de socio o de usuario), y las claves secretas las escribe una persona autorizada del gimnasio directamente en los *secrets* de Supabase o Vercel durante una sesión acompañada.

| # | Dato o acceso | Quién lo da | Formato o cómo | Hace falta en | Bloquea |
|---|---|---|---|---|---|
| 1 | Lista de productos: nombre, variante, precio en GTQ, existencias, peso para el envío, fotos (o capturas del catálogo actual como punto de partida) | Encargado de tienda | Hoja de cálculo con la plantilla de OPS + carpeta de fotos (mínimo 1200 px, fondo limpio) | **F1** (borrador), **F3** (definitivo) | Diseño del catálogo, carga de datos |
| 2 | Logotipo y marca: logo en vector (SVG, AI o PDF), colores, tipografías, manual si existe | Titular | Archivos originales | **F2** (día 1) | Todo el diseño |
| 3 | Número de WhatsApp Business para consultas (botón `wa.me`) | Titular | Número y nombre de quien lo atiende | **F1** | Botón de consultas |
| 4 | Número para la Cloud API (puede ser el mismo con coexistencia o uno dedicado; ver 3.4) | Titular | Línea activa que reciba SMS o llamada | **F1** (decisión), **F4** (registro) | Confirmaciones automáticas |
| 5 | Portafolio de Meta Business (Business Manager) **verificado** | Titular (administrador del portafolio) | Koda entra como **socio** o como usuario con permisos sobre la app y la WABA | **F0** (iniciar), **F4** (necesario) | Límites de mensajería, nombre visible, token |
| 6 | App en Meta for Developers (tipo Business) vinculada al portafolio | Titular o DEV con rol de desarrollador otorgado por el titular | Ver 3.3 | **F4** | Webhook, token |
| 7 | Número registrado en la WhatsApp Business Platform, con nombre visible aprobado y PIN de verificación en dos pasos | Titular (recibe el código y guarda el PIN) | Ver 3.4 | **F4** | Envío de mensajes |
| 8 | Plantillas de mensajes aprobadas (confirmación de pedido, pedido listo para retiro, pedido enviado, aviso interno de nuevo pedido) | MKT redacta, el titular aprueba el texto, se envían desde el WhatsApp Manager | Ver 3.5 | **F4** (envío), **F5** (aprobadas) | Confirmación automática |
| 9 | Token de acceso permanente (usuario del sistema) | **Administrador del portafolio del gimnasio** | Lo genera y lo pega en Supabase Secrets; **no se envía a Koda** | **F4** | Envío desde la Edge Function |
| 10 | Método de pago para la facturación de WhatsApp | Titular | Tarjeta del gimnasio en el WhatsApp Manager | **F4** | Envío de plantillas de pago por mensaje |
| 11 | Cuenta en la pasarela de pago (contrato a nombre del gimnasio) | Titular (firma); FIN de Koda prepara la comparación | Documentos de KYC que pida el proveedor | **F0** (iniciar), **F4** (sandbox) | Cobro |
| 12 | Claves de la pasarela: sandbox y producción (pública, secreta, secreto del webhook) | Titular o administrador de la cuenta en la pasarela | Sandbox: acceso de desarrollador a DEV. Producción: el titular las carga en los *secrets* | **F4** (sandbox), **F5** (producción) | Pruebas y lanzamiento |
| 13 | Cuenta bancaria de liquidación | Titular | La registra el titular en la pasarela | **F0–F1** | Recibir el dinero |
| 14 | Dominio: registrador y acceso a la zona DNS (o el alta de un dominio nuevo a nombre del gimnasio) | Titular, o su proveedor de TI | Acceso delegado al panel o que su TI cree los registros que indique DEV | **F1** (confirmar), **F6** (DNS) | Lanzamiento; también sirve para verificar el dominio en Meta |
| 15 | Datos fiscales: razón social, NIT, dirección fiscal, patente de comercio, constancia RTU, régimen ante la SAT, certificador FEL (si emite factura electrónica) | Contador | PDF de las constancias | **F0** (para Meta y la pasarela), **F2** (pie del sitio y términos) | Verificaciones y facturación |
| 16 | Políticas de envío: zonas, tarifas, courier, plazos, horario de retiro, cambios y devoluciones (con la regla especial para producto abierto o consumible) | Titular + Encargado de tienda | Documento breve; LEG lo convierte en política | **F1** | Checkout, textos legales, plantillas |
| 17 | Registro sanitario u otros permisos de los suplementos que se venden **[VERIFICAR con LEG]** | Titular / distribuidor | Números de registro por producto | **F1–F2** | Publicación de ciertos productos |
| 18 | Contacto de quien recibe los avisos de pedidos nuevos (WhatsApp y correo de respaldo) | Titular | Número y correo | **F3** | Aviso al gimnasio |

---

## 3. Alta en la WhatsApp Business Platform (Cloud API)

Formato de runbook. **Responsable:** Titular (pasos de negocio) + DEV (pasos técnicos) | **Frecuencia:** una vez, más mantenimiento.

**[G] = solo lo puede hacer el gimnasio** (el titular o un administrador de su portafolio). Koda acompaña en llamada, pero no opera con la identidad del gimnasio ni recibe sus contraseñas.

### Requisitos previos
- [ ] Cuenta personal de Facebook del titular con verificación en dos pasos activada **[G]**
- [ ] Documentos legales del gimnasio (patente de comercio, constancia RTU/NIT, recibo de servicio con dirección), con el nombre legal tal como aparece en ellos **[G]**
- [ ] Sitio web o dominio con el nombre del negocio (sirve como prueba; si aún no existe, puede ayudar una página provisional en el dominio) **[VERIFICAR qué acepta Meta hoy]**
- [ ] Decisión tomada sobre el número (3.4)
- [ ] URL pública de la política de privacidad (Meta la exige para pasar la app a modo Live)

### 3.1 Portafolio de Meta Business (Business Manager) **[G]**
1. El titular entra en business.facebook.com y crea el portafolio con el **nombre legal** del gimnasio, o confirma que ya existe uno.
2. Añade como administrador a una segunda persona de confianza del gimnasio, para no depender de una sola cuenta.
3. Si Koda va a operar, el titular agrega a Koda como **socio** (con el ID del portafolio de Koda) o como usuario con permisos limitados a la app y a la WABA.

**Resultado esperado:** portafolio con 2 administradores del gimnasio.
**Si falla:** si la cuenta de Facebook del titular está restringida o es nueva, Meta puede bloquear la creación. En ese caso, otra persona del gimnasio crea el portafolio.

### 3.2 Verificación del negocio **[G]**
1. En Configuración del negocio → Centro de seguridad → Iniciar verificación.
2. Nombre legal, dirección, teléfono y sitio web **idénticos** a los de los documentos.
3. Subir documentos (patente de comercio, RTU o recibo de servicio) y confirmar por correo del dominio, SMS, llamada o registro DNS.
4. Esperar la resolución. **Duración: de días a varias semanas [VERIFICAR]**. Se inicia en F0 porque es el trámite más lento.

**Por qué importa:** sin verificación, la Cloud API funciona con límites bajos de mensajes iniciados por la empresa y con restricciones en el nombre visible **[VERIFICAR los límites vigentes]**. Para el volumen de lanzamiento puede alcanzar, pero no conviene lanzar sin verificar.
**Si falla:** el motivo más común es que el nombre o la dirección no coinciden con los documentos. LEG y el contador corrigen los datos y se vuelve a enviar.

### 3.3 App en Meta for Developers
1. **[G]** El titular (o DEV, si el titular le dio rol de desarrollador) entra en developers.facebook.com → Crear app → tipo **Business**, vinculada al portafolio del gimnasio.
2. Agregar el producto **WhatsApp**. Se crea (o se vincula) la **WhatsApp Business Account (WABA)**, que debe quedar a nombre del portafolio del gimnasio.
3. En Configuración básica: URL de la política de privacidad, ícono y categoría. Pasar la app a modo **Live** cuando haya que recibir webhooks de producción **[VERIFICAR el requisito vigente]**.
4. DEV prueba con el número de prueba que da Meta mientras se resuelve el número real. Con eso se puede avanzar en F4 sin esperar al paso 3.4.

### 3.4 Número de teléfono (decisión del gimnasio)

**Regla base:** un número registrado en la Cloud API **no puede usarse al mismo tiempo** en la app de WhatsApp (ni la normal ni WhatsApp Business del móvil), salvo con **coexistencia**. Si el número ya está en la app del móvil, para registrarlo en la Cloud API de forma clásica hay que **borrar la cuenta de WhatsApp en ese teléfono**. Se pierde el uso desde el móvil y, en la práctica, el historial de chats en la app.

Opciones para el titular:

| Opción | Qué implica | Ventajas | Inconvenientes |
|---|---|---|---|
| **A. Número dedicado para la API** (recomendada para empezar) | Una línea nueva (SIM o fija que reciba SMS o llamada) solo para confirmaciones automáticas. El número actual sigue en la app del móvil para consultas y es el del botón `wa.me` | Sin riesgo para el número que ya conocen los clientes. No hace falta un proveedor intermedio | Dos números. Si el cliente responde a la confirmación, la respuesta llega al webhook y no al móvil, así que hace falta una respuesta automática que lo dirija al número de consultas |
| **B. Migrar el número actual a la API** | Se borra la cuenta del móvil y el número pasa a la API | Un solo número | El gimnasio deja de atender ese número desde la app y necesita una bandeja de entrada (que no está en el alcance). Se pierde el historial |
| **C. Coexistencia** | El mismo número sigue en la app WhatsApp Business del móvil **y** se conecta a la Cloud API | Un solo número, el gimnasio sigue atendiendo desde el móvil y la API envía las confirmaciones | Ver los puntos a verificar |

**Coexistencia: qué hay que verificar antes de prometerla [VERIFICAR todo]:**
- [ ] Que esté **disponible para números de Guatemala (+502)**. Meta la ha desplegado por países y con exclusiones.
- [ ] Que se pueda activar desde nuestro flujo. Hasta donde sabemos, se hace con el **Embedded Signup** de un *Tech Provider* o de un BSP (proveedor de soluciones) y no con el alta manual. Hay que confirmar si Koda puede ser Tech Provider o si hace falta un BSP (eso sería un proveedor más, con su costo).
- [ ] Versión mínima de la app WhatsApp Business en el móvil y si hace falta abrir la app con regularidad para mantener el vínculo.
- [ ] Qué funciones de la app dejan de estar disponibles o cambian (listas de difusión, mensajes temporales, dispositivos vinculados, etc.).
- [ ] Límite de envío (mensajes por segundo) del número en coexistencia y si basta para el volumen esperado.
- [ ] Cómo se cobran los mensajes enviados desde la app y desde la API.
- [ ] Si se sincroniza el historial y qué ve el webhook de lo que se escribe desde el móvil.

**Recomendación de OPS:** empezar con la **opción A**, que no depende de nada por verificar, y evaluar C cuando estén confirmados los puntos anteriores. La decisión es del titular y DOC la deja en el registro de decisiones.

**Pasos del registro (opciones A o B):**
1. **[G]** En el WhatsApp Manager → Números de teléfono → Agregar. Escribir el **nombre visible**, que debe cumplir las reglas de Meta y relacionarse con el negocio verificado.
2. **[G]** Recibir el código por SMS o llamada en la línea del gimnasio.
3. **[G]** Definir el **PIN de verificación en dos pasos** y guardarlo en el gestor de contraseñas del gimnasio. Koda no lo guarda.
4. Esperar la aprobación del nombre visible.

### 3.5 Plantillas de mensajes
Los mensajes que inicia la empresa (fuera de la ventana de 24 horas que se abre cuando el cliente escribe) **solo pueden enviarse con plantillas aprobadas**.

| Plantilla | Categoría | Destinatario | Variables (ejemplo) |
|---|---|---|---|
| `pedido_confirmado` | Utilidad | Cliente | nombre, número de pedido, total, método de entrega |
| `pedido_listo_retiro` | Utilidad | Cliente | nombre, número de pedido, horario de retiro |
| `pedido_enviado` | Utilidad | Cliente | nombre, número de pedido, courier, número de guía |
| `nuevo_pedido_interno` | Utilidad | Gimnasio | número de pedido, total, método de entrega, enlace al panel |

1. MKT redacta en español (`es` o `es_MX` según lo que ofrezca Meta) y el titular aprueba el texto.
2. Se envían desde el WhatsApp Manager **[G o DEV con permiso]**. La revisión suele tardar entre minutos y un día **[VERIFICAR]**. Si una plantilla de utilidad lleva tono promocional, Meta puede reclasificarla como marketing (más cara) o rechazarla.
3. **Consentimiento (opt-in):** el checkout lleva una casilla explícita para recibir avisos del pedido por WhatsApp. LEG redacta el texto y DEV guarda la fecha y hora del consentimiento.
4. **Costo:** Meta cobra por mensaje de plantilla según la categoría y el país del destinatario **[VERIFICAR la tarifa vigente para Guatemala]**. FIN lo estima por pedido.

### 3.6 Webhook
1. DEV despliega la Edge Function `whatsapp-webhook` en Supabase (staging y producción).
2. En la app → WhatsApp → Configuración: URL de callback = URL de la función. **Token de verificación** = valor aleatorio guardado como *secret*. La función responde el `hub.challenge` cuando el token coincide.
3. Suscribir el campo `messages`, que recibe los estados (enviado, entregado, leído, fallido) y los mensajes entrantes.
4. La función **valida la firma `X-Hub-Signature-256`** con el App Secret (guardado como *secret*, **[G]** lo copia el administrador de la app) y descarta lo que no esté firmado.
5. Mensajes entrantes al número de la API (opción A): respuesta automática dentro de la ventana de 24 horas con el enlace al número de consultas y aviso al gimnasio.

### 3.7 Token de acceso permanente (usuario del sistema) **[G]**
1. Configuración del negocio → Usuarios → **Usuarios del sistema** → Agregar (rol de administrador o de empleado según el caso).
2. Asignar activos: la **app** y la **WABA** con control total.
3. Generar el token con los permisos `whatsapp_business_messaging` y `whatsapp_business_management` y caducidad **Nunca**.
4. El administrador del gimnasio **lo pega directamente** en Supabase → Edge Functions → Secrets (`WHATSAPP_TOKEN`), en una sesión acompañada por DEV. **No se envía por chat ni por correo y no se guarda en el repositorio.**
5. Anotar en el registro de decisiones (sin el valor) quién lo generó y en qué fecha.

**Verificación:** DEV envía la plantilla `pedido_confirmado` a un número de prueba del equipo y comprueba el estado `delivered` en el webhook.
**Rotación o revocación:** si el token se filtra, el administrador lo revoca en Usuarios del sistema, genera uno nuevo y lo reemplaza en Secrets.

### Solución de problemas

| Síntoma | Causa probable | Qué hacer |
|---|---|---|
| El número no se puede agregar | Sigue registrado en la app del móvil | Opción A, borrar la cuenta del móvil (B) o coexistencia (C) |
| La plantilla es rechazada | Texto promocional en una plantilla de utilidad, o variables mal puestas | MKT reescribe y se vuelve a enviar |
| El mensaje sale como fallido para un cliente | El número no tiene WhatsApp, está mal escrito o hay un mensaje libre fuera de la ventana de 24 horas | Ver 4.3 (respaldo) |
| Error de autenticación (401 o similar) | Token revocado o caducado | El administrador regenera el token (3.7) |
| El webhook no recibe nada en producción | La app no está en modo Live, el campo no está suscrito o la firma falla | DEV revisa la configuración y los logs de la función |

---

## 4. Flujo operativo de un pedido

Formato SOP. **Responsable del proceso:** Encargado de tienda (gimnasio) | **Dueño técnico:** DEV hasta el traspaso | **Revisión:** al mes del lanzamiento.

### 4.1 Diagrama

```
[Cliente] carrito ──> checkout (datos, entrega, consentimiento WhatsApp)
   │
   ▼
[Edge Function crear-pedido] recalcula precios ──> pedido = PENDIENTE_PAGO ──> sesión de cobro en la pasarela
   │
   ▼
[Pasarela] página de pago (los datos de la tarjeta nunca pasan por nuestro sitio)
   │                    │
 aprobado          rechazado / abandonado
   │                    └──> pedido sigue PENDIENTE_PAGO ──> expira a los 60 min ──> CANCELADO
   ▼
[Webhook pasarela -> Edge Function pago-webhook] valida firma, es idempotente ──> pedido = PAGADO
   │
   ├──> WhatsApp `pedido_confirmado` al cliente
   └──> WhatsApp `nuevo_pedido_interno` al gimnasio (+ correo de respaldo)
   │
   ▼
[Encargado de tienda] EN_PREPARACION ──> ¿envío o retiro?
   ├── envío:  ENVIADO (guía del courier) ──> `pedido_enviado` ──> ENTREGADO
   └── retiro: LISTO_RETIRO ──> `pedido_listo_retiro` ──> retira con su número de pedido ──> ENTREGADO
```

Regla clave: **la página de "gracias" no confirma el pago.** Solo el webhook firmado de la pasarela (o la conciliación) pasa un pedido a PAGADO.

### 4.2 Pasos y responsables (RACI)

| Paso | Responsable (R) | Rinde cuentas (A) | Consultado (C) | Informado (I) |
|---|---|---|---|---|
| 1. Carrito y checkout | Sistema | DEV | DIS, MKT | — |
| 2. Crear el pedido y el cobro | Sistema (Edge Function) | DEV | — | — |
| 3. Pago | Cliente / pasarela | FIN (contrato con la pasarela, del gimnasio) | — | — |
| 4. Webhook → PAGADO | Sistema | DEV | — | Encargado de tienda |
| 5. WhatsApp al cliente y al gimnasio | Sistema | DEV | MKT (textos) | Encargado de tienda |
| 6. Preparación | Encargado de tienda | Titular | — | Cliente (si hay retraso) |
| 7a. Envío con courier | Encargado de tienda | Titular | OPS (proceso) | Cliente (`pedido_enviado`) |
| 7b. Retiro en el gimnasio | Recepción del gimnasio | Titular | — | Cliente (`pedido_listo_retiro`) |
| 8. Entrega y cierre | Encargado de tienda | Titular | — | — |
| 9. Factura FEL | Contador / sistema de facturación del gimnasio | Titular | LEG, FIN | Cliente |
| 10. Conciliación diaria pasarela vs. pedidos | Encargado de tienda o contador | Titular | DEV (durante el acompañamiento) | FIN |

Plazos objetivo (los confirma el titular en F1): preparación en menos de 1 día hábil, retiro disponible el mismo día si el pago llega antes de las 16:00, envío según el courier.

### 4.3 Excepciones

| Escenario | Qué pasa | Quién actúa |
|---|---|---|
| **Pago rechazado** | El cliente ve una página de error con opción de reintentar. El pedido queda PENDIENTE_PAGO y no se envía WhatsApp | Sistema; el cliente reintenta |
| **Pago abandonado** | El pedido expira a los 60 min y pasa a CANCELADO. Si se reservaron existencias, se liberan | Sistema |
| **Pago aprobado, pero el webhook no llega o llega tarde** | El pedido sigue PENDIENTE_PAGO. Una tarea de conciliación consulta la pasarela cada 15 min **[VERIFICAR si la pasarela tiene API de consulta]** y, si no, el encargado revisa el panel de la pasarela a diario. Nunca se marca PAGADO solo porque el cliente pase por la página de gracias | Sistema + Encargado de tienda |
| **Webhook duplicado** | Se ignora: la idempotencia se basa en el ID de la transacción | Sistema |
| **Webhook con firma inválida** | Se rechaza y se registra. Si se repite, se avisa a DEV | Sistema → DEV |
| **WhatsApp al cliente falla** (número sin WhatsApp, error de la API, token caído) | Se reintenta 3 veces con espera creciente y se registra el estado. Si sigue fallando: correo de confirmación al cliente y alerta al gimnasio para que lo llame o le escriba desde el número de consultas. **El pedido sigue PAGADO; el fallo del mensaje no anula el pedido** | Sistema → Encargado de tienda |
| **Aviso al gimnasio falla** | Respaldo por correo. Además, el panel muestra los pedidos PAGADO sin atender durante más de 2 horas | Sistema → Encargado de tienda |
| **Pagado pero sin existencias** | El encargado contacta al cliente y ofrece un sustituto o el reembolso por la pasarela. El reembolso lo hace quien administre la pasarela | Encargado de tienda + Titular |
| **El cliente no retira** | Recordatorio a los 3 días; tras el plazo de la política, se cancela con reembolso según la política | Encargado de tienda |
| **Contracargo o disputa** | El titular responde con las pruebas (pedido, consentimiento, guía o firma de retiro) | Titular + FIN |

### 4.4 Métricas
| Métrica | Objetivo | Cómo se mide |
|---|---|---|
| Pedidos pagados con confirmación de WhatsApp entregada | ≥ 95 % | Tabla de mensajes (estado `delivered`) |
| Tiempo de pago a preparación | < 1 día hábil | Marcas de tiempo de los estados |
| Pedidos PAGADO sin atender durante más de 2 horas en horario laboral | 0 | Alerta del panel |
| Diferencias en la conciliación diaria | 0 | Pasarela vs. Supabase |

---

## 5. Riesgos y bloqueos que dependen de personas

| # | Riesgo o bloqueo | Probabilidad | Impacto | Nivel | Mitigación | Responsable | Fase |
|---|---|---|---|---|---|---|---|
| R1 | **El alta en la pasarela (KYC) tarda o se rechaza**: documentos incompletos, giro de suplementos considerado de riesgo, cuenta bancaria no a nombre del negocio | Alta | Alto | **Crítico** | Pedirla en F0. FIN prepara 2 alternativas. Pagar contra entrega o por transferencia como plan B temporal (decisión del titular) | Titular + FIN | F0 |
| R2 | **La verificación del negocio en Meta tarda o se rechaza** | Alta | Alto | **Crítico** | Pedirla en F0 con datos idénticos a los documentos. Empezar con el número de prueba. Si no llega a tiempo, lanzar con los límites de un negocio sin verificar **[VERIFICAR]** o con confirmación solo por correo | Titular + OPS | F0 |
| R3 | **Número de WhatsApp sin decidir**, o el gimnasio quiere su número actual sin aceptar perder la app (y la coexistencia no está confirmada para Guatemala) | Media | Alto | **Alto** | Decisión en F1 con la tabla 3.4. Opción A por defecto | Titular | F1 |
| R4 | **Catálogo incompleto** (precios sin cerrar, sin fotos, existencias desconocidas) | Alta | Medio | **Alto** | Plantilla de OPS, fecha límite en F1. Lanzar con el subconjunto completo | Encargado de tienda | F1–F3 |
| R5 | **Una sola persona con acceso** a Meta, la pasarela o el dominio (si se ausenta, se bloquea todo) | Media | Alto | **Alto** | Segundo administrador en cada cuenta (3.1). Lista de accesos en el traspaso | Titular | F0 |
| R6 | **El token permanente, el App Secret o las claves de la pasarela se piden por chat o correo** | Media | Alto | **Alto** | Solo se cargan en sesión acompañada en los *secrets*. Rotarlos si se exponen | Titular + DEV | F4–F6 |
| R7 | **Regulación de suplementos** (registro sanitario, publicidad, etiquetado) impide publicar ciertos productos **[VERIFICAR con LEG]** | Media | Medio | **Medio** | LEG revisa en F1. Publicar solo productos con registro. MKT revisa las políticas de anuncios de Meta para suplementos | LEG + Titular | F1 |
| R8 | **Facturación FEL no definida** (quién emite la factura de cada venta en línea) | Media | Medio | **Medio** | El contador decide en F1 si es manual o integrada (la integración no está en el alcance) | Contador | F1 |
| R9 | **Aprobaciones de diseño lentas** o más de 2 rondas | Media | Medio | **Medio** | 2 rondas pactadas. Plazo de 2 DH para responder. Si no hay respuesta, se escala al titular | Titular | F2 |
| R10 | **Acceso al DNS del dominio** en manos de un tercero (TI externa, quien lo registró) | Media | Medio | **Medio** | Identificarlo en F1 y pedirle los registros con anticipación | Titular | F1/F6 |
| R11 | **Repositorio en `KodaStudiogt` sin crear** (depende de una persona con permisos de administración) | Baja | Medio | **Bajo** | Pedirlo el D1 | Administrador de GitHub de Koda | F0 |
| R12 | **Plan de Vercel o Supabase inadecuado para producción** (el plan Hobby de Vercel es solo para uso no comercial; el plan gratuito de Supabase puede pausar proyectos inactivos) **[VERIFICAR las condiciones vigentes]** | Media | Alto | **Alto** | FIN presupuesta planes de pago y el titular decide quién paga y de quién es la cuenta | FIN + Titular | F0 |
| R13 | **El cliente responde a la confirmación y nadie lo lee** (opción A) | Alta | Bajo | **Medio** | Respuesta automática que dirige al número de consultas + aviso al gimnasio | DEV | F4 |
| R14 | **Feriados de fin de año** si el proyecto arranca en diciembre | Media | Medio | **Medio** | Correr el calendario. Evitar lanzar entre el 21 de diciembre y el 4 de enero | OPS | F0 |

---

## 6. Proveedores y traspaso al cliente

### 6.1 Propiedad de las cuentas (decisión del titular, en F0)
| Servicio | Recomendación | Motivo |
|---|---|---|
| Meta Business, WABA, app, número | Del gimnasio; Koda como socio | Identidad legal del negocio y facturación de WhatsApp |
| Pasarela de pago | Del gimnasio | Contrato y liquidación a su nombre |
| Dominio | Del gimnasio | Activo de marca |
| Vercel y Supabase | Cuenta u organización del gimnasio, con Koda como miembro, **o** cuenta de Koda con transferencia al terminar | Facturación y continuidad. Si se queda en Koda, hace falta un contrato de mantenimiento |
| Repositorio | `KodaStudiogt`; se transfiere o se entrega una copia según el contrato | Decisión comercial |

### 6.2 Proveedores a evaluar (Koda no contrata; prepara la decisión)
| Proveedor | Qué decide la persona | Quién decide | Prepara |
|---|---|---|---|
| Pasarela de pago | Comparar al menos 3 opciones que operen en Guatemala con tarjeta en GTQ **[VERIFICAR disponibilidad y condiciones]**. Criterios: comisión y cuota fija, tiempo de liquidación, página de pago alojada (para no tocar datos de tarjetas), webhooks firmados, sandbox, API de consulta y reembolsos, aceptación del giro de suplementos, requisitos de KYC | Titular | FIN + DEV |
| Courier | Tarifas por zona, recolección en el gimnasio, guía rastreable, pago contra entrega | Titular | OPS |
| BSP o Tech Provider (solo si se elige coexistencia) | Costo mensual y por mensaje, soporte de coexistencia en +502 | Titular | DEV + FIN |
| Hosting (Vercel y Supabase) | Plan y titular de la cuenta | Titular | FIN |
| Certificador FEL | Ya lo tiene el contador o hace falta uno | Contador | FIN |

### 6.3 Plan de traspaso (acompañamiento, D36–D45)
- [ ] Sesión de capacitación (1 h) con el encargado de tienda: panel, estados, excepciones de 4.3, reembolsos.
- [ ] Sesión (30 min) con el titular: dónde están las cuentas, cómo dar y quitar accesos, cómo rotar el token de WhatsApp y las claves de la pasarela.
- [ ] Entrega de este documento actualizado, del SOP del pedido (sección 4) y del runbook de WhatsApp (sección 3).
- [ ] Inventario de accesos: quién tiene qué rol en cada servicio. Koda baja sus permisos al nivel que fije el contrato de mantenimiento.
- [ ] Revisión de las métricas de 4.4 en las 2 primeras semanas.
- [ ] Acta de traspaso firmada por el titular. DOC la archiva.

---

## Registro de decisiones pendientes (lo mantiene DOC)
| Decisión | Quién decide | Fecha límite |
|---|---|---|
| Responsables del gimnasio (titular, encargado de tienda, contador) | Titular | D1 |
| Propiedad de las cuentas de Vercel y Supabase | Titular | D2 |
| Pasarela de pago | Titular | D5 |
| Número de WhatsApp: opción A, B o C | Titular | D5 |
| Reglas de envío y retiro | Titular | D5 |
| Emisión de facturas FEL | Contador | D7 |
