# Plantillas de WhatsApp y mensajes prellenados: Tienda StideGym

Versión 0.1 · 29 de noviembre de 2026 · Contenido y SEO, Koda Studio.
**Estado: BORRADOR.** Antes de enviar las plantillas a Meta: aprobación del titular del gimnasio (`cronograma-y-flujo.md` §3.5) y revisión de Legal de los textos que hablan de pagos y de la baja (`catalogo-propuesto.md` §7).

Base: `docs/operaciones/cronograma-y-flujo.md` §3.4 a §3.6 (opción A: número dedicado para la API y número aparte para consultas), `docs/desarrollo/seguridad.md` S-23 a S-26 (opt-in, «BAJA», variables), `docs/legal/aviso-de-privacidad.md` §6, `docs/diseno/ux.md` §1.3 y `docs/diseno/marca.md` §2.

Marcadores que se sustituyen **antes** de enviar las plantillas a aprobación (son texto fijo, no variables): `[DOMINIO]`, `[NÚMERO DE CONSULTAS]` (formato `502XXXXXXXX` en los enlaces y `+502 XXXX XXXX` en el texto), `[HORARIO DE ATENCIÓN]`, `[DIRECCIÓN DEL GIMNASIO]`, `[ENLACE DE MAPA]`, `[DÍAS DE RESGUARDO]`.

---

## 1. Reglas para que Meta las apruebe como «utilidad»

Revisar contra las pautas vigentes de Meta antes de enviarlas **[VERIFICAR]**: las cambia a menudo.

1. **Solo información del pedido.** Nada de ofertas, descuentos, «siga comprando», productos recomendados ni emojis de celebración. Si una plantilla de utilidad tiene tono promocional, Meta la reclasifica como marketing o la rechaza (`cronograma-y-flujo.md` §3.5).
2. **Idioma:** `es` (español). Si el WhatsApp Manager solo ofrece variantes regionales, `es_MX` (`cronograma-y-flujo.md` §3.5).
3. **Variables numeradas** `{{1}}`, `{{2}}`… en orden, cada una con un ejemplo. El cuerpo no empieza ni termina con una variable y no hay dos variables seguidas sin texto entre ellas.
4. **Límites:** encabezado de texto, 60 caracteres; cuerpo, 1024; pie, 60 y sin variables; texto de botón, 25.
5. **Botón de URL:** la parte variable solo puede ir al final de la URL y el dominio es fijo.
6. **Contenido de las variables** (`seguridad.md` S-26): sale de la base de datos, recortado a su longitud máxima. Nunca lleva texto ni URL que haya escrito el cliente, ni el motivo de rechazo que venga en una URL (`seguridad.md` S-36).
7. **Solo se envían con opt-in registrado** y sin baja en `whatsapp_bajas` (`seguridad.md` S-23). Cada plantilla se envía como máximo una vez por pedido (S-25).
8. **Tono:** «usted», frases cortas, sin exclamaciones ni mayúsculas sostenidas (`marca.md` §2).

Pie común para las plantillas al cliente (44 caracteres), coherente con `aviso-de-privacidad.md` §6.5:

> Para dejar de recibir avisos, responda BAJA.

---

## 2. Plantillas para aprobación

### 2.1 `pedido_confirmado`

| Campo | Valor |
|---|---|
| Nombre | `pedido_confirmado` |
| Categoría | Utility (utilidad) |
| Idioma | `es` |
| Cuándo se envía | Cuando el webhook firmado de Recurrente marca el pedido como PAGADO (`cronograma-y-flujo.md` §4.1). Nunca desde la página de confirmación |
| Encabezado (texto) | Pedido confirmado |

**Cuerpo:**

```
Hola, {{1}}. Recibimos el pago de su pedido n.º {{2}} en la Tienda StideGym.

Total pagado: {{3}}
Entrega: {{4}}

Ya estamos preparando su pedido. Le avisaremos por este medio cuando esté listo o cuando salga a su dirección.

Este número solo envía avisos. Si tiene una consulta, escríbanos al +502 [NÚMERO DE CONSULTAS] con su número de pedido.
```

**Pie:** Para dejar de recibir avisos, responda BAJA.

**Botón:** URL estática · texto «Escribir a consultas» (20) · `https://wa.me/[NÚMERO DE CONSULTAS]`

