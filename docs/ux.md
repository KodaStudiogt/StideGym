# Tienda en línea del gimnasio: UX y sistema de diseño base

Versión 0.1. Fecha: 29 de noviembre de 2026. Responsable: diseño UI/UX, Koda Studio.

Tienda: **StideGym** (Guatemala). Este documento define la estructura, los recorridos, las pantallas y el sistema de diseño de la tienda. **No define la marca.** El logotipo, los colores y las tipografías de StideGym no han llegado, así que todo lo que depende de la marca aparece como token con valor `por definir`. Las medidas que no dependen de la marca (espaciado, radios, tamaños, alturas de control, rejilla) ya quedan fijadas.

Supuestos de partida:

- El sitio es estático (HTML + CSS + ES modules, sin build), se diseña primero para móvil y se valida a 375 px y a 1440 px.
- El pago con tarjeta se hace en un checkout alojado de la pasarela. La tienda nunca muestra ni recibe campos de tarjeta.
- WhatsApp Business se abre con un enlace `https://wa.me/<número>?text=<mensaje codificado>` en una pestaña nueva.
- La moneda es el quetzal. El formato de precio es `Intl.NumberFormat('es-GT', { style: 'currency', currency: 'GTQ' })`, que da `Q1,250.00`.
- La tienda trata al cliente de «usted» en todos los textos.

Base visual: se toman de `KodaStudio/documentacion/DESIGN.md` las reglas estructurales (bandas de color a sangre, etiquetas monoespaciadas en mayúsculas, titulares grandes y centrados en las bandas, radios de 12 px como máximo, sin sombras, sin degradados, sin glassmorphism). La paleta de Shelby y la de Koda (linen, plum, bronze) **no** se usan: la tienda llevará la marca del gimnasio. Para una tienda hay tres excepciones a esa guía, y son deliberadas:

1. **Hay fotografía de producto.** La guía prohíbe fotos, pero en una tienda de suplementos el cliente necesita ver el envase, la etiqueta y la tabla nutricional.
2. **El contenido operativo va alineado a la izquierda.** Solo el hero y los titulares de banda se centran. Las listas, las fichas, los formularios y el carrito se alinean a la izquierda para que se lean bien.
3. **El display es más pequeño.** La guía lo pone a 95 px; aquí queda en 72 px en escritorio y 40 px en móvil, para que los productos aparezcan antes de hacer scroll.

---

## 1. Mapa del sitio y recorrido de compra

### 1.1 Mapa del sitio

```
/                                   Inicio
/tienda/                            Catálogo completo (todas las categorías)
/tienda/?categoria=proteinas        Catálogo filtrado (la URL guarda los filtros)
  ├─ categorías: proteinas · creatinas · pre-entrenos · aminoacidos · vitaminas · quemadores · snacks · accesorios   (lista por confirmar con el gimnasio)
  └─ filtros por URL: categoria, objetivo, marca, precio, orden
/producto/<slug>/                   Ficha de producto
/carrito/                           Carrito
/compra/envio/                      Paso 1: datos de contacto, entrega y facturación
/compra/revision/                   Paso 2: revisión del pedido y salida a la pasarela
  → checkout alojado de la pasarela (fuera del sitio)
/compra/confirmacion/               Regreso con pago aprobado
/compra/pago-no-completado/         Regreso con pago cancelado o rechazado
/ayuda/                             Preguntas frecuentes
/ayuda/envios-y-devoluciones/
/terminos/  /privacidad/
/404.html
```

Navegación principal: Inicio · Tienda (con las categorías desplegadas) · Objetivos · Ayuda. Navegación de pie: categorías, ayuda, legales, horario, dirección del gimnasio, WhatsApp y redes sociales.

Los filtros viven en la URL (`?categoria=proteinas&objetivo=ganar-masa&marca=x&precio=200-400&orden=precio-asc`). Así se pueden compartir por WhatsApp y el botón Atrás del navegador funciona.

### 1.2 Recorrido de compra y lugar de WhatsApp en cada paso

| # | Paso | Qué hace el cliente | Acción principal | WhatsApp: dónde y con qué mensaje |
|---|------|---------------------|------------------|-----------------------------------|
| 1 | Inicio | Entra por un objetivo, por una categoría o por un destacado | «Ver tienda» | Botón flotante y una banda «¿No sabe qué le conviene? Escríbanos» con un mensaje general |
| 2 | Categoría / catálogo | Filtra y compara | Abrir una tarjeta | Botón flotante con un mensaje general. Si no hay resultados, el estado vacío ofrece WhatsApp |
| 3 | Ficha | Elige tamaño, sabor y cantidad | «Agregar al carrito» | Botón secundario «Consultar por WhatsApp» debajo de la acción principal, con producto, tamaño, sabor, precio y URL. Sin stock: «Avisarme por WhatsApp». El botón flotante también está |
| 4 | Agregado | Ve la confirmación | «Ver carrito» o «Seguir comprando» | No aparece (para no competir con la decisión) |
| 5 | Carrito | Revisa y ajusta | «Continuar con la compra» | Enlace «¿Dudas con su pedido? Escríbanos por WhatsApp» debajo del resumen, con las líneas y el total. El botón flotante también está |
| 6 | Datos de envío | Llena el formulario | «Continuar a revisión» | **El botón flotante se oculta** (taparía campos y el teclado). Queda un enlace de texto en la cabecera del paso: «¿Necesita ayuda? WhatsApp» |
| 7 | Revisión y pago | Confirma y sale a la pasarela | «Pagar con tarjeta» | El mismo enlace de cabecera, con un mensaje que incluye el total |
| 8a | Confirmación | Recibe el número de pedido | «Seguir comprando» | Bloque «¿Preguntas sobre su pedido?» con el número de pedido en el mensaje. El botón flotante vuelve |
| 8b | Pago no completado | Entiende que no hubo cobro | «Intentar de nuevo» | Acción secundaria «Pedir ayuda por WhatsApp», con el número de pedido y el motivo, si la pasarela lo devuelve |

### 1.3 Mensajes prellenados de WhatsApp

Los valores entre corchetes se reemplazan y luego todo se codifica con `encodeURIComponent`. Cada mensaje cabe en una línea de vista previa y termina en pregunta, para que el cliente solo tenga que enviarlo.

| Contexto | Mensaje |
|----------|---------|
| General | `Hola, le escribo desde la tienda en línea de StideGym. Tengo una consulta:` |
| Ficha | `Hola, me interesa [Producto], [Tamaño], sabor [Sabor] ([Precio]). ¿Me puede dar más información? [URL]` |
| Ficha sin variante elegida | `Hola, me interesa [Producto]. ¿Me puede dar más información? [URL]` |
| Sin stock | `Hola, quisiera saber cuándo vuelve a haber [Producto], [Tamaño], sabor [Sabor]. [URL]` |
| Carrito | `Hola, tengo una consulta sobre mi carrito: [n] × [Producto] [Tamaño] [Sabor]; … Total: [Total]. ¿Me puede ayudar?` |
| Checkout | `Hola, estoy por completar mi compra en línea (total [Total]) y tengo una duda:` |
| Confirmación | `Hola, hice el pedido n.º [Pedido]. Tengo una consulta:` |
| Pago no completado | `Hola, intenté pagar el pedido n.º [Pedido] y no se completó. ¿Me pueden ayudar?` |

