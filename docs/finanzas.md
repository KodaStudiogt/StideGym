# Finanzas: tienda en línea del gimnasio

Proyecto de Koda Studio. Documento preparado por el área de Finanzas. **Es un borrador para que una persona lo apruebe**: no es una factura ni una oferta vinculante y no se ha movido dinero.

- Fecha de elaboración: 2026-11-29
- Moneda: GTQ (quetzales), salvo que se indique USD.
- Tipo de cambio de referencia: **USD 1 = Q7.70 (estimado, por verificar** con el tipo de cambio de referencia del Banguat del día).
- **Cómo se obtuvieron los datos:** este documento se hizo **sin acceso a internet**. No se pudo verificar en línea ningún precio, comisión ni condición. Todo lo que aparece como "referencia" viene de memoria (conocimiento hasta mediados de 2026), así que hay que marcarlo como **no verificado** y comprobarlo en la web de cada proveedor antes de presentarlo al cliente. En la columna "Fecha de consulta" pone "no consultado" porque no hubo consulta real.

Leyenda de estado:

| Marca | Significado |
|---|---|
| **[V]** | Verificado en la fuente, con fecha de consulta. (Ninguno en esta versión.) |
| **[R]** | Referencia de memoria, no verificada. Hay que confirmarla. |
| **[E]** | Estimación propia de Koda Studio (supuesto de cálculo). |
| **[PV]** | Por verificar en la web del proveedor. No se da cifra. |

---

## 1. Pasarelas de pago para un comercio guatemalteco que cobra en GTQ con tarjeta

### 1.1 Stripe: ¿sirve?

Según lo que sé (hasta mediados de 2026), **Guatemala no está en la lista de países en los que Stripe admite comercios** (en Latinoamérica Stripe opera con comercios de México y Brasil, entre otros, pero no de Guatemala) **[R]**. Por eso un comercio con sede en Guatemala no puede abrir una cuenta de Stripe a su nombre. Confírmalo en la página de países admitidos de Stripe (stripe.com/global) antes de cerrar la propuesta **[PV]**.

Existe la vía de constituir una entidad en EE. UU. (por ejemplo con Stripe Atlas) para usar Stripe. **No la recomendamos para este cliente**: crea obligaciones fiscales y societarias en EE. UU., cobra en USD y no en GTQ y deja al comercio guatemalteco fuera de la relación con la pasarela. Si el cliente la plantea, debe evaluarla un contador y un abogado.

### 1.2 Comparativa