| Variable | Contenido | Ejemplo para Meta |
|---|---|---|
| `{{1}}` | Primer nombre del cliente (máx. 30 caracteres) | Ana |
| `{{2}}` | Número de pedido | 1024 |
| `{{3}}` | Total con formato `es-GT` | Q630.00 |
| `{{4}}` | Método de entrega: «Envío a domicilio» o «Recoger en el gimnasio» | Recoger en el gimnasio |

**Ejemplo completo:** «Hola, Ana. Recibimos el pago de su pedido n.º 1024 en la Tienda StideGym. Total pagado: Q630.00. Entrega: Recoger en el gimnasio. Ya estamos preparando su pedido…»

> Opcional, si backend lo confirma: un segundo botón «Ver mi pedido» con URL dinámica `https://[DOMINIO]/compra/confirmacion/?t={{1}}`, donde la variable es el `token_consulta` del pedido (`seguridad.md`, caduca a los 30 días). [CONFIRMAR CON BACKEND] que la página de confirmación pueda consultar el estado con ese token.

---

### 2.2 `pedido_listo_retiro`

| Campo | Valor |
|---|---|
| Nombre | `pedido_listo_retiro` |
| Categoría | Utility |
| Idioma | `es` |
| Cuándo se envía | Cuando el encargado marca el pedido como LISTO_RETIRO en el panel |
| Encabezado (texto) | Pedido listo para recoger |

**Cuerpo:**

```
Hola, {{1}}. Su pedido n.º {{2}} ya está listo para recoger en la recepción de StideGym.

Dirección: [DIRECCIÓN DEL GIMNASIO]
Horario de retiro: {{3}}

Al llegar, indique su número de pedido. Guardamos su pedido durante [DÍAS DE RESGUARDO] días.
```

**Pie:** Para dejar de recibir avisos, responda BAJA.

**Botón:** URL estática · texto «Cómo llegar» (11) · `[ENLACE DE MAPA]` (enlace de Google Maps del gimnasio).

| Variable | Contenido | Ejemplo |
|---|---|---|
| `{{1}}` | Primer nombre | Ana |
| `{{2}}` | Número de pedido | 1024 |
| `{{3}}` | Horario de retiro (texto del panel) | lunes a sábado, de 6:00 a 20:00 |

> Pendiente del gimnasio (`ux.md` §5.11): cómo se identifica al cliente al recoger (solo número de pedido, o también nombre o documento) y cuántos días se guarda el pedido. Si se pide documento, la frase cambia a «Al llegar, indique su número de pedido y presente un documento de identificación».
> El horario `{{3}}` es variable porque puede cambiar (feriados). Si siempre es el mismo, se puede fijar en el texto y quitar la variable.

---

### 2.3 `pedido_enviado`

| Campo | Valor |
|---|---|
| Nombre | `pedido_enviado` |
| Categoría | Utility |
| Idioma | `es` |
| Cuándo se envía | Cuando el encargado marca el pedido como ENVIADO y registra la guía |
| Encabezado (texto) | Pedido enviado |

**Cuerpo:**

```
Hola, {{1}}. Su pedido n.º {{2}} salió hacia su dirección con {{3}}.

Número de guía: {{4}}

La empresa de mensajería puede llamarle para coordinar la entrega. Si tiene una consulta, escríbanos al +502 [NÚMERO DE CONSULTAS] con su número de pedido.
```

**Pie:** Para dejar de recibir avisos, responda BAJA.

**Botón:** URL dinámica · texto «Rastrear envío» (14) · `https://[DOMINIO DE RASTREO DEL COURIER]/[RUTA]{{1}}`, con el número de guía como variable.

| Variable | Contenido | Ejemplo |
|---|---|---|
| `{{1}}` | Primer nombre | Ana |
| `{{2}}` | Número de pedido | 1024 |
| `{{3}}` | Nombre de la empresa de mensajería | [COURIER] (p. ej. el que elija el gimnasio) |
| `{{4}}` | Número de guía | GT123456789 |
| Botón `{{1}}` | Número de guía | GT123456789 |