Si el mensaje del carrito pasa de unos 1500 caracteres, se recorta a las primeras 10 líneas y se añade «y [n] productos más».

---

## 2. Especificación de pantallas

### 2.0 Rejilla y elementos comunes

| | Móvil (375 px) | Escritorio (1440 px) |
|---|---|---|
| Contenedor | Ancho completo, margen lateral `--space-16` | `--container-max` 1200 px centrado, margen mínimo `--space-32` |
| Columnas | 4 columnas, separación `--space-12` | 12 columnas, separación `--space-24` |
| Cabecera | 56 px de alto: menú (44×44) · logo · buscar (44×44) · carrito (44×44 con contador) | 72 px: logo · navegación en etiquetas mono · buscar · carrito |
| Rejilla de productos | 2 columnas de unos 165 px, separación `--space-12` | 3 columnas de 280 px con la barra de filtros (280 px + `--space-32`); 4 columnas en Inicio |
| Padding de banda | `--space-56` arriba y abajo | `--space-80` a `--space-120` |
| WhatsApp flotante | 56×56, a `--space-16` del borde derecho y del inferior + `env(safe-area-inset-bottom)` | 56×56, a `--space-32` de los bordes |

La cabecera es fija arriba, con una línea de 1 px en `--color-border` y sin sombra. El contador del carrito muestra un número de 0 a 99 («99+» desde 100) y no se muestra cuando el carrito está vacío.

**Pie** (banda `--color-band-dark`): cuatro grupos en escritorio y un acordeón en móvil. Los grupos son Tienda, Ayuda, Gimnasio (dirección, horario, mapa enlazado) y Legal. Al final van los métodos de pago (logos de tarjetas en monocromo) y «© [año] StideGym».

### 2.1 Inicio

Orden de bloques. Cada bloque es una banda a sangre.

1. **Hero** (`band--dark`). Etiqueta mono «TIENDA EN LÍNEA · STIDEGYM», titular display centrado (texto de la marca, por ejemplo «Suplementos para su entrenamiento») y una línea de cuerpo: «Envíos a toda Guatemala. Pague con tarjeta de forma segura.» La acción principal es «Ver tienda». La secundaria, en estilo fantasma, es «Elegir por objetivo». Va sin foto de fondo; si la marca aporta una foto del gimnasio, se coloca debajo del texto y nunca detrás.
2. **Compre por objetivo** (`band--light`). Cuatro bloques: Ganar masa · Definir · Energía · Recuperación. En móvil van en una cuadrícula de 2×2 (alto mínimo de 120 px cada uno) y en escritorio en una fila de 4. Cada bloque lleva una etiqueta mono («OBJETIVO 01»), un nombre a `--text-h3` y una línea de descripción. Cada uno enlaza a `/tienda/?objetivo=…`.
3. **Categorías** (`band--light-alt`). Una lista con desplazamiento horizontal en móvil (tarjetas de 140 px, con la siguiente asomando) y una cuadrícula de 4 en escritorio. Cada tarjeta lleva la imagen de la categoría y su nombre.
4. **Destacados** (`band--light`). Etiqueta «LO MÁS PEDIDO», titular centrado y entre 4 y 8 tarjetas de producto (2 columnas en móvil, 4 en escritorio). Al final, «Ver todos los productos».
5. **Por qué comprar aquí** (`band--dark`). Tres puntos con etiqueta mono, que se confirman con el gimnasio: «Productos originales», «Envío a toda Guatemala», «Asesoría por WhatsApp».
6. **WhatsApp** (`band--accent`). Titular centrado «¿No sabe qué le conviene?», una línea: «Cuéntenos su objetivo y le recomendamos.» y el botón «Escribir por WhatsApp».
7. Pie.

Estados:

- Cargando destacados: 4 tarjetas esqueleto (bloques en `--color-skeleton`, sin animación si el sistema pide `prefers-reduced-motion`).
- Error al cargar destacados: la banda se oculta entera. Inicio sigue sirviendo sin ella.

### 2.2 Catálogo / categoría

**Móvil, de arriba abajo:**

1. Migas: «Inicio / Tienda / Proteínas» (texto a 16 px, cada enlace con 44 px de alto táctil).
2. Título a `--text-h1`, alineado a la izquierda, y el conteo «24 productos» en `--color-text-muted`.
3. Barra fija bajo la cabecera, de 56 px: botón «Filtrar» (con el número de filtros activos, por ejemplo «Filtrar (2)») y un selector «Ordenar». Cada uno ocupa la mitad del ancho y mide 44 px de alto.
4. Chips de filtros activos con desplazamiento horizontal: «Ganar masa ×», «Q200 a Q400 ×» y al final «Quitar todo».
5. Rejilla de 2 columnas.
6. Paginación por «Cargar más productos», de 12 en 12. Debajo, el texto «Mostrando 12 de 24».

**Escritorio:** barra lateral de filtros de 280 px a la izquierda, siempre visible. El título, el conteo y «Ordenar por» van alineados en la misma fila encima de la rejilla de 3 columnas. Los chips activos van debajo del título.

**Filtros:**

| Grupo | Control | Opciones |
|-------|---------|----------|
| Categoría | Casillas | Lista de categorías, cada una con su conteo «(12)» |
| Objetivo | Casillas | Ganar masa · Definir · Energía · Recuperación |
| Marca | Casillas. Con más de 6 marcas se muestran las 6 primeras y el botón «Ver más marcas» | Por definir con el catálogo |
| Precio | Botones de opción (rangos fijos, sin deslizador, más accesibles) | Menos de Q200 · Q200 a Q400 · Q400 a Q700 · Más de Q700 (rangos por ajustar a los precios reales) |
| Disponibilidad | Interruptor | «Solo productos disponibles» (encendido por defecto) |

Lógica: dentro de un grupo, las opciones se suman (O); entre grupos, se restringen (Y). Las opciones que dejarían 0 resultados se muestran deshabilitadas, con «(0)».

En móvil, los filtros se abren en una hoja a pantalla completa: título «Filtrar», botón cerrar de 44×44, los grupos en acordeones (Categoría y Objetivo abiertos al inicio) y un pie fijo con «Limpiar» y «Ver 24 productos». El número de ese botón se actualiza en cada cambio. En escritorio, los filtros se aplican al momento.

Ordenar: Recomendados (por defecto) · Precio: de menor a mayor · Precio: de mayor a menor · Novedades.

Estados:

| Estado | Qué se ve |
|--------|-----------|
| Cargando | 6 tarjetas esqueleto en móvil y 9 en escritorio. Los filtros ya están visibles |
| Sin resultados | Título «No encontramos productos con esos filtros», cuerpo «Pruebe quitando algún filtro o escríbanos y le ayudamos a encontrarlo.», botones «Quitar filtros» (principal) y «Preguntar por WhatsApp» (secundario) |
| Categoría vacía | «Pronto tendremos productos en esta categoría.» y el enlace «Ver toda la tienda» |
| Error | «No pudimos cargar los productos. Revise su conexión e intente de nuevo.» y el botón «Intentar de nuevo» |
| Producto sin stock en la rejilla | Solo aparece si el cliente apaga «Solo productos disponibles». La tarjeta lleva la insignia «AGOTADO», la imagen al 60 % de opacidad y el nombre y el precio con contraste completo |

### 2.3 Ficha de producto

**Móvil, de arriba abajo:**

1. Migas.
2. Galería 1:1 a ancho completo, con desplazamiento horizontal por imágenes, puntos indicadores (cada uno con 44 px de área táctil) y el contador «1 / 4». Sin autoplay.
3. Etiqueta mono con la marca («OPTIMUM NUTRITION»), nombre a `--text-h1` y una línea de resumen («24 g de proteína por porción»: un dato del producto, nunca una promesa de salud).
4. Precio a `--text-price-lg`. Cambia con el tamaño. Si hay oferta, el precio anterior va tachado y en `--color-text-muted`, con el texto oculto «Precio anterior».
5. **Tamaño**: selector en mosaicos (ver componente 4.6), por ejemplo «2 lb · 28 porciones», «5 lb · 71 porciones».
6. **Sabor**: selector en chips, por ejemplo «Chocolate», «Vainilla», «Fresa». Debajo de la leyenda se lee el sabor elegido: «Sabor: Chocolate».
7. Disponibilidad: «Disponible», o «Quedan 3 unidades» cuando quedan 5 o menos, siempre con icono y texto.
8. **Cantidad**: el contador (componente 4.7).
9. Acción principal «Agregar al carrito», a ancho completo y 52 px de alto.
10. Acción secundaria «Consultar por WhatsApp», a ancho completo y 48 px, en estilo fantasma con el glifo de WhatsApp.
11. Tres líneas de confianza con icono: «Envío a toda Guatemala en [plazo]», «Pago seguro con tarjeta», «Producto original». El texto lo confirma el gimnasio.
12. Acordeones (Descripción abierto al inicio): Descripción · Información nutricional (imagen de la tabla y la tabla en texto) · Modo de uso · Advertencias · Envíos y devoluciones.
13. «También le puede interesar»: 4 tarjetas en desplazamiento horizontal.

**Barra fija inferior en móvil:** aparece cuando el botón «Agregar al carrito» sale de la vista. Mide 72 px + el área segura y muestra el precio, la variante en mono pequeño («5 LB · CHOCOLATE») y el botón «Agregar». Con la barra visible, el WhatsApp flotante sube a 72 + 16 px del borde inferior.

**Escritorio:** dos columnas. La galería ocupa 7 columnas, con la imagen principal y las miniaturas de 72×72 debajo. La compra ocupa 5 columnas y es fija (`position: sticky`) mientras se recorre la galería. Los acordeones pasan a pestañas debajo, a ancho completo. No hay barra fija inferior.

**Reglas de variante:**

- Al entrar se preselecciona el tamaño más vendido o, si no hay dato, el primero, y el primer sabor disponible en ese tamaño.
- Si un sabor no existe en el tamaño elegido, no se muestra.
- Si existe pero está agotado, se muestra tachado, con el texto «Agotado» dentro del chip y `aria-disabled="true"`. Se puede enfocar (para poder anunciarlo), pero no se puede elegir.
- La URL refleja la variante (`?tamano=5lb&sabor=chocolate`) para que el enlace de WhatsApp lleve a la misma selección.

Estados:

| Estado | Qué se ve |
|--------|-----------|
| Cargando | Esqueleto de la galería (1:1) y de 4 líneas de texto. Los botones no aparecen hasta que hay datos |
| Variante sin stock | El botón principal cambia a «Avisarme por WhatsApp» y abre el mensaje «Sin stock». Arriba, el aviso «Este sabor y tamaño está agotado.» y la sugerencia «Pruebe otro sabor» si hay alternativas |
| Producto entero sin stock | La insignia «AGOTADO» junto al nombre. Los selectores se ven, pero las opciones están deshabilitadas. Acción principal: «Avisarme por WhatsApp» |
| Límite de cantidad | El contador no pasa del stock disponible (con un máximo de 10). Mensaje: «Puede agregar hasta 10 unidades por pedido.» o «Solo quedan 3 unidades.» |
| Producto inexistente | Título «Este producto ya no está disponible», el enlace «Ver productos similares» y el botón de WhatsApp |
| Error de carga | «No pudimos cargar este producto.» y el botón «Intentar de nuevo» |

**Al agregar al carrito:**

- En móvil se abre una hoja inferior con el título «Agregado a su carrito», una miniatura de 64×64, el nombre, la variante, la cantidad y el subtotal del carrito, y los botones «Ver carrito» (principal) y «Seguir comprando» (secundario). El foco pasa al título de la hoja.
- En escritorio aparece el mismo contenido en un panel lateral de 400 px.
- Mientras se procesa, el botón muestra «Agregando…» y queda deshabilitado, para evitar dobles clics.

### 2.4 Carrito

**Móvil:**

1. Título «Su carrito» y el conteo «(3 productos)».
2. Líneas. Cada una lleva una imagen de 80×80 y, a su lado, la marca (mono), el nombre (enlace a la ficha con la variante), la variante («5 lb · Chocolate»), el precio unitario, el contador compacto y el botón «Quitar» de 44×44 con el texto «Quitar». El subtotal de la línea va alineado a la derecha.
3. Resumen (componente 4.8).
4. Acción «Continuar con la compra», a ancho completo y fija abajo cuando el resumen no está en la vista.
5. El enlace a WhatsApp y las líneas de confianza.

**Escritorio:** las líneas ocupan 8 columnas y el resumen 4, fijo a la derecha.

Estados:

| Estado | Qué se ve |
|--------|-----------|
| Vacío | Título «Su carrito está vacío», cuerpo «Explore la tienda o elija por objetivo.», botón «Ver tienda» y los cuatro accesos por objetivo |
| Cambio de precio | Aviso arriba: «El precio de [Producto] cambió de Q450.00 a Q475.00. Revise su pedido antes de continuar.» |
| Se agotó un producto | La línea queda marcada «Agotado» y se excluye del total. Aviso: «[Producto] se agotó y lo quitamos del total. Puede quitarlo o consultarnos por WhatsApp.» El botón «Continuar» queda activo con el resto |
| Se redujo el stock | «Solo quedan 2 unidades de [Producto]; ajustamos la cantidad.» |
| Quitar una línea | La línea se reemplaza por «Quitó [Producto]. Deshacer» durante 8 segundos. «Deshacer» es un botón y no desaparece mientras tenga el foco |
| Error al validar | «No pudimos actualizar su carrito. Intente de nuevo.» |

El carrito se guarda en `localStorage`. Precios y stock se revalidan al abrir el carrito y al pasar a revisión.