| Criterio | Recurrente | PayPal | Pagadito | Procesador bancario local (BAC Credomatic / Neonet / Cybersource vía banco) |
|---|---|---|---|---|
| ¿Acepta comercios guatemaltecos? | Sí. Es una fintech guatemalteca pensada para comercios locales **[R]** | Sí, se pueden abrir cuentas de negocio en Guatemala **[R]**, pero retirar el dinero a un banco local ha tenido limitaciones **[PV]** | Opera en Centroamérica e incluye Guatemala **[R]** | Sí. Hay que afiliarse con el banco o adquirente local **[R]** |
| Moneda de cobro | GTQ y USD **[R]** | **GTQ no está entre las monedas que admite PayPal** **[R]**: se cobra en USD y el cliente final paga con conversión | USD seguro; GTQ **[PV]** | GTQ y USD, según el contrato de afiliación **[R]** |
| Integración | Checkout alojado (redirección), links de pago y API REST para crear checkouts **[R]** | Botones / Checkout de PayPal (JS SDK) y API REST de órdenes **[R]** | Checkout alojado con integración por API y plugins para CMS **[R]** | BAC: pasarela de e-commerce con API o formulario alojado **[PV]**. Neonet: e-commerce **[PV]**. Cybersource: Secure Acceptance (alojado) o REST API **[R]** |
| Webhooks | Sí, eventos de pago (p. ej. pago exitoso o fallido) **[R]** | Sí (Webhooks REST) **[R]** | URL de notificación / retorno **[PV]** | Cybersource tiene notificaciones y webhooks **[R]**. BAC y Neonet **[PV]** |
| 3-D Secure | Sí **[R]** | Lo gestiona PayPal **[R]** | **[PV]** | Normalmente lo exige el banco **[R]** |
| Cuotas (Visacuotas / tasa cero) | Sí, ofrece cuotas **[R]** | No | **[PV]** | Sí, con la afiliación a cuotas del banco **[R]** |
| Requisitos del comercio (típicos) | NIT/RTU, DPI del representante, cuenta bancaria en Guatemala y, si es sociedad, patente de comercio y nombramiento **[R]** | Cuenta Business, datos fiscales, verificación de identidad **[R]** | KYC: documentos de la empresa y cuenta bancaria **[PV]** | Afiliación formal: patente, RTU, estados financieros o historial, sitio web con políticas publicadas (devoluciones, privacidad, términos), evaluación de riesgo y a veces garantía **[R]** |
| Tiempo de alta | Rápido, de días **[R]** | Rápido **[R]** | Días a semanas **[PV]** | Semanas, por el análisis de riesgo del banco **[R]** |
| Comisiones | **Por verificar en la web del proveedor.** Referencia de memoria: un porcentaje por transacción más un fijo pequeño en GTQ, en el rango de las pasarelas locales (aprox. 4–5 % + fijo) **[R]** | **Por verificar en la web del proveedor.** Referencia: tarifa de comercio internacional de un ~5 % + fijo en USD, más el margen por conversión de moneda **[R]** | **Por verificar en la web del proveedor.** Sin referencia fiable | **Por verificar con el banco.** Tasa de descuento negociada, que suele ser menor que la de un agregador cuando hay volumen **[R]**. Puede haber cuota de afiliación o mensual **[PV]** |
| Encaje con nuestro stack (estático + CSP estricta + Supabase) | Muy bueno: redirección a checkout alojado, sin scripts de terceros en el sitio, y webhook a Edge Function | Pide cargar el SDK JS de PayPal, así que habría que ampliar la CSP | Bueno si es por redirección **[PV]** | Bueno con formulario alojado. Si es API directa, el alcance PCI es mayor |

### 1.3 Recomendación: empezar con Recurrente

Motivos:

1. **Cobra en GTQ a un comercio guatemalteco** con cuenta bancaria local. PayPal no lo permite (no admite GTQ) y Stripe tampoco (no admite comercios de Guatemala).
2. **El alta es rápida y sin negociación bancaria.** Para una tienda nueva sin historial de ventas en línea, un banco puede tardar semanas o pedir garantías.
3. **El checkout es alojado y hay webhooks.** El sitio estático solo redirige al checkout, así que la CSP de Vercel sigue sin scripts de terceros. La confirmación llega por webhook a una Edge Function de Supabase, que marca el pedido como pagado y dispara el mensaje de WhatsApp. Además, los datos de tarjeta no pasan por nuestros servidores, lo que reduce el alcance PCI.
4. **Ofrece cuotas**, algo útil para tickets altos (combos de suplementos o accesorios).

**Fase 2:** cuando el volumen mensual lo justifique (por ejemplo, si las comisiones del agregador superan una cifra a definir con el cliente), cotizar una afiliación con un banco local (BAC Credomatic o Cybersource vía banco) para negociar una tasa menor. PayPal queda solo como opción secundaria para compradores en el extranjero, si el gimnasio quiere venderles.

Antes de firmar hay que verificar en recurrente.com: comisiones vigentes, plazo de liquidación (cuántos días tarda el dinero en llegar al banco), política de contracargos y reservas, y si cobra comisión cuando se hace una devolución.

### 1.4 Puntos que debe confirmar un contador

- **Facturación electrónica (FEL) de la SAT:** cada venta en línea debe tener su factura FEL. Hay que decidir si la emite el sistema del gimnasio o si se integra con su certificador FEL. Esto no está en el alcance de esta cotización salvo que se acuerde.
- **IVA (12 %)** incluido en el precio al consumidor y su tratamiento en la tienda.
- **Retenciones de IVA que aplican las operadoras de tarjeta** sobre las ventas con tarjeta, y cómo se reflejan en la conciliación **[PV con contador]**.
- **Régimen de ISR del gimnasio** (pequeño contribuyente, sobre ingresos u opcional sobre utilidades) y su efecto en precios y márgenes.
- Tratamiento contable de las comisiones de la pasarela y de los contracargos.