> El courier no está elegido (`cronograma-y-flujo.md` §2, punto 16). Si no tiene página de rastreo con la guía en la URL, se quita el botón. Si se trabaja con varios couriers, hace falta una plantilla por courier (el dominio del botón es fijo) o quitar el botón.
> Opcional: añadir el plazo estimado como variable `{{5}}` («Plazo estimado: {{5}}.») cuando el gimnasio defina los plazos.

---

### 2.4 `pago_no_completado`

| Campo | Valor |
|---|---|
| Nombre | `pago_no_completado` |
| Categoría | Utility **[VERIFICAR]** (ver nota) |
| Idioma | `es` |
| Cuándo se envía | Solo cuando la pasarela informa de un rechazo explícito del pago de un pedido con opt-in. Una vez por pedido. **No** se envía por pagos abandonados ni por pedidos que expiran |
| Encabezado | Sin encabezado |

**Cuerpo:**

```
Hola, {{1}}. El pago de su pedido n.º {{2}} en la Tienda StideGym no se completó. No se hizo ningún cobro a su tarjeta.

Si quiere intentarlo de nuevo, vuelva a la tienda desde el mismo dispositivo: su carrito sigue guardado. Nunca le pediremos los datos de su tarjeta por WhatsApp.
```

**Pie:** Para dejar de recibir avisos, responda BAJA.

**Botones:**
1. URL estática · «Pedir ayuda» (11) · `https://wa.me/[NÚMERO DE CONSULTAS]`
2. URL estática · «Volver al carrito» (17) · `https://[DOMINIO]/carrito/`

| Variable | Contenido | Ejemplo |
|---|---|---|
| `{{1}}` | Primer nombre | Ana |
| `{{2}}` | Número de pedido | 1024 |

> **Decisión pendiente (Titular + DEV + Legal).** Esta plantilla contradice `cronograma-y-flujo.md` §4.3, que dice que con el pago rechazado «no se envía WhatsApp». Hay que decidir si se envía.
> - **A favor:** el cliente sabe que no se le cobró y tiene a quién pedir ayuda.
> - **En contra:** Meta puede clasificar un aviso de pago fallido como marketing si lo lee como recuperación de carrito, y así se cobra más caro. Además, es un formato muy usado en estafas («su pago falló, haga clic aquí»).
> - Por eso el texto no lleva enlace de pago, no menciona el motivo del rechazo (`seguridad.md` S-36), dice que nunca pediremos datos de tarjeta y lleva a páginas propias.
> - **[VERIFICAR]** que Recurrente envíe un evento de rechazo por webhook. Si solo hay abandono, esta plantilla no se usa.
> - El carrito vive en `localStorage` (`ux.md` §2.4): solo sigue guardado en el mismo navegador. Por eso dice «desde el mismo dispositivo».

---

### 2.5 Respuesta automática del número de avisos (opción A)

Con la opción A, si el cliente responde a un aviso, el mensaje llega al webhook y nadie lo lee (`cronograma-y-flujo.md` §3.4 y riesgo R13). `whatsapp-webhook` contesta con este mensaje.

| Campo | Valor |
|---|---|
| Tipo | **Mensaje de servicio dentro de la ventana de 24 horas**, no plantilla. El cliente acaba de escribir, así que se puede responder con texto libre sin aprobación de Meta **[VERIFICAR]** la política vigente. Si se quiere enviar fuera de esa ventana, se registraría como plantilla de utilidad con el mismo texto |
| Formato | Mensaje interactivo con botón de llamada a la acción (URL), o texto simple con el enlace si no se usan interactivos |
| Idioma | `es` |
| Frecuencia | Como máximo una vez cada 24 horas por número, para no entrar en bucle con respuestas automáticas del otro lado |
| Excepciones | Si el texto entrante es «BAJA» (normalizado, `seguridad.md` S-23), no se envía esto: se envía la confirmación de baja (2.6). A un número en `whatsapp_bajas` no se le responde nada salvo que vuelva a dar su consentimiento |

**Texto:**

```
Hola. Este número solo envía avisos automáticos de los pedidos de la Tienda StideGym y no recibe consultas.

Para hablar con una persona, escríbanos al +502 [NÚMERO DE CONSULTAS]. Atendemos [HORARIO DE ATENCIÓN].

Si no quiere recibir más avisos, responda BAJA.
```