### 2.5 Datos de envío (paso 1 de 2)

Cabecera de compra simplificada: el logo (enlace al inicio con aviso «Su carrito se guarda»), el indicador «Paso 1 de 2 · Envío» y el enlace «¿Necesita ayuda? WhatsApp». No hay navegación principal ni WhatsApp flotante.

En móvil va una sola columna. En escritorio el formulario ocupa 7 columnas y el resumen del pedido, plegable en móvil («Ver resumen · Q1,250.00»), ocupa 5.

**Bloques del formulario:**

1. **Contacto**: Nombre completo (`autocomplete="name"`) · Correo electrónico (`email`, ayuda: «Ahí le enviaremos la confirmación.») · Teléfono (`tel-national`, `inputmode="tel"`, prefijo fijo «+502», 8 dígitos, ayuda: «Para coordinar la entrega.»).
2. **Entrega**, con botones de opción en mosaicos:
   - «Envío a domicilio» (costo y plazo por definir).
   - «Recoger en el gimnasio» (gratis; dirección y horario visibles dentro del mosaico).
3. **Dirección** (solo para envío a domicilio): Departamento (selector con los 22 departamentos) · Municipio (selector que depende del departamento) · Zona (solo si el municipio usa zonas, por ejemplo Guatemala, Mixco o Villa Nueva; selector de «Zona 1» a «Zona 25») · Dirección (`street-address`, ayuda: «Calle, avenida, número, colonia o residencial.») · Referencias (opcional: «Ej.: portón negro, frente a la tienda»).
4. **Facturación**: NIT, con «CF» precargado y la ayuda «Deje CF si no necesita factura con NIT.» · Nombre para la factura (solo si el NIT no es CF).
5. **Notas del pedido** (opcional, 300 caracteres como máximo, con contador).
6. Casilla obligatoria: «Acepto los [términos y condiciones] y la [política de privacidad].»
7. Botón «Continuar a revisión».

Reglas:

- Todas las etiquetas son visibles, encima del campo. No se usa el placeholder como etiqueta.
- Los opcionales se marcan con «(opcional)» y los obligatorios no llevan asterisco.
- La validación se hace al salir del campo y al enviar, no mientras se escribe.
- Al enviar con errores aparece un resumen arriba («Revise 2 campos:» con enlaces a cada campo) y el foco va a ese resumen.
- Los datos se guardan en `sessionStorage` para no perderlos al volver atrás.

Mensajes de error:

| Campo | Mensaje |
|-------|---------|
| Nombre vacío | «Escriba su nombre completo.» |
| Correo inválido | «Revise su correo; debe tener la forma nombre@dominio.com.» |
| Teléfono | «Escriba un número de 8 dígitos, sin el +502.» |
| Departamento / municipio | «Elija su departamento.» / «Elija su municipio.» |
| Dirección | «Escriba su dirección para que podamos entregarle.» |
| NIT | «Revise el NIT o escriba CF.» |
| Términos | «Para continuar, acepte los términos y condiciones.» |

Cuando un municipio no tiene cobertura de envío, el mosaico de envío muestra «Por ahora no enviamos a este municipio. Puede recoger en el gimnasio o escribirnos por WhatsApp.»

### 2.6 Revisión y pago (paso 2 de 2)

Bloques:

1. Indicador «Paso 2 de 2 · Pago».
2. Tarjetas de resumen, cada una con el enlace «Cambiar» que vuelve al paso 1 con foco en el bloque correspondiente: Contacto · Entrega (dirección o «Recoger en el gimnasio») · Facturación (NIT).
3. Productos (lista compacta, sin edición, y el enlace «Editar carrito»).
4. Resumen con subtotal, envío y total. El total va a `--text-price-lg`.
5. Aviso antes del botón: «Al continuar, lo llevaremos a la página segura de [Pasarela] para pagar con su tarjeta. No guardamos los datos de su tarjeta.»
6. Botón «Pagar Q1,275.00 con tarjeta», que incluye el total. Debajo van los logos de las tarjetas aceptadas, en monocromo.

Estados:

| Estado | Qué se ve |
|--------|-----------|
| Creando el pago | Botón en «Preparando su pago…», deshabilitado, con `aria-busy`. Si tarda más de 8 s: «Esto está tardando más de lo normal. No cierre esta página.» |
| Error al crear el pago | «No pudimos conectar con la pasarela de pago. No se hizo ningún cobro. Intente de nuevo en un momento.» con los botones «Intentar de nuevo» y «Pedir ayuda por WhatsApp» |
| Cambió el precio o el stock | El cliente vuelve al carrito con el aviso correspondiente (2.4) |

### 2.7 Confirmación

1. Etiqueta mono «PEDIDO CONFIRMADO» y titular centrado «¡Gracias por su compra!» en la banda `band--dark` (la única banda de este flujo).
2. «Su número de pedido es **[n.º]**. Le enviamos la confirmación a [correo].»
3. Qué sigue, en 3 pasos numerados: «Preparamos su pedido» · «Le escribimos para coordinar la entrega» · «Recibe su pedido en [plazo]» (o «Lo recoge en el gimnasio», con la dirección y el horario).
4. Resumen del pedido, de solo lectura.
5. Bloque WhatsApp: «¿Preguntas sobre su pedido? Escríbanos con su número de pedido.»
6. Botón «Seguir comprando».

Estados:

| Estado | Qué se ve |
|--------|-----------|
| Verificando el pago | «Estamos confirmando su pago…» con indicador. Se espera hasta 30 s y, si no hay respuesta, aparece «Su pago está en proceso. Le avisaremos por correo en cuanto se confirme.» |
| Pago aprobado | Se vacía el carrito |

Nota para desarrollo: la confirmación se basa en el estado del pago verificado en el servidor (webhook o consulta a la pasarela), no en los parámetros de la URL de regreso.

### 2.8 Pago no completado

- Título «Su pago no se completó».
- Cuerpo: «No se hizo ningún cobro a su tarjeta. Su carrito sigue guardado.»
- Si la pasarela devuelve un motivo, va en una línea aparte: «La pasarela indicó: tarjeta rechazada. Pruebe con otra tarjeta o consulte con su banco.»
- Botones «Intentar de nuevo» (vuelve a revisión), «Pedir ayuda por WhatsApp» y «Volver al carrito».

### 2.9 Búsqueda, 404 y páginas de ayuda

- **Búsqueda**: un campo en la cabecera, que en móvil se abre en una capa a pantalla completa. Sugiere hasta 6 productos mientras se escribe, desde 2 caracteres y 200 ms después de la última tecla. Sin resultados: «No encontramos "[término]". Revise cómo lo escribió o pregúntenos por WhatsApp.»
- **404**: «No encontramos esta página.» con los botones «Ir a la tienda» y «Volver al inicio».
- **Ayuda**: preguntas frecuentes en acordeones, agrupadas en Pedidos · Envíos · Pagos · Productos. Al final, el bloque de WhatsApp.

### 2.10 Microcopy de referencia