---

## 2. Costos recurrentes del proyecto (los paga el gimnasio)

Son las cuentas que el gimnasio debe tener **a su nombre**. Ninguna cifra está verificada (sin acceso a internet). "Fecha de consulta: no consultado" en todas.

| Concepto | Proveedor / fuente | Plan sugerido | Costo referencia | Mensual aprox. (GTQ) | Estado | Fecha de consulta |
|---|---|---|---|---|---|---|
| Dominio `.com` | Registrador (p. ej. Vercel Domains, Cloudflare, Namecheap) | Anual | USD 10–20 / año | Q6–13 | **[R]** | no consultado |
| Dominio `.com.gt` (opcional) | Registro .GT (Universidad del Valle de Guatemala), registro.gt | Anual o plurianual | **[PV]** Es más caro que un `.com`. Estimado: USD 30–70 / año | Q19–45 | **[E]** | no consultado |
| Hosting | Vercel | **Pro** (el plan Hobby es solo para uso no comercial, así que no sirve para una tienda) | USD 20 / miembro / mes | Q154 | **[R]** | no consultado |
| Base de datos y Edge Functions | Supabase | **Pro** (el plan Free pausa el proyecto si no hay actividad y no tiene backups adecuados para producción) | USD 25 / mes, incluye créditos de cómputo | Q192.50 | **[R]** | no consultado |
| Correo transaccional (opcional, recibos y avisos) | Resend | Free (≈3,000 correos al mes) o Pro | USD 0–20 / mes | Q0–154 | **[R]** | no consultado |
| WhatsApp Cloud API | Meta (developers.facebook.com, sección de precios de WhatsApp Business Platform) | Pago por uso | Ver 2.1 | Q0–116 (escenario) | **[PV]** | no consultado |
| WhatsApp Business (botón de consultas, click-to-chat) | Enlace `wa.me` | — | USD 0 | Q0 | **[R]** | no consultado |
| Comisiones de la pasarela | Recurrente | Por transacción | % + fijo **[PV]** | Ver 2.2 | **[PV]** | no consultado |

### 2.1 WhatsApp Cloud API

- Hasta mediados de 2025 Meta cobraba **por conversación de 24 h** según la categoría (marketing, utilidad, autenticación, servicio). Según lo que recuerdo, **desde el 1 de julio de 2025 cobra por mensaje de plantilla entregado**. Además, los mensajes de plantilla de **utilidad** (como la confirmación de pedido) enviados **dentro de la ventana de 24 h de atención al cliente son gratuitos**, y los mensajes de servicio (respuestas libres dentro de la ventana) no se cobran **[R]**. **Por verificar** en la página oficial de precios de Meta.
- Guatemala entra en la categoría de tarifa **"Resto de Latinoamérica"** **[R]**. Referencia de memoria: los mensajes de utilidad cuestan alrededor de un centavo de USD cada uno y los de marketing bastante más (varios centavos) **[R, no usar como cifra final]**.
- Escenario **[E]**: 300 pedidos al mes × 2 plantillas de utilidad (confirmación y envío) × ~USD 0.01 a 0.025 = **USD 6 a 15 al mes ≈ Q46 a Q116**. Si el cliente escribe primero por WhatsApp (se abre la ventana de 24 h), parte de esos mensajes saldría gratis.
- Otros requisitos: verificar el negocio en Meta Business Manager, un número de teléfono dedicado (que no esté en uso en la app de WhatsApp) y plantillas aprobadas por Meta. Es posible que haya que registrar un método de pago en USD.

### 2.2 Comisiones de la pasarela (escenario, no cifra real)

Fórmula: `comisión mensual = (ventas mensuales × % de la pasarela) + (n.º de transacciones × cargo fijo)`

Ejemplo **ilustrativo [E]**, con una comisión hipotética de 4.5 % + Q2 (**no es la tarifa real de Recurrente, hay que verificarla**):

