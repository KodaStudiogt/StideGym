# Aviso de privacidad (BORRADOR)

> **Aviso:** borrador preparado por Koda Studio, que no es un despacho de abogados. Antes de publicarse debe revisarlo un abogado colegiado en Guatemala.
>
> **Marco legal, «verificar con abogado»:** a la fecha de este borrador, según lo que conoce Koda, Guatemala **no tiene una ley general de protección de datos personales** para el sector privado. Las referencias habituales son la Constitución (arts. 24, 25 y 31), la Ley de Acceso a la Información Pública (Decreto 57-2008, pensada sobre todo para entidades públicas pero con definiciones de datos personales y datos sensibles), la Ley de Protección al Consumidor y Usuario (Decreto 6-2003), el Código Penal (delitos informáticos) y la Ley para el Reconocimiento de las Comunicaciones y Firmas Electrónicas (Decreto 47-2008). Hay que confirmar si desde entonces se ha aprobado una ley de datos personales o si hay alguna iniciativa en curso. Este aviso sigue buenas prácticas internacionales para poder adaptarse sin grandes cambios.
>
> **Contraste con el código, PENDIENTE:** cuando se redactó este borrador, el repositorio `/home/user/tienda-gimnasio` solo tenía un README, sin código del checkout, del esquema de Supabase ni de la integración con WhatsApp. Todo lo que el aviso dice sobre qué datos se guardan, dónde y durante cuánto tiempo **es lo que se prevé hacer** y hay que confirmarlo con backend y seguridad antes de publicar. Esos puntos van marcados con [CONFIRMAR CON BACKEND].

Última actualización: [POR DEFINIR: fecha]

---

## 1. Responsable

**[POR DEFINIR: razón social / nombre del propietario]**, nombre comercial **StideGym**, NIT [POR DEFINIR], domicilio en [POR DEFINIR: dirección] («el Gimnasio»), es quien decide para qué y cómo se usan tus datos en esta tienda en línea.

Contacto para temas de privacidad: [POR DEFINIR: correo, p. ej. privacidad@…] / [POR DEFINIR: teléfono].

## 2. Qué datos recogemos

| Categoría | Datos | De dónde salen |
| --- | --- | --- |
| Contacto | Nombre y apellidos, correo electrónico, teléfono | Formulario de compra |
| Número de WhatsApp | Número de celular (puede ser el mismo que el teléfono) | Formulario de compra o botón de WhatsApp |
| Envío | Dirección, zona, municipio, departamento, referencias e indicaciones de entrega, nombre de quien recibe | Formulario de compra |
| Facturación | NIT o «CF» y nombre para la factura [POR DEFINIR: ¿se pide CUI?] | Formulario de compra |
| Pedidos | Productos, cantidades, importes, fecha, estado del pedido y del envío, cambios y devoluciones | Generados por la tienda |
| Pago | Resultado de la transacción, identificador de la transacción, marca y **últimos 4 dígitos** de la tarjeta [CONFIRMAR CON BACKEND]. **No** guardamos el número completo de la tarjeta, la fecha de vencimiento ni el CVV, porque los procesa directamente la pasarela [CONFIRMAR CON BACKEND] | Pasarela de pago |
| Mensajes | Conversaciones por WhatsApp con el Gimnasio, estado de entrega y lectura de los mensajes automáticos | WhatsApp Business / Cloud API |
| Consentimientos | Si aceptaste los términos y si diste el opt-in de WhatsApp (fecha, hora, texto que aceptaste, canal) | Formulario de compra |
| Técnicos | Dirección IP, navegador, registros del servidor [CONFIRMAR CON BACKEND: ¿hay analítica? ¿cookies? ¿Vercel Analytics?] | Vercel / navegador |

**Lo que no pedimos:** datos de salud. Si nos cuentas voluntariamente una condición médica o una reacción adversa (por ejemplo, para una devolución), la usaremos solo para atender ese caso. «verificar con abogado» el tratamiento de los datos sensibles.

**Menores:** la tienda está dirigida a mayores de 18 años. No recogemos a sabiendas datos de menores.

## 3. Para qué usamos tus datos