| Clave | Texto |
|-------|-------|
| CTA de la tarjeta | Toda la tarjeta es un enlace (no lleva botón). En productos con varias variantes no hay compra rápida |
| Precio con variantes | «Desde Q325.00» |
| Variantes en la tarjeta | «3 tamaños · 6 sabores» |
| Agregar | «Agregar al carrito» / «Agregando…» / «Agregado» |
| Carrito (icono) | Nombre accesible: «Carrito, 3 productos» |
| Envío pendiente de calcular | «Se calcula en el siguiente paso» |
| Envío gratis | «Gratis» |
| Pocas unidades | «Quedan 3 unidades» |
| Agotado | «Agotado» |
| Aviso legal en la ficha | «Este producto no sustituye una alimentación balanceada. Consulte a su médico si está embarazada, en período de lactancia o tiene alguna condición de salud.» (texto final por validar con el gimnasio) |

El tono es directo y amable, con «usted», sin anglicismos innecesarios («carrito», no «cart»; «pago», no «checkout») y sin promesas de resultados («gane 5 lb en un mes» no se escribe nunca).

---

## 3. Accesibilidad (WCAG 2.2 nivel AA)

### 3.1 Contraste

No se puede medir hasta que lleguen los colores de la marca. Esta es la regla que cada combinación debe cumplir antes de aprobar la paleta:

| Combinación (primer plano sobre fondo) | Mínimo |
|----------------------------------------|--------|
| `--color-text` y `--color-text-muted` sobre `--color-bg`, `--color-surface` y `--color-surface-alt` | 4.5:1 |
| `--color-text-inverse` y `--color-text-inverse-muted` sobre `--color-band-dark` | 4.5:1 |
| `--color-accent-contrast` sobre `--color-accent` (texto de botón, 16 px) | 4.5:1 |
| `--color-accent` usado como texto o enlace sobre `--color-bg` | 4.5:1 |
| Titulares de 24 px o más (o 19 px en negrita) en cualquier banda | 3:1 (se pide 4.5:1 si la marca lo permite) |
| `--color-border-strong` (borde de campos, contador, chips) sobre su fondo | 3:1 |
| `--color-focus` contra el fondo **y** contra el componente enfocado | 3:1 |
| `--color-error` y `--color-success` como texto sobre `--color-bg` | 4.5:1 |
| Insignias: texto sobre el fondo de la insignia | 4.5:1 |
| Glifo de WhatsApp sobre el fondo del botón | 3:1 |
| Precio tachado (`--color-text-muted`) | 4.5:1 (no se aclara más) |

Notas:

- El verde oficial de WhatsApp con glifo blanco da 1.98:1 y **no cumple**. Si el gimnasio quiere el verde, el glifo va en `--color-text` (más de 10:1). La opción recomendada es usar los tokens de la marca y dejar que el glifo identifique el botón.
- El color nunca es la única señal. Agotado lleva texto y tachado; el error lleva icono y texto; la opción elegida lleva borde de 2 px y marca de verificación.
- La paleta provisional de maqueta (4.1) está calculada para cumplir todo lo anterior.

### 3.2 Foco

- Todo lo interactivo muestra `:focus-visible` con un contorno de 2 px en `--color-focus` y `outline-offset: 2px`. En `band--dark` el foco usa `--color-focus-inverse`.
- No se quita el contorno sin dar un reemplazo.
- El orden del foco sigue el orden visual. La cabecera fija y la barra inferior no tapan el elemento enfocado (`scroll-padding-top: 72px` y `scroll-padding-bottom: 88px` en la ficha móvil).
- El enlace «Saltar al contenido» es el primer elemento enfocable y se hace visible al recibir el foco.
- Hojas, paneles y diálogos (filtros, agregado, menú, búsqueda): se usa `<dialog>` con `showModal()`, el foco entra al título, Esc cierra y, al cerrar, el foco vuelve al botón que los abrió.

### 3.3 Objetivos táctiles

- El mínimo es de 44×44 px para todo control. La altura estándar es `--control-h` 48 px y la acción principal de ficha y carrito mide 52 px.
- Entre objetivos adyacentes hay al menos `--space-8` de separación.
- Los iconos de 24 px (cerrar, quitar, carrito) se colocan dentro de un área de 44×44.
- Los chips de sabor miden 44 px de alto como mínimo, con padding horizontal de `--space-16`.
- Los enlaces de texto dentro de párrafos están exentos, pero los enlaces sueltos (migas, «Cambiar», «Editar carrito») llevan 44 px de alto con padding.

### 3.4 Formularios

- Cada `<input>` tiene su `<label for>` visible. Los grupos (entrega, tamaño, sabor) usan `<fieldset>` y `<legend>`.
- La ayuda y el error se enlazan con `aria-describedby`. En error: `aria-invalid="true"`, un icono y el texto en `--color-error` debajo del campo, y borde de 2 px en `--color-error`.
- Se usan `autocomplete`, `inputmode` y `type` correctos (email, tel). El texto de los campos mide 16 px como mínimo, para que iOS no haga zoom.
- El resumen de errores al enviar es un bloque con `role="alert"` y `tabindex="-1"` que recibe el foco, con enlaces a cada campo.
- No hay límites de tiempo. Al volver atrás se conservan los datos.
- Los selectores que dependen de otro (municipio según departamento) anuncian el cambio en una región `aria-live="polite"`: «Se cargaron 17 municipios.»

### 3.5 Anuncios del carrito y del catálogo

Hay una única región global `<div role="status" aria-live="polite" class="visually-hidden">` en cada página. Anuncia:

- Al agregar: «Se agregó [Producto], [Tamaño], [Sabor], al carrito. Su carrito tiene [n] productos.»
- Al cambiar la cantidad: «Cantidad de [Producto]: 3. Subtotal: Q1,350.00.»
- Al quitar: «Se quitó [Producto] del carrito.»
- Al filtrar: «24 productos.» (200 ms después del último cambio, para no saturar).
- Al cargar más: «Se cargaron 12 productos más. Mostrando 24 de 36.»
- Errores bloqueantes (el pago, por ejemplo): `role="alert"`.

El contador del icono del carrito no se anuncia por su cuenta: el nombre accesible del botón ya lo incluye.

### 3.6 Otros

- `lang="es-GT"` en `<html>`. Un solo `<h1>` por página y niveles sin saltos.
- Landmarks: `header`, `nav` (con `aria-label` distinto para la principal, las migas y el pie), `main` y `footer`.
- Texto alternativo de producto: «[Marca] [Producto], envase de [Tamaño]». Las imágenes decorativas llevan `alt=""`. La tabla nutricional también va en texto, no solo en imagen.
- Sin carruseles automáticos. La galería avanza solo cuando el cliente lo pide.
- Con `prefers-reduced-motion`, todas las transiciones duran 0 ms y los esqueletos quedan estáticos.
- La página se reacomoda sin scroll horizontal a 320 px y con zoom al 200 %. Soporta el espaciado de texto ampliado (criterio 1.4.12): no hay alturas fijas en contenedores de texto.
- Los enlaces que abren WhatsApp avisan «(se abre en WhatsApp)» en su nombre accesible y llevan `rel="noopener"`.