- Ventas: Q50,000 al mes en 200 transacciones (ticket promedio Q250).
- Q50,000 × 4.5 % = Q2,250
- 200 × Q2 = Q400
- **Total ≈ Q2,650 al mes (5.3 % de las ventas)**

Para cubrir la incertidumbre, conviene presupuestar entre **3 % y 6 % de las ventas** en comisiones **[E]**.

### 2.3 Resumen de costos fijos mensuales (sin comisiones)

| Escenario | Dominio | Vercel | Supabase | Resend | WhatsApp | **Total al mes** |
|---|---|---|---|---|---|---|
| Mínimo | Q6 | Q154 | Q192.50 | Q0 | Q0 | **≈ Q352.50** |
| Máximo | Q13 | Q154 | Q192.50 | Q154 | Q116 | **≈ Q629.50** |

Al año: **≈ Q4,230 a Q7,554** (`total mensual × 12`), más las comisiones de la pasarela. Todo en **[R]/[E]**, por verificar. Los costos en USD dependen del tipo de cambio y de los cargos por compras internacionales de la tarjeta con la que se paguen.

---

## 3. Cotización del proyecto (Koda Studio)

### 3.1 Supuestos de alcance [E]

- Catálogo de hasta **60 productos** en 3 categorías (proteínas, suplementos, accesorios), con variantes (sabor y tamaño).
- Una sola pasarela (Recurrente), con checkout alojado y webhook.
- Confirmación de pedido y aviso de envío por WhatsApp Cloud API (2 plantillas de utilidad).
- Panel de administración básico para pedidos y existencias.
- Envíos con tarifa por zona (capital y departamentos) configurada en la tabla de pedidos. Sin integración por API con courier.
- **Fuera de alcance:** integración FEL, ERP o inventario de la tienda física, sesión fotográfica profesional, campañas pagadas (pauta), mantenimiento posterior al lanzamiento.

### 3.2 Horas por departamento

**Desarrollo**

| Tarea | Horas |
|---|---|
| Arquitectura, repositorio, Vercel, Supabase, CSP y entornos | 8 |
| Catálogo: listado, ficha de producto, variantes, filtros y búsqueda | 24 |
| Carrito (en el cliente) y revalidación de precios y existencias en el servidor | 16 |
| Checkout: creación de pedido e integración con Recurrente | 24 |
| Esquema de base de datos (productos, pedidos, inventario) y políticas RLS | 12 |
| Edge Functions: crear pedido, webhook de la pasarela, webhook de WhatsApp | 16 |
| WhatsApp Cloud API: plantillas, envío de confirmación, verificación del webhook | 16 |
| Botón WhatsApp Business (click-to-chat) | 2 |
| Panel de administración básico (pedidos y existencias) | 24 |
| Correos transaccionales (Resend) | 6 |
| QA: pruebas de pagos, accesibilidad y rendimiento | 16 |
| Despliegue, dominio y monitoreo | 6 |
| **Subtotal** | **170** |

**Diseño**

| Tarea | Horas |
|---|---|
| Referencias y dirección visual | 4 |
| Arquitectura de información y wireframes | 10 |
| UI móvil y escritorio: inicio, catálogo, ficha, carrito, checkout, confirmación, páginas legales | 28 |
| Sistema de componentes y tokens | 8 |
| Tratamiento de imágenes de producto (recorte y homogeneización de 60 productos) | 10 |
| Rondas de revisión | 6 |
| **Subtotal** | **66** |

**Marketing**

| Tarea | Horas |
|---|---|
| Estrategia de lanzamiento | 6 |
| Textos de fichas de producto (60) | 12 |
| SEO on-page y datos estructurados de producto | 8 |
| Analítica y eventos de conversión | 4 |
| Redacción de plantillas de WhatsApp | 3 |
| Contenido de lanzamiento para redes | 8 |
| **Subtotal** | **41** |

**Finanzas**

| Tarea | Horas |
|---|---|
| Análisis de pasarelas y costos recurrentes | 6 |
| Cotización, plan de pagos y seguimiento de cobro | 4 |
| Coordinación con el contador del cliente (IVA, FEL, retenciones) | 4 |
| Conciliación del primer mes (pasarela contra pedidos) | 4 |
| **Subtotal** | **18** |