1. **Gestionar tu compra**: procesar el pago, preparar y enviar el pedido, emitir la factura FEL, atender cambios, devoluciones y garantías. *(Base: ejecución del contrato de compraventa.)*
2. **Mandarte mensajes del pedido por WhatsApp** (confirmación, envío, entrega) **si diste el opt-in** (sección 6). *(Base: consentimiento.)*
3. **Atención al cliente** por WhatsApp, correo o teléfono cuando nos escribes.
4. **Cumplir obligaciones legales y fiscales**, como la facturación ante la SAT y la conservación de documentos contables. «verificar con abogado» los plazos.
5. **Prevenir el fraude** en los pagos. *(Base: interés legítimo.)*
6. **Promociones** por WhatsApp o por correo **solo si diste un consentimiento aparte** para recibirlas. [POR DEFINIR: ¿el Gimnasio va a enviar marketing? Si no, quitar este punto]

No vendemos tus datos. No tomamos decisiones automatizadas que te afecten de forma importante.

## 4. Con quién se comparten (encargados y terceros)

Estos proveedores tratan datos por cuenta del Gimnasio, solo para prestar su servicio:

| Proveedor | Para qué | Datos | Dónde |
| --- | --- | --- | --- |
| **[POR DEFINIR: pasarela de pago]** | Procesar el pago con tarjeta y prevenir el fraude | Datos de la tarjeta (los recoge la pasarela directamente), importe, nombre, correo, IP | [POR DEFINIR] |
| **Supabase, Inc.** | Base de datos de pedidos y clientes | Todos los de la sección 2 salvo los de la tarjeta | Región [CONFIRMAR CON BACKEND: p. ej. us-east-1, EE. UU.] |
| **Vercel Inc.** | Alojamiento del sitio web y funciones del servidor | Datos técnicos y los datos del formulario que pasan por el servidor | EE. UU. u otras regiones según la configuración [CONFIRMAR CON BACKEND] |
| **Meta Platforms, Inc. / WhatsApp LLC** (WhatsApp Business y WhatsApp Cloud API) | Mensajes automáticos de pedidos y chat de atención | Número de WhatsApp, nombre, contenido de los mensajes (número de pedido, estado, importe) | EE. UU. y otros países |
| **[POR DEFINIR: certificador FEL]** | Emitir la factura electrónica | NIT, nombre, detalle de la compra | Guatemala |
| **[POR DEFINIR: empresa de mensajería]** | Entregar el pedido | Nombre, teléfono, dirección | Guatemala |
| **Koda Studio** | Desarrollo y soporte técnico de la tienda | Puede acceder a la base de datos para dar soporte | Guatemala |
| [POR DEFINIR: proveedor de correo transaccional, analítica u otros] | | | |

**Transferencias internacionales:** algunos proveedores guardan los datos fuera de Guatemala (principalmente en EE. UU.). «verificar con abogado» si eso exige algún requisito o informar algo más.

**Autoridades:** compartiremos datos cuando una ley o una orden de autoridad competente lo exija.

Nota interna para el Gimnasio: hay que aceptar o firmar los **acuerdos de tratamiento de datos (DPA)** de Supabase, Vercel, Meta y la pasarela, y firmar uno con Koda Studio (ver `contrato-koda-gimnasio.md`).

## 5. Cuánto tiempo los conservamos

- Pedidos y facturación: [POR DEFINIR: p. ej. 4 años o el plazo que exija la normativa fiscal o mercantil]. «verificar con abogado» o con el contador.
- Datos de contacto de quien no ha vuelto a comprar: [POR DEFINIR: p. ej. 2 años desde la última compra].
- Conversaciones de WhatsApp: [POR DEFINIR].
- Constancia del opt-in y del opt-out: mientras dure la relación y [POR DEFINIR] después, como prueba.
- Registros técnicos: [CONFIRMAR CON BACKEND: retención en Vercel y Supabase].

## 6. Mensajes por WhatsApp: consentimiento (opt-in)