---

## 4. Sistema de diseño base

Todos los valores viven como custom properties en un único `css/base/variables.css`. **Ningún otro CSS escribe hex.** Se usan dos capas:

- `--palette-*`: valores crudos de la marca. Solo se definen en `variables.css` y nadie más los consume.
- Tokens semánticos (`--color-*`, `--text-*`): son lo único que usan los componentes. Cuando llegue la marca, solo se rellena la capa `--palette-*` y se reasignan los semánticos.

### 4.1 Color

| Token semántico | Uso | Valor de marca | Maqueta provisional (gris, ya verificada) |
|-----------------|-----|----------------|-------------------------------------------|
| `--color-bg` | Fondo base (`band--light`) | por definir | `#F5F5F5` |
| `--color-surface` | Tarjetas, campos, hojas | por definir | `#FFFFFF` |
| `--color-surface-alt` | `band--light-alt`, fondo de imagen de producto | por definir | `#E5E5E5` |
| `--color-band-dark` | `band--dark`, pie | por definir | `#1A1A1A` |
| `--color-accent` | `band--accent`, botón principal | por definir | `#1A1A1A` (en maqueta no hay acento de color) |
| `--color-accent-contrast` | Texto e icono sobre el acento | por definir | `#F5F5F5` |
| `--color-text` | Texto principal | por definir | `#1A1A1A` |
| `--color-text-muted` | Texto secundario, conteos, precio tachado | por definir | `#595959` |
| `--color-text-inverse` | Texto sobre `band-dark` | por definir | `#F5F5F5` |
| `--color-text-inverse-muted` | Secundario sobre `band-dark` | por definir | `#A3A3A3` |
| `--color-border` | Divisores, borde de tarjeta | por definir | `#E5E5E5` (decorativo, sin mínimo de contraste) |
| `--color-border-strong` | Borde de campos, chips, contador | por definir | `#767676` |
| `--color-focus` / `--color-focus-inverse` | Contorno de foco | por definir | `#1A1A1A` / `#F5F5F5` |
| `--color-error` | Texto y borde de error | por definir | `#B3261E` |
| `--color-success` | Confirmaciones | por definir | `#1E6B34` |
| `--color-skeleton` | Bloques de carga | por definir | `#E5E5E5` |
| `--color-scrim` | Fondo tras hojas y diálogos | por definir | `rgb(26 26 26 / 0.6)`: color plano, sin desenfoque |

Contraste de la maqueta provisional, calculado con la fórmula de luminancia relativa de WCAG:

| Combinación | Ratio | Resultado |
|-------------|-------|-----------|
| text `#1A1A1A` sobre bg `#F5F5F5` | 16.0:1 | AA y AAA |
| text sobre surface `#FFFFFF` | 17.4:1 | AA y AAA |
| text-muted `#595959` sobre bg | 6.4:1 | AA |
| text-muted sobre surface-alt `#E5E5E5` | 5.6:1 | AA |
| text-inverse `#F5F5F5` sobre band-dark `#1A1A1A` | 16.0:1 | AA y AAA |
| text-inverse-muted `#A3A3A3` sobre band-dark | 6.9:1 | AA |
| border-strong `#767676` sobre surface / bg / surface-alt | 4.5 / 4.2 / 3.6:1 | 3:1 para UI: cumple |
| error `#B3261E` sobre surface / bg | 6.5 / 6.0:1 | AA |
| success `#1E6B34` sobre surface / bg | 6.5 / 6.0:1 | AA |

Las bandas que reconoce el sistema son `band--dark`, `band--accent`, `band--light` y `band--light-alt`. El pie usa `band--dark`. El texto y los formularios solo van sobre `band--light` o `--color-surface`.

### 4.2 Tipografía

| Token | Valor |
|-------|-------|
| `--font-display` | Por definir con la marca (grotesca para titulares). Respaldo: `system-ui, sans-serif` |
| `--font-body` | Por definir (puede ser la misma que la de display). Respaldo: `system-ui, sans-serif` |
| `--font-mono` | Por definir. Respaldo: `ui-monospace, SFMono-Regular, Menlo, Consolas, monospace` |

| Rol | Token | Móvil (375) | Escritorio (1440) | Interlineado | Tracking | Peso |
|-----|-------|-------------|-------------------|--------------|----------|------|
| Display (hero) | `--text-display` | 40 px | 72 px | 0.95 | -0.03em | 700 |
| H1 (página, producto) | `--text-h1` | 32 px | 48 px | 1.0 | -0.02em | 700 |
| H2 (banda, sección) | `--text-h2` | 24 px | 36 px | 1.1 | -0.01em | 700 |
| H3 (tarjeta de objetivo, bloque) | `--text-h3` | 20 px | 22 px | 1.2 | 0 | 700 |
| Cuerpo | `--text-body` | 16 px | 18 px | 1.5 | 0 | 400 |
| Cuerpo pequeño (nombre en tarjeta, ayuda de campo) | `--text-body-sm` | 16 px | 16 px | 1.4 | 0 | 400 |
| Etiqueta mono (eyebrow, marca, insignia, navegación) | `--text-label` | 12 px | 12 px | 1.2 | 0.04em, mayúsculas | 500 |
| Precio en tarjeta | `--text-price` | 18 px | 20 px | 1.2 | 0 | 700 |
| Precio en ficha y total | `--text-price-lg` | 28 px | 32 px | 1.1 | -0.01em | 700 |

Los tamaños intermedios se calculan con `clamp()` entre 375 y 1440, por ejemplo `--text-display: clamp(2.5rem, 1.62rem + 3.76vw, 4.5rem)`. El texto de lectura nunca baja de 16 px. Las etiquetas mono de 12 px se reservan para textos de una a tres palabras y usan interlineado de 1.2, no el 0.79 de la guía, porque en móvil se parten en dos líneas. Las cifras de precio usan `font-variant-numeric: tabular-nums`.

### 4.3 Espaciado y layout

Base de 4 px.

| Token | Valor | Uso típico |
|-------|-------|-----------|
| `--space-4` | 4 px | Entre la etiqueta mono y el texto |
| `--space-8` | 8 px | Separación mínima entre objetivos táctiles |
| `--space-12` | 12 px | Separación de la rejilla móvil, padding de la tarjeta en móvil |
| `--space-16` | 16 px | Margen lateral en móvil, padding de campos |
| `--space-20` | 20 px | Padding de tarjeta en escritorio y de hojas |
| `--space-24` | 24 px | Separación de columnas en escritorio, entre grupos de formulario |
| `--space-32` | 32 px | Entre bloques de la ficha, margen de escritorio |
| `--space-40` | 40 px | Entre la etiqueta y el titular en bandas grandes |
| `--space-56` | 56 px | Padding vertical de banda en móvil |
| `--space-80` | 80 px | Padding vertical de banda en escritorio |
| `--space-120` | 120 px | Padding vertical del hero en escritorio |