**Operaciones**

| Tarea | Horas |
|---|---|
| Gestión del proyecto | 20 |
| Kickoff y reuniones de seguimiento | 8 |
| Diseño del proceso de pedidos y envíos con el gimnasio | 8 |
| Alta de cuentas del cliente (Meta Business, Recurrente, Vercel, Supabase) | 6 |
| Capacitación del personal del gimnasio | 4 |
| **Subtotal** | **46** |

**Legal** (son borradores; debe revisarlos un abogado guatemalteco)

| Tarea | Horas |
|---|---|
| Términos y condiciones de venta | 6 |
| Política de privacidad | 4 |
| Política de envíos, cambios y devoluciones | 4 |
| Revisión de requisitos para vender suplementos (registro sanitario MSPAS y etiquetado) | 4 |
| Contrato de servicios entre Koda Studio y el gimnasio | 4 |
| **Subtotal** | **22** |

### 3.3 Totales

| Departamento | Horas |
|---|---|
| Desarrollo | 170 |
| Diseño | 66 |
| Marketing | 41 |
| Finanzas | 18 |
| Operaciones | 46 |
| Legal | 22 |
| **Total base** | **363** |
| Contingencia 15 % (363 × 0.15) | 54.45 |
| **Total con contingencia** | **417.45** |

Comprobación: 170 + 66 + 41 + 18 + 46 + 22 = 363. Luego 363 × 1.15 = 417.45.

### 3.4 Fórmula de precio

- Tarifa por hora: **[TARIFA_GTQ por definir]**
- `Precio sin IVA = 417.45 h × [TARIFA_GTQ por definir]`
- `Costo interno = 417.45 h × [COSTO_HORA_GTQ por definir]`
- `Margen = (Precio sin IVA − Costo interno) / Precio sin IVA`
- `IVA = Precio sin IVA × 12 %` (si Koda Studio factura con IVA; **lo confirma el contador** según el régimen de Koda)
- `Total a facturar = Precio sin IVA + IVA`

### 3.5 Ejemplo con tarifas de EJEMPLO (no son tarifas aprobadas)

> **EJEMPLO:** tarifa de ejemplo = Q350/h; costo interno de ejemplo = Q200/h. Solo sirven para ilustrar el cálculo.

| Concepto | Cálculo | Monto (EJEMPLO) |
|---|---|---|
| Horas base | 363 × Q350 | Q127,050.00 |
| Contingencia | 54.45 × Q350 | Q19,057.50 |
| **Precio sin IVA** | 417.45 × Q350 | **Q146,107.50** |
| Costo interno | 417.45 × Q200 | Q83,490.00 |
| Utilidad bruta | 146,107.50 − 83,490.00 | Q62,617.50 |
| **Margen** | 62,617.50 / 146,107.50 | **42.9 %** |
| IVA 12 % (por confirmar con el contador) | 146,107.50 × 0.12 | Q17,532.90 |
| **Total con IVA** | 146,107.50 + 17,532.90 | **Q163,640.40** |

Desglose por departamento (EJEMPLO, Q350/h, sin contingencia): Desarrollo Q59,500 · Diseño Q23,100 · Marketing Q14,350 · Finanzas Q6,300 · Operaciones Q16,100 · Legal Q7,700 = Q127,050.

### 3.6 Forma de pago propuesta

| Hito | % | Monto (EJEMPLO, sin IVA) |
|---|---|---|
| Anticipo al firmar | 40 % | Q58,443.00 |
| Aprobación del diseño (UI final) | 30 % | Q43,832.25 |
| Puesta en producción (primer pago real cobrado con éxito) | 30 % | Q43,832.25 |
| **Total** | 100 % | **Q146,107.50** |

- Los costos recurrentes de la sección 2 **no están incluidos**: los paga el gimnasio directamente, con cuentas a su nombre.
- Los cambios de alcance se cotizan aparte con la misma tarifa por hora.
- Opcional: un plan de mantenimiento mensual (horas fijas al mes × tarifa), que se cotiza por separado.
- Koda Studio prepara las facturas para que una persona las apruebe y las emita. Este documento no emite ninguna.