6.1. **Qué recibirás:** si das tu consentimiento, el Gimnasio te enviará por WhatsApp, desde el número **[POR DEFINIR: número de WhatsApp Business]** con el nombre **StideGym** [POR DEFINIR: confirmar el nombre visible aprobado por Meta], mensajes sobre **tus pedidos**: confirmación, pago recibido, envío y entrega. [POR DEFINIR: si habrá promociones, se piden con una casilla **separada**]

6.2. **Cómo se pide el consentimiento:** con una **casilla que viene desmarcada** en el checkout, separada de la aceptación de los términos. Texto propuesto:

> ☐ Quiero recibir por WhatsApp, al número indicado, mensajes de StideGym sobre el estado de mi pedido. Puedo darme de baja en cualquier momento respondiendo «BAJA».

Si hay marketing, va en una segunda casilla:

> ☐ También quiero recibir promociones y novedades de StideGym por WhatsApp.

6.3. **Requisitos de las políticas de WhatsApp Business** que hay que cumplir. Revisar contra la versión vigente de la *WhatsApp Business Messaging Policy* y de las *WhatsApp Business Terms* antes de lanzar, porque Meta las cambia con frecuencia:
- El opt-in debe dejar claro que el usuario va a recibir mensajes **por WhatsApp** y **de qué empresa**.
- Los mensajes iniciados por la empresa fuera de la ventana de atención de 24 horas solo se pueden enviar con **plantillas aprobadas** por Meta, en la categoría correcta (*utility* para pedidos, *marketing* para promociones).
- Hay que **respetar de inmediato las solicitudes de baja** y no mandar más mensajes, salvo la confirmación de la baja.
- No se puede pedir por WhatsApp el número completo de la tarjeta ni otros datos sensibles.
- Meta puede restringir la cuenta si hay muchos bloqueos o reportes.
- Hay que revisar si la política de comercio de Meta limita la venta de suplementos por WhatsApp o en el catálogo. «verificar».

6.4. **Constancia:** se guarda la fecha y hora, el número, el texto exacto de la casilla y la versión del formulario. [CONFIRMAR CON BACKEND: campos `whatsapp_opt_in`, `whatsapp_opt_in_at`, `whatsapp_opt_in_text_version` o equivalentes en Supabase]

6.5. **Baja:** responde «BAJA» al mensaje, escríbenos a [POR DEFINIR: correo] o bloquea el número. La baja no afecta a tu pedido. Seguirás recibiendo la información del pedido por correo. [CONFIRMAR CON BACKEND: que el webhook de la Cloud API procese «BAJA» y actualice el registro]

6.6. **Chat iniciado por ti:** si nos escribes con el botón de WhatsApp, te contestaremos en esa conversación. Eso no te suscribe a mensajes automáticos.

## 7. Tus derechos

Puedes pedirnos **acceso** a tus datos, que los **corrijamos**, que los **eliminemos** (salvo los que tengamos que conservar por ley, como las facturas) y **retirar tus consentimientos**. Escribe a [POR DEFINIR: correo de privacidad]. Te contestamos en [POR DEFINIR: X] días hábiles. «verificar con abogado» qué derechos reconoce la ley guatemalteca y en qué plazos, y si existe autoridad ante la que reclamar.

## 8. Seguridad

Usamos conexión cifrada (HTTPS), controles de acceso a la base de datos [CONFIRMAR CON BACKEND: Row Level Security activada en Supabase; claves de servicio solo en el servidor] y proveedores de pago certificados [POR DEFINIR: confirmar si la pasarela es PCI DSS]. Ningún sistema es 100 % seguro. Si hay un incidente que afecte a tus datos, te avisaremos cuando corresponda. «verificar con abogado» si hay obligación legal de notificar.

## 9. Cookies

[CONFIRMAR CON BACKEND: lista de cookies y almacenamiento local (carrito en localStorage, sesión de la pasarela, analítica)]. Si solo hay cookies técnicas, basta con informarlo. Si hay analítica o publicidad (p. ej. el píxel de Meta), hay que valorar un banner de consentimiento. «verificar con abogado».

## 10. Cambios

Publicaremos cualquier cambio en esta página e indicaremos la fecha. Si el cambio es importante, te avisaremos por correo.