**Botón (URL):** «Escribir a consultas» (20) · `https://wa.me/[NÚMERO DE CONSULTAS]?text=Hola%2C%20respond%C3%AD%20a%20un%20aviso%20de%20pedido%20de%20la%20Tienda%20StideGym.%20Tengo%20una%20consulta%3A`

(Mensaje prellenado: «Hola, respondí a un aviso de pedido de la Tienda StideGym. Tengo una consulta:»)

Además, el webhook avisa al gimnasio de que un cliente escribió al número de avisos (`cronograma-y-flujo.md` §3.6 punto 5), sin copiar el texto del cliente en el aviso.

---

### 2.6 Confirmación de baja

No estaba en la lista, pero `seguridad.md` S-23 exige enviar **una** confirmación al procesar «BAJA». Es un mensaje de servicio (respuesta dentro de la ventana de 24 h).

```
Listo. No le enviaremos más avisos de pedidos por WhatsApp a este número. Seguirá recibiendo la información de sus pedidos por correo.
```

Coincide con `aviso-de-privacidad.md` §6.5 («La baja no afecta a tu pedido. Seguirás recibiendo la información del pedido por correo»).

### 2.7 `nuevo_pedido_interno` (al gimnasio)

Tampoco estaba en la lista, pero figura en `cronograma-y-flujo.md` §3.5 y en T13 (`plan.md`). Se propone para enviarla junto con las demás.

| Campo | Valor |
|---|---|
| Categoría | Utility |
| Idioma | `es` |
| Destinatario | Número de avisos del gimnasio (`cronograma-y-flujo.md` §2, punto 18) |

```
Nuevo pedido pagado en la tienda en línea: n.º {{1}}.

Total: {{2}}
Entrega: {{3}}

Revise el detalle en el panel para prepararlo.
```

**Botón:** URL estática · «Abrir el panel» (14) · `https://[DOMINIO]/admin/`

Ejemplos: `{{1}}` 1024 · `{{2}}` Q630.00 · `{{3}}` Envío a domicilio. Sin teléfono ni dirección del cliente (`seguridad.md` S-26).

---

## 3. Mensaje de bienvenida de WhatsApp Business (corrección de `catalogo-propuesto.md` §6.4)

Es el mensaje de bienvenida que se configura en la app WhatsApp Business del **número de consultas**. No es una plantilla de la API. Propuesta para sustituir el texto actual, que usa «tú»; no se ha editado `catalogo-propuesto.md`.

**Texto actual:**
> Hola, bienvenido a la Tienda StideGym. Para recomendarte un producto, cuéntanos tu objetivo: subir de peso, ganar músculo, definir o bienestar general. Si tienes alguna condición de salud, consulta antes a tu médico.

**Propuesta:**
> Hola, le damos la bienvenida a la Tienda StideGym. Para recomendarle un producto, cuéntenos su objetivo: ganar masa, definir, energía para entrenar o bienestar general. Le orientamos sobre productos; no damos consejo médico ni nutricional. Si tiene alguna condición de salud, toma medicamentos, está embarazada o en periodo de lactancia, consulte antes a su médico.

Cambios:
- «Usted» en todo el texto (`marca.md` §2, `ux.md`).
- «Le damos la bienvenida» en lugar de «bienvenido», que no sirve para todos los clientes.
- Los objetivos son los de la tienda (`ux.md` §2.1). Se quitan «subir de peso» y «ganar músculo», que se leen como resultados.
- Se añade el límite de `catalogo-propuesto.md` §6.4 (sin consejo médico ni nutricional) y los casos en que hay que consultar al médico.
- Lo revisa Legal, como indica el catálogo.

**Otro texto con «tú» en `catalogo-propuesto.md` §6.0** (mensaje central de lanzamiento): «Tu suplementación, en la tienda de tu gimnasio: StideGym, ahora en línea». Propuesta: **«Su suplementación, en la tienda de su gimnasio: StideGym, ahora en línea.»**

---

## 4. Mensajes prellenados de `wa.me` (revisión de `ux.md` §1.3)

Van al **número de consultas**. Los escribe el cliente, así que hablan desde el cliente a la tienda. Revisión:

- La tienda es «ustedes»: se unifica a «¿Me pueden…?» (el texto actual mezcla «¿Me puede…?» y «¿Me pueden…?»).
- Cada mensaje nombra la Tienda StideGym al principio o se deduce del contexto, para que el encargado sepa de dónde viene.
- Terminan en pregunta o en dos puntos, para que el cliente solo tenga que enviarlo o completar una línea.
- Los valores entre corchetes salen del estado de la página o del servidor, nunca de parámetros de la URL que pueda escribir un tercero (`seguridad.md` S-36). Todo se codifica con `encodeURIComponent`.

| Contexto | Mensaje actual (`ux.md`) | Mensaje revisado |
|---|---|---|
| General (botón flotante, ayuda) | Hola, le escribo desde la tienda en línea de StideGym. Tengo una consulta: | Hola, les escribo desde la tienda en línea de StideGym. Tengo una consulta: |
| Banda «¿No sabe qué le conviene?» | (usa el general) | Hola, quisiera una recomendación de la Tienda StideGym. Mi objetivo es: |
| Ficha | Hola, me interesa [Producto], [Tamaño], sabor [Sabor] ([Precio]). ¿Me puede dar más información? [URL] | Hola, me interesa [Producto], [Tamaño], sabor [Sabor] ([Precio]). ¿Me pueden dar más información? [URL] |
| Ficha sin variante elegida | Hola, me interesa [Producto]. ¿Me puede dar más información? [URL] | Hola, me interesa [Producto]. ¿Me pueden dar más información? [URL] |
| Sin stock («Avisarme por WhatsApp») | Hola, quisiera saber cuándo vuelve a haber [Producto], [Tamaño], sabor [Sabor]. [URL] | Hola, quisiera saber cuándo vuelve a haber [Producto], [Tamaño], sabor [Sabor]. ¿Me avisan cuando llegue? [URL] |
| Catálogo sin resultados | (usa el general) | Hola, busco un producto que no encontré en la tienda en línea de StideGym: |
| Búsqueda sin resultados | (usa el general) | Hola, busqué «[término]» en la tienda en línea de StideGym y no lo encontré. ¿Lo tienen? |
| Producto inexistente | (usa el general) | Hola, intenté ver un producto que ya no está en la tienda en línea de StideGym. ¿Me pueden ayudar? [URL] |
| Carrito | Hola, tengo una consulta sobre mi carrito: [n] × [Producto] [Tamaño] [Sabor]; … Total: [Total]. ¿Me puede ayudar? | Hola, tengo una consulta sobre mi carrito en la Tienda StideGym: [n] × [Producto] [Tamaño] [Sabor]; … Total: [Total]. ¿Me pueden ayudar? |
| Checkout (envío y revisión) | Hola, estoy por completar mi compra en línea (total [Total]) y tengo una duda: | Hola, estoy por completar mi compra en la tienda en línea de StideGym (total [Total]) y tengo una duda: |
| Error al crear el pago (`ux.md` §2.6) | (no tiene) | Hola, no pude iniciar el pago de mi compra en la tienda en línea de StideGym (total [Total]). ¿Me pueden ayudar? |
| Confirmación | Hola, hice el pedido n.º [Pedido]. Tengo una consulta: | Hola, hice el pedido n.º [Pedido] en la Tienda StideGym. Tengo una consulta: |
| Pago no completado | Hola, intenté pagar el pedido n.º [Pedido] y no se completó. ¿Me pueden ayudar? | Hola, intenté pagar el pedido n.º [Pedido] en la Tienda StideGym y no se completó. ¿Me pueden ayudar? |

Notas:

- **Búsqueda:** `[término]` lo escribió el propio cliente en esta sesión; se recorta a 60 caracteres. No se toma de un parámetro de URL que llegue de fuera.
- **Pago no completado:** `ux.md` §1.2 pide incluir «el motivo, si la pasarela lo devuelve». Recomendamos **no** incluirlo en el mensaje, o incluirlo solo si sale del estado verificado en el servidor (`seguridad.md` H8 y S-36). El encargado ve el motivo en el panel de la pasarela.
- **Carrito largo:** se mantiene la regla de `ux.md` (más de unos 1500 caracteres: primeras 10 líneas y «y [n] productos más»).
- La respuesta a estos mensajes la da una persona. Las respuestas rápidas del encargado siguen el mismo límite: orientan sobre productos y no dan consejo médico ni nutricional (`catalogo-propuesto.md` §6.4).