---

## 4. Riesgos financieros

| Riesgo | Descripción | Impacto | Mitigación |
|---|---|---|---|
| **Contracargos** | En pagos con tarjeta no presente (en línea), el tarjetahabiente puede desconocer el cargo. El comercio pierde la venta y el producto y, según la pasarela, paga una penalización por contracargo **[PV]**. Si hay muchos, la pasarela puede aplicar reservas o cerrar la cuenta | Alto | Exigir 3-D Secure. Guardar evidencia de entrega (firma, foto, guía del courier). Que el descriptor del cargo sea reconocible (nombre del gimnasio). Términos aceptados en el checkout. Revisar a mano los pedidos grandes o los que van a direcciones nuevas. Confirmar el pedido por WhatsApp antes de enviarlo |
| **Devoluciones de suplementos** | Son productos ingeribles: por higiene y seguridad, un producto abierto no se puede revender. La pasarela podría no devolver su comisión al reembolsar **[PV]** | Medio | Política publicada: solo se aceptan cambios o devoluciones de producto **sellado** y dentro de un plazo corto, salvo que esté defectuoso o vencido. Revisar el estado en la entrega. Presupuestar la comisión que no se recupera. El abogado debe revisar la política frente a la Ley de Protección al Consumidor (DIACO) |
| **Inventario: caducidad** | Las proteínas y suplementos vencen. Comprar de más inmoviliza capital y genera merma | Alto | Rotación FEFO (sale primero lo que vence primero). Control de lote y vencimiento en el panel. Comprar al principio en volúmenes pequeños, según la rotación real. Promociones antes del vencimiento |
| **Inventario: sobreventa** | Si la tienda física y la tienda en línea comparten existencias sin sincronizarlas, se pueden vender productos que no hay, lo que obliga a reembolsar y daña la reputación | Medio | Reservar existencias al crear el pedido y liberarlas si el pago no se completa. Fijar un stock de seguridad para la venta en línea. Hacer un conteo físico semanal |
| **Inventario: registro sanitario** | Vender suplementos sin registro sanitario vigente (MSPAS) puede acarrear decomisos o sanciones | Alto | El gimnasio confirma el registro de cada producto antes de publicarlo. Lo revisa el área legal |
| **Envíos: costo** | El costo del courier varía por zona y peso. Si se cobra una tarifa plana demasiado baja, se pierde margen | Medio | Tarifa por zona (capital y departamentos) y un monto mínimo para envío gratis calculado con el margen real. Cotizar con 2 o 3 couriers locales **[PV]** |
| **Envíos: daño, pérdida o calor** | Los envases pueden romperse y el calor puede afectar algunos productos | Medio | Empaque adecuado, seguro del courier en pedidos de valor alto, y responsabilidad definida en el contrato con el courier |
| **Envíos: pago contra entrega** | Si se ofrece, el cliente puede rechazar el pedido y el comercio paga el envío de ida y vuelta. Además, ese efectivo lo maneja el courier | Medio | Al inicio, solo pago en línea. Si se ofrece contra entrega, limitarlo a clientes recurrentes o cobrar un anticipo |
| **Tipo de cambio** | Vercel, Supabase, Meta y Resend cobran en USD y la tienda ingresa en GTQ | Bajo | Presupuestar con un margen del 5 % sobre el tipo de cambio y revisar cada trimestre |
| **Liquidez** | La pasarela tarda en liquidar y puede retener una reserva. El inventario se paga por adelantado | Medio | Confirmar el plazo de liquidación de la pasarela **[PV]** y llevar un flujo de caja semanal durante los primeros 3 meses |

---

## Pendientes para aprobación humana

1. Verificar en las webs oficiales todas las cifras marcadas **[R]** y **[PV]**, y anotar la fecha de consulta.
2. Definir **[TARIFA_GTQ por definir]** y el costo interno por hora.
3. Que el contador confirme: IVA de la cotización, FEL de la tienda, retenciones de las operadoras de tarjeta y régimen de ISR del gimnasio.
4. Que un abogado revise los términos, la política de devoluciones y el registro sanitario de los productos.