| Token | Valor |
|-------|-------|
| `--container-max` | 1200 px |
| `--sidebar-filters` | 280 px |
| `--header-h` | 56 px en móvil, 72 px en escritorio |
| `--control-h` | 48 px (botones y campos) |
| `--control-h-lg` | 52 px (acción principal de ficha y carrito) |
| `--control-h-min` | 44 px (mínimo absoluto) |
| `--sticky-bar-h` | 72 px |
| Breakpoints (en media queries, no como custom property) | 600 px · 900 px · 1200 px |
| `--z-header` / `--z-sticky` / `--z-whatsapp` / `--z-sheet` / `--z-toast` | 10 / 20 / 30 / 40 / 50 |
| `--duration-fast` / `--duration-base` | 150 ms / 250 ms (0 ms con movimiento reducido) |

### 4.4 Radios y bordes

| Token | Valor | Uso |
|-------|-------|-----|
| `--radius-sm` | 4 px | Botones, campos, chips, insignias, contador |
| `--radius-md` | 8 px | Mosaicos de tamaño, miniaturas, avisos |
| `--radius-lg` | 10 px | Tarjetas de producto, tarjetas de resumen |
| `--radius-max` | 12 px | Hojas inferiores (solo esquinas superiores), diálogos, botón flotante de WhatsApp |
| `--border-1` | 1 px | Bordes por defecto |
| `--border-2` | 2 px | Opción seleccionada, campo con error, contorno de foco |

No hay ningún radio por encima de 12 px: ni píldoras ni círculos (el contador del carrito es la única excepción, un círculo de 20 px que no pasa de 10 px de radio). No hay sombras, degradados ni desenfoques. La elevación se expresa con un cambio de superficie y un borde de 1 px.

### 4.5 Tarjeta de producto

- Contenedor `<article>` con fondo `--color-surface`, borde de 1 px en `--color-border`, `--radius-lg`, sin sombra. Toda la tarjeta es un enlace: el `<a>` está en el nombre y se extiende con un pseudo-elemento, y el foco dibuja el contorno de toda la tarjeta.
- Imagen 1:1 sobre `--color-surface-alt`, con `object-fit: contain` y padding de `--space-12`. Carga con `loading="lazy"`, salvo las 4 primeras. Las insignias van arriba a la izquierda, a `--space-8`: «AGOTADO», «NUEVO», «OFERTA».
- Cuerpo con padding de `--space-12` en móvil y `--space-16` en escritorio:
  1. Marca en `--text-label` y `--color-text-muted`.
  2. Nombre en `--text-body-sm` y peso 500, con dos líneas como máximo y el resto recortado con elipsis (el nombre completo queda en el título de la ficha).
  3. Variantes en `--text-body-sm` y `--color-text-muted`: «3 tamaños · 6 sabores».
  4. Precio en `--text-price`: «Desde Q325.00». En oferta, el precio actual va primero y el anterior tachado después.
- Hover (en escritorio): el borde pasa a `--color-border-strong`. Sin desplazamientos ni escalado.
- Altura uniforme dentro de la fila: el precio queda anclado abajo.

### 4.6 Selector de tamaño y de sabor

Los dos son `<fieldset>` con `<legend>` («Tamaño», «Sabor: Chocolate») y radios nativos ocultos visualmente, con estilo en su `<label>`. Las flechas mueven la selección, como en cualquier radio nativo.

| | Tamaño (mosaico) | Sabor (chip) |
|---|---|---|
| Disposición | Rejilla de 2 columnas en móvil y de 3 en escritorio | Flujo en línea que pasa a la siguiente fila, separación `--space-8` |
| Tamaño | Alto mínimo de 64 px, padding `--space-12`, `--radius-md` | Alto mínimo de 44 px, padding horizontal `--space-16`, `--radius-sm` |
| Contenido | Línea 1: «5 lb» (`--text-body`, peso 700). Línea 2: «71 porciones · Q775.00» (`--text-body-sm`, muted) | «Chocolate» (`--text-body-sm`) |
| Reposo | Borde de 1 px en `--color-border-strong`, fondo `--color-surface` | Igual |
| Seleccionado | Borde de 2 px en `--color-text`, marca de verificación de 16 px arriba a la derecha y `aria-checked` nativo | Borde de 2 px en `--color-text` y marca de verificación al inicio |
| Agotado | Texto tachado, «Agotado» en una línea aparte, borde discontinuo de 1 px y `aria-disabled` | Texto tachado, «· Agotado» añadido al texto, borde discontinuo |
| Foco | Contorno de 2 px en `--color-focus` con separación de 2 px | Igual |

Si un producto tiene un solo tamaño o un solo sabor, no se muestra el selector: aparece el texto «Tamaño: 2 lb».

### 4.7 Contador de cantidad

- Un grupo con `role="group"` y `aria-label="Cantidad"`: botón «−», campo y botón «+».
- Medidas: en la ficha, 3 × 48 px (144 × 48 px en total). En el carrito, la versión compacta de 3 × 44 px. Borde de 1 px en `--color-border-strong` y `--radius-sm`.
- Los botones llevan `aria-label` «Disminuir cantidad» y «Aumentar cantidad», y un icono de 20 px.
- El campo es `<input type="text" inputmode="numeric" pattern="[0-9]*">`, a 16 px, centrado, con el `<label>` «Cantidad» oculto visualmente. Al salir del campo se corrige a un valor entre 1 y el máximo.
- Límites: el mínimo es 1 (en el carrito, «−» queda deshabilitado en 1 y para quitar la línea se usa «Quitar»). El máximo es el menor entre el stock y 10. En el límite, el botón queda con `aria-disabled` y aparece el mensaje de ayuda.
- Cada cambio actualiza el subtotal y se anuncia en la región de estado (3.5).

### 4.8 Botón de WhatsApp

Tres variantes comparten el glifo (24 px, monocromo, `aria-hidden="true"`) y el nombre accesible.

| Variante | Dónde | Medidas | Estilo |
|----------|-------|---------|--------|
| Flotante | Todas las páginas, salvo los pasos 1 y 2 de compra y mientras hay una hoja abierta | 56×56, `--radius-max`, `position: fixed` abajo a la derecha, por encima de la barra fija de la ficha | Fondo `--color-accent`, glifo en `--color-accent-contrast`. Sin etiqueta visible; la etiqueta «WhatsApp» aparece en escritorio al pasar el puntero o al enfocar. Nombre accesible: «Escríbanos por WhatsApp (se abre en WhatsApp)» |
| Secundario | Ficha, estados vacío y de error, banda de inicio | Ancho completo en móvil y automático en escritorio, alto `--control-h` | Borde de 1 px en `--color-text`, fondo transparente, glifo y texto: «Consultar por WhatsApp» / «Avisarme por WhatsApp» / «Preguntar por WhatsApp» |
| Enlace | Cabecera de compra, carrito, confirmación | Texto con glifo de 20 px, 44 px de alto táctil | Color `--color-text` y subrayado |

Comportamiento:

- `href` a `wa.me` con el mensaje del contexto (1.3), `target="_blank"` y `rel="noopener"`.
- En la ficha, el `href` se recalcula cada vez que cambia la variante.
- Si el horario de atención está definido, debajo del secundario se lee «Respondemos de lunes a sábado, de 6:00 a 20:00» (horario por confirmar).

### 4.9 Resumen del carrito

- Contenedor `<section aria-labelledby>` con el título «Resumen del pedido», fondo `--color-surface`, borde de 1 px, `--radius-lg` y padding `--space-20`. En escritorio es fijo (`position: sticky`) con `top: calc(var(--header-h) + var(--space-24))`.
- Filas en una lista de definiciones, con la etiqueta a la izquierda y el importe a la derecha en `tabular-nums`:
  - «Subtotal (3 productos)»: Q1,250.00
  - «Envío»: «Se calcula en el siguiente paso», luego Q25.00 o «Gratis»
  - «Descuento»: solo si aplica, con el signo «−Q50.00»
  - Divisor de 1 px
  - «Total»: en `--text-price-lg` y peso 700
- Las cantidades son de solo lectura en revisión y confirmación.
- Debajo va la acción del paso: «Continuar con la compra» en el carrito, nada en el paso de envío (la acción es del formulario) y «Pagar Q… con tarjeta» en revisión. Luego el enlace de WhatsApp y los logos de las tarjetas.
- En móvil, en los pasos de compra, el resumen aparece plegado en un `<details>` con el `<summary>` «Ver resumen · Q1,275.00», de 48 px de alto.
- El total tiene `aria-live="polite"` solo en el carrito, que es donde cambia por acción del cliente.

### 4.10 Componentes de soporte

| Componente | Especificación |
|------------|---------------|
| Botón principal | Alto `--control-h` (52 px en la acción principal), padding horizontal `--space-24`, `--radius-sm`, fondo `--color-accent`, texto `--color-accent-contrast` a 16 px y peso 700, en caja de oración (no en mayúsculas mono: el botón de compra tiene que leerse sin esfuerzo). Hover: fondo `--color-text`. Deshabilitado: opacidad de 0.5 y `aria-disabled`; nunca se oculta |
| Botón secundario o fantasma | El mismo tamaño, borde de 1 px en `--color-text` y fondo transparente. En `band--dark`, borde y texto en `--color-text-inverse` |
| Campo de texto | Alto 48 px, padding `--space-12` × `--space-16`, borde de 1 px en `--color-border-strong`, `--radius-sm`, fondo `--color-surface`. Etiqueta encima a 16 px y peso 500, ayuda debajo en muted. Error: borde de 2 px en `--color-error` e icono con texto debajo |
| Selector | Igual que el campo, con una flecha de 20 px dentro de un área de 44 px a la derecha. Se usa `<select>` nativo |
| Chip de filtro activo | 44 px de alto, `--radius-sm`, borde de 1 px, texto con «×». Nombre accesible: «Quitar filtro: Ganar masa» |
| Insignia | `--text-label`, padding de 4 × 8 px, `--radius-sm`, fondo `--color-surface` y borde de 1 px en `--color-text` (en «AGOTADO», fondo `--color-text` y texto `--color-surface`) |
| Aviso en línea | Padding `--space-16`, `--radius-md`, borde izquierdo de 4 px en el color de estado, icono de 20 px y texto. Usa `role="status"` o `role="alert"` según gravedad |
| Hoja inferior o panel | `<dialog>`. En móvil sube desde abajo, con `--radius-max` en las esquinas superiores y un alto máximo del 90 % de la pantalla. En escritorio es un panel lateral de 400 px. Fondo `--color-surface` sobre `--color-scrim` |
| Esqueleto | Bloques en `--color-skeleton` con `--radius-sm`, con la forma del contenido real y `aria-hidden="true"`. El contenedor lleva `aria-busy="true"` |
| Migas | `<nav aria-label="Migas de pan">` con `<ol>`. Separador «/» con `aria-hidden` y la última con `aria-current="page"` |

---

## 5. Qué necesitamos de StideGym para cerrar el diseño

### Marca

1. Logo en vector (SVG o AI): versión principal, versión para fondo oscuro, símbolo solo (para el favicon y para el botón de WhatsApp si lo quieren) y el área de respeto.
2. Colores oficiales en HEX o Pantone, con cuál es el principal y cuál el de acento. Revisaremos el contraste AA y, si un color no llega, propondremos su variante accesible antes de usarlo.
3. Tipografías de la marca y sus licencias de uso web (o el permiso para elegir una de Google Fonts o Fontshare).
4. Manual de marca, si existe, y ejemplos de piezas actuales (redes, rótulos) para el tono.

### Catálogo

5. Una hoja de cálculo con una fila por variante: SKU · producto · marca · categoría · objetivos (uno o varios de los cuatro) · tamaño · porciones · sabor · precio en quetzales · precio de oferta · stock · descripción · modo de uso · advertencias.
6. Fotos de producto: frente del envase sobre fondo uniforme, en formato cuadrado de al menos 1200 × 1200 px, más la etiqueta trasera y la tabla nutricional legibles. Si no las tienen, hay que decidir quién las toma (podemos dar una guía de sesión).
7. La lista final de categorías y la asignación de cada producto a los objetivos Ganar masa, Definir, Energía y Recuperación. Esa asignación la valida un entrenador o un nutricionista del gimnasio.
8. Quién actualiza el stock y los precios, y cada cuánto. De eso depende cómo se alimenta un sitio estático (archivo JSON, hoja de cálculo publicada o el panel de la pasarela).
9. El registro sanitario y las advertencias legales que deben aparecer por producto.

### Operación

10. La pasarela elegida (y su cuenta de comercio), las tarjetas aceptadas, si ofrecen pago en cuotas y qué datos devuelve la pasarela al regresar (número de pedido, motivo de rechazo).
11. Las opciones de entrega: cobertura (capital, departamentos), costo por zona o departamento, plazos, empresa de mensajería y monto para envío gratis. Para recoger en el gimnasio: dirección, horario y cómo se identifica al cliente.
12. La facturación: si emiten FEL, los datos que piden (NIT o CF) y si la factura se envía por correo.
13. El número de WhatsApp Business, el horario de atención y quién responde. Además, si quieren mensajes distintos por contexto o uno solo.
14. Las políticas de envío, cambios y devoluciones (sobre todo con productos abiertos), los términos y condiciones y el aviso de privacidad.
15. Un pedido mínimo o un máximo de unidades por producto, si los hay (hoy proponemos 10).

### Contenido

16. Los textos del hero y de «Por qué comprar aquí», o la aprobación de los que propongamos.
17. Fotos del gimnasio (opcionales) para Inicio y para la página de recoger en el gimnasio.
18. Las preguntas frecuentes reales que hoy reciben por WhatsApp. Son la mejor fuente para la página de ayuda y para los textos de la ficha.

Cuando lleguen los puntos 1 a 3 rellenamos la capa `--palette-*`, verificamos de nuevo la matriz de contraste de 3.1 y cerramos la versión 1.0 de este documento.
