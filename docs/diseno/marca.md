# StideGym: propuesta de identidad de marca

Versión 0.1. Fecha: 29 de noviembre de 2026. Responsable: Diseño de marca, Koda Studio.
Estado: **propuesta para revisión interna y aprobación del cliente.** El cliente no tiene logotipo y pidió que Koda proponga la identidad.

> **Nombre sin confirmar.** El cliente lo escribió «StideGym». Es posible que sea «StrideGym». Todo este documento y los archivos usan «StideGym». En los SVG el nombre está en un único `<text id="nombre">` (más el `<title>`), sin convertir a trazos, para poder corregirlo. Hay que confirmarlo **antes** de vectorizar el nombre para producción.

Archivos:

| Archivo | Qué es |
|---|---|
| `marca/logo-horizontal.svg` | Isotipo + nombre, positivo (fondos claros). Versión principal |
| `marca/logo-vertical.svg` | Isotipo arriba, nombre centrado debajo. Para piezas cuadradas o verticales |
| `marca/isotipo.svg` | Placa con las dos barras. Favicon, icono de app y avatar de WhatsApp |
| `marca/logo-negativo.svg` | Horizontal para fondos oscuros (isotipo sin placa, nombre en Tiza) |
| `marca/tokens.css` | Capa `--palette-*` y mapeo a los tokens semánticos de `docs/diseno/ux.md` §4 |
| `marca/muestra.html` | Página de muestra (logos, paleta, contraste, tipografía, tarjeta, botones) |

---

## 1. Concepto: «dos zancadas»

*Stride* es la zancada: el paso largo de quien avanza con ritmo. La marca se construye sobre esa idea: **el progreso es un paso detrás de otro**, no un salto milagroso. Eso encaja con lo que vende la tienda: suplementos que acompañan un entrenamiento constante, sin promesas de resultados (lo exige además `docs/marketing/catalogo-propuesto.md` §7).

**El isotipo** son dos barras paralelas inclinadas hacia delante sobre una misma línea de suelo. La segunda es casi el doble de alta que la primera: el segundo paso llega más lejos. Se lee a la vez como:

- dos pasos en movimiento (la inclinación da dirección: hacia delante, hacia la derecha, en el sentido de lectura);
- una barra de progreso que sube;
- dos discos o dos repeticiones, sin caer en el cliché de la mancuerna.

Es geométrico (dos paralelogramos y un rectángulo de esquinas redondeadas), funciona en un solo color y se lee a 16 px.

**Por qué estos colores.** El catálogo es casi todo de Beyond, con etiquetas negras, azules y verdes. La tienda vende varias marcas y no debe parecer la tienda de un proveedor, así que la identidad **evita el azul y el verde** y usa un naranja tostado (Brasa) que es el complementario del azul: los envases destacan sobre el fondo y el botón de compra destaca sobre los envases. Los neutros son cálidos (Tiza, Arena) para que las fotos de los envases negros no queden frías ni planas. El verde queda reservado al estado «éxito» y no se confunde con la marca.

## 2. Personalidad y tono de voz

**Personalidad:** constante, directa, cercana, honesta. Un entrenador de confianza en la recepción del gimnasio, no un anuncio de transformación.

| Somos | No somos |
|---|---|
| Directos: frases cortas, verbo al principio | Gritones: mayúsculas en frases enteras, signos de exclamación en cadena |
| Cercanos con respeto: «usted», como define `docs/diseno/ux.md` | Coloquiales de más: «bro», «crack» |
| Honestos: datos de la etiqueta | Exagerados: «resultados garantizados», «quema grasa» |
| Constantes: hablamos de rutina y avance | Milagrosos: «transforme su cuerpo en 30 días» |

Ejemplos de microcopy (respetan los textos de `docs/diseno/ux.md` §2.10):

| Lugar | Sí | No |
|---|---|---|
| Hero | «Suplementos para su siguiente paso» | «¡Destroza tus límites!» |
| Eyebrow | «TIENDA EN LÍNEA · STIDEGYM» | «LA TIENDA #1 DE GUATEMALA» (afirmación sin respaldo) |
| Objetivo | «Ganar masa: proteínas y ganadores para acompañar su entrenamiento de fuerza.» | «Gane 5 lb en un mes.» |
| Ficha | «24 g de proteína por porción» (dato de etiqueta) | «La proteína más efectiva del mercado» |
| Agotado | «Agotado. ¿Le avisamos por WhatsApp cuando vuelva?» | «¡Ups! Se nos acabó» (con emoji) |
| Carrito vacío | «Su carrito está vacío. Explore la tienda o elija por objetivo.» | «Nada por aquí…» |
| Confirmación | «¡Gracias por su compra! Ya estamos preparando su pedido.» | «¡Pedido épico confirmado!» |
| WhatsApp | «¿No sabe qué le conviene? Cuéntenos su objetivo y le recomendamos.» | «Habla con nuestro experto en nutrición» (no damos consejo médico) |
| Error | «No pudimos cargar los productos. Revise su conexión e intente de nuevo.» | «Error 500» |

Lema propuesto para piezas (no para la interfaz): **«Un paso más, todos los días.»** Es de constancia, no de resultado.

> Nota de consistencia: el mensaje de bienvenida de WhatsApp propuesto en `docs/marketing/catalogo-propuesto.md` §6.4 usa «tú» («cuéntanos tu objetivo»). La tienda usa «usted». Hay que unificarlo (recomendamos «usted» en todos los canales).

## 3. Paleta

### 3.1 Colores

| Rol | Nombre | Hex | Token de paleta | Uso |
|---|---|---|---|---|
| Primario | Carbón | `#15171C` | `--palette-carbon` | Texto, `band--dark`, pie, placa del isotipo, insignia AGOTADO, hover del botón principal |
| Acento | Brasa | `#C2410C` | `--palette-brasa` | Botón principal, `band--accent`, enlaces, insignia OFERTA, botón de WhatsApp |
| Acento sobre oscuro | Chispa | `#FF6B2C` | `--palette-chispa` | Solo sobre Carbón: etiquetas mono del hero, barra larga del isotipo, detalles en `band--dark` |
| Neutro | Blanco | `#FFFFFF` | `--palette-blanco` | Tarjetas, campos, hojas; texto sobre Brasa |
| Neutro | Tiza | `#F4F2EE` | `--palette-tiza` | Fondo base (`band--light`), texto sobre Carbón |
| Neutro | Arena | `#E7E4DE` | `--palette-arena` | `band--light-alt`, fondo de foto de producto, esqueletos |
| Neutro | Línea | `#DCD8D0` | `--palette-linea` | Divisores y borde de tarjeta (decorativo) |
| Neutro | Grafito | `#78736A` | `--palette-grafito` | Borde de campos, chips, contador |
| Neutro | Piedra | `#57534C` | `--palette-piedra` | Texto secundario, conteos, precio tachado |
| Neutro | Niebla | `#A8A39A` | `--palette-niebla` | Texto secundario sobre Carbón (pie) |
| Estado | Rojo | `#B42318` | `--palette-rojo` | Error |
| Estado | Verde | `#1E6B34` | `--palette-verde` | Éxito |

Secundario: no hay un segundo color cromático a propósito. El secundario de la marca es **Carbón + Tiza** (la pareja oscuro/claro de las bandas). Un segundo color competiría con las etiquetas azules y verdes de los productos.

### 3.2 Mapeo a los tokens semánticos de `docs/diseno/ux.md` §4.1

| Token semántico | Valor |
|---|---|
| `--color-bg` | Tiza `#F4F2EE` |
| `--color-surface` | Blanco `#FFFFFF` |
| `--color-surface-alt` | Arena `#E7E4DE` |
| `--color-band-dark` | Carbón `#15171C` |
| `--color-accent` | Brasa `#C2410C` |
| `--color-accent-contrast` | Blanco `#FFFFFF` |
| `--color-accent-on-dark` **(nuevo)** | Chispa `#FF6B2C` |
| `--color-text` | Carbón |
| `--color-text-muted` | Piedra `#57534C` |
| `--color-text-inverse` | Tiza |
| `--color-text-inverse-muted` | Niebla `#A8A39A` |
| `--color-border` | Línea `#DCD8D0` |
| `--color-border-strong` | Grafito `#78736A` |
| `--color-focus` / `--color-focus-inverse` | Carbón / Tiza |
| `--color-error` / `--color-success` | Rojo `#B42318` / Verde `#1E6B34` |
| `--color-skeleton` | Arena |
| `--color-scrim` | `rgb(21 23 28 / 0.6)` |

`marca/tokens.css` añade además `--color-accent-on-dark`, los tokens de insignia (`--color-badge-sale-*`, `--color-badge-out-*`) y de WhatsApp (`--color-whatsapp-bg`, `--color-whatsapp-glyph`). Hay que avisar a `disenador-ui` para que los incorpore a `ux.md` §4.1.

### 3.3 Contraste (WCAG 2.x, luminancia relativa)

Calculado con la fórmula de WCAG sobre los hex de arriba. Los ratios se redondean a dos decimales; ningún valor que aprueba está a menos de 0.1 del umbral, así que el redondeo no cambia ningún resultado. Cubre la matriz de `docs/diseno/ux.md` §3.1.

| Combinación (primer plano / fondo) | Dónde | Ratio | Mínimo | Resultado |
|---|---|---|---|---|
| Carbón / Tiza | `text` sobre `bg` | 16.04:1 | 4.5 | AA y AAA |
| Carbón / Blanco | `text` sobre `surface` | 17.93:1 | 4.5 | AA y AAA |
| Carbón / Arena | `text` sobre `surface-alt` | 14.13:1 | 4.5 | AA y AAA |
| Piedra / Tiza | `text-muted`, precio tachado | 6.84:1 | 4.5 | AA |
| Piedra / Blanco | `text-muted` en tarjeta | 7.65:1 | 4.5 | AA y AAA |
| Piedra / Arena | `text-muted` en `band--light-alt` | 6.03:1 | 4.5 | AA |
| Tiza / Carbón | `text-inverse` sobre `band-dark` | 16.04:1 | 4.5 | AA y AAA |
| Niebla / Carbón | `text-inverse-muted` (pie) | 7.15:1 | 4.5 | AA y AAA |
| Chispa / Carbón | `accent-on-dark`, barra del isotipo | 6.31:1 | 4.5 | AA |
| Blanco / Brasa | texto de botón principal, `band--accent`, insignia OFERTA, glifo de WhatsApp | 5.18:1 | 4.5 | AA |
| Tiza / Brasa | (si se usa Tiza en vez de Blanco sobre Brasa) | 4.63:1 | 4.5 | AA, con menos margen: preferir Blanco |
| Brasa / Tiza | `accent` como texto o enlace sobre `bg` | 4.63:1 | 4.5 | AA |
| Brasa / Blanco | enlace dentro de tarjeta | 5.18:1 | 4.5 | AA |
| Brasa / Arena | enlace sobre `surface-alt` | 4.08:1 | 4.5 | **No cumple como texto.** En `band--light-alt` los enlaces van en Carbón subrayado |
| Blanco / Carbón | hover del botón principal; insignia AGOTADO; botón en `band--accent` | 17.93:1 | 4.5 | AA y AAA |
| Carbón / Brasa | foco sobre botón principal; límite de botón Brasa en `band--dark`; botón Carbón en `band--accent` | 3.46:1 | 3 (UI) | Cumple como UI. **No usar como texto** |
| Grafito / Blanco | `border-strong` en campos | 4.71:1 | 3 | Cumple |
| Grafito / Tiza | `border-strong` sobre `bg` | 4.21:1 | 3 | Cumple |
| Grafito / Arena | `border-strong` sobre `surface-alt` | 3.71:1 | 3 | Cumple |
| Carbón / Tiza, Blanco | `focus` | 16.04 / 17.93 | 3 | Cumple |
| Tiza / Carbón y Tiza / Brasa | `focus-inverse` contra la banda y contra el botón | 16.04 / 4.63 | 3 | Cumple |
| Brasa / Tiza, Blanco, Arena, Carbón | límite del botón flotante de WhatsApp contra lo que tenga detrás | 4.63 / 5.18 / 4.08 / 3.46 | 3 (UI) | Cumple en los cuatro fondos |
| Rojo / Blanco · Tiza | `error` | 6.57 / 5.88 | 4.5 | AA |
| Verde / Blanco · Tiza | `success` | 6.55 / 5.86 | 4.5 | AA |
| Chispa / Blanco | (prohibido) | 2.84:1 | 4.5 | **No cumple.** Chispa nunca va sobre claro |
| Verde WhatsApp `#25D366` / Blanco | glifo oficial | 1.98:1 | 3 | **No cumple** (ver §8) |
| Carbón / Verde WhatsApp `#25D366` | opción B de §8 | 9.04:1 | 3 | Cumple |

> Corrección para `docs/diseno/ux.md` §3.1: allí se dice que el glifo en `#1A1A1A` sobre el verde de WhatsApp da «más de 10:1». El cálculo da **8.77:1** (con Carbón `#15171C`, 9.04:1). Sigue cumpliendo de sobra, pero conviene corregir la cifra.

Disponibilidad y estados nunca dependen solo del color (`ux.md` §3.1): OFERTA y AGOTADO llevan texto; el error, icono y texto.

## 4. Tipografía (Google Fonts, licencia SIL OFL)

| Rol | Familia | Pesos | Token | Motivo |
|---|---|---|---|---|
| Titulares y nombre del logo | **Archivo** | 800 (ExtraBold); 500 si se necesita un subtítulo | `--font-display` | Grotesca de origen periodístico con aire atlético: compacta, firme y de mayúsculas anchas. Aguanta el display de 72 px sin parecer agresiva. Tiene eje de anchura por si un titular largo necesita condensarse en móvil |
| Texto, botones, precios | **Inter** | 400, 500, 700 | `--font-body` | Hecha para pantalla, muy legible a 16 px en móvil, con cifras tabulares (`font-variant-numeric: tabular-nums`) para precios y totales alineados, y buena cobertura de español (ñ, tildes, ¿¡) |
| Etiquetas mono | **JetBrains Mono** | 500 | `--font-mono` | Para las etiquetas en mayúsculas de la guía base («OBJETIVO 01», «AGOTADO»). Letras abiertas y diferenciadas a 12 px |

Carga recomendada (un solo pedido, `display=swap`):

```
https://fonts.googleapis.com/css2?family=Archivo:wght@500;800&family=Inter:wght@400;500;700&family=JetBrains+Mono:wght@500&display=swap
```

Para producción conviene alojar las fuentes en el propio sitio (sitio estático y CSP estricta): descargar los `woff2` con subconjunto latino y declararlos con `@font-face` en `css/base/`. Escala, interlineados y tracking: los de `docs/diseno/ux.md` §4.2, sin cambios.

## 5. Logotipo

### 5.1 Construcción

- Retícula del isotipo: 64 × 64. Placa con radio 12 (proporción 0.1875; a 32 px queda en 6 px, dentro del máximo de 12 px de la guía base).
- **Unidad x = 12** (ancho de una barra). Las dos barras tienen inclinación 1:3 y están separadas por 6 (0.5 x) en horizontal.
- Barra corta: 18 de alto, en Tiza. Barra larga: 34 de alto, en Chispa. Las dos apoyan en y = 49.
- Logo horizontal: separación isotipo-nombre de 16 (0.25 H). Nombre a cuerpo 40, línea base en y = 46.
- Logo vertical: isotipo centrado arriba, nombre a cuerpo 32 centrado (`text-anchor="middle"`), línea base en y = 104.

### 5.2 Nombre y vectorización

El nombre va en `<text>` con la pila `'Arial Black', 'Helvetica Neue', Arial, system-ui, sans-serif` solo para que sea editable. **Para producción**, cuando el cliente confirme cómo se escribe:

1. Abrir el SVG en el editor vectorial.
2. Escribir el nombre en **Archivo ExtraBold (800), anchura 100, tracking -0.01em**, mismo cuerpo y línea base.
3. Convertir a trazos, sustituir el `<text>` por el `<path>` y ajustar el ancho del `viewBox` al borde derecho del nombre.
4. Guardar la versión editable con `<text>` junto a la vectorizada.

El nombre va en una sola tinta (sin partir «Stide» y «Gym» en dos colores) para que el cambio a «StrideGym» sea solo de texto.

### 5.3 Versiones y colores

| Versión | Placa | Barra corta | Barra larga | Nombre | Fondos |
|---|---|---|---|---|---|
| Positivo (horizontal, vertical) | Carbón | Tiza | Chispa | Carbón | Tiza, Blanco, Arena, fotos claras |
| Negativo | sin placa | Tiza | Chispa | Tiza | Carbón o cualquier fondo igual o más oscuro que `#3A3D45` (Chispa queda a 3.82:1 o más) |
| Isotipo | Carbón | Tiza | Chispa | — | Cualquiera: la placa lo aísla |
| Una tinta (sellos, grabado, bordado) | Carbón o Blanco sólido | hueco | hueco | igual que la placa | Superficies de un solo color. Pedirla cuando haga falta (no se entrega en esta versión) |

### 5.4 Área de seguridad y tamaño mínimo

- **Área de seguridad: 2 x = 0.375 × alto del isotipo** por cada lado (24 en la retícula de 64). Ningún texto, borde ni otro logo entra en esa zona.
- Tamaños mínimos en pantalla:
  - Logo horizontal: **24 px de alto** (unos 120 px de ancho).
  - Logo vertical: **72 px de alto**.
  - Isotipo: **16 px** (favicon); recomendado 32 px o más en interfaz.
- Cabecera de la tienda: logo horizontal a **28 px** en móvil (cabecera de 56 px: quedan 14 px arriba y abajo, más que los 10.5 px del área de seguridad) y a **36 px** en escritorio (cabecera de 72 px).
- Impreso: horizontal 25 mm de ancho como mínimo; isotipo 8 mm.

### 5.5 Usos correctos

- Horizontal en la cabecera, el pie (negativo) y los documentos.
- Vertical en carteles del gimnasio, etiquetas de shaker y publicaciones cuadradas.
- Isotipo solo cuando el nombre ya está presente o el espacio es mínimo (favicon, avatar, botón de app, sello de una caja).
- Siempre sobre un fondo liso: Tiza, Blanco, Arena o Carbón. Sobre foto, solo en una zona lisa que respete el contraste de §5.3.

### 5.6 Usos incorrectos

- Deformarlo, estirarlo o comprimirlo.
- Girarlo o cambiar la inclinación de las barras (la inclinación ya da el movimiento).
- Cambiar el orden de las barras (la corta va primero) o sus colores.
- Poner el nombre o las barras en Chispa sobre fondo claro (2.84:1).
- Usar la versión positiva sobre Carbón (la placa desaparece; usar el negativo).
- Añadir sombras, degradados, contornos, brillos o efectos 3D (la guía base no los admite).
- Poner el logo encima del envase o de la etiqueta en una foto de producto, o usarlo como marca de agua.
- Escribir el nombre con otra fuente o partirlo en dos colores.
- Combinarlo con el logo de Beyond o de cualquier proveedor en un mismo bloque, como si fueran una sola marca.

## 6. Aplicaciones en la tienda

### 6.1 Fotos de producto

- Fondo de la foto: **Arena `#E7E4DE`** (es `--color-surface-alt`, el fondo de imagen de la tarjeta), o blanco puro recortado y colocado sobre Arena. Los envases negros, azules y verdes de Beyond contrastan con el neutro cálido; no se usa ningún fondo de color de marca detrás del producto.
- Luz difusa, de frente, sin sombra dura (la guía base no admite sombras en la interfaz; tampoco conviene una sombra marcada en la foto). Encuadre cuadrado, envase centrado, unos 12 % de margen.
- **El logo de StideGym no va sobre la foto del producto.** La marca de la tienda se lee en la cabecera, en la insignia y en el botón, no estampada en envases de terceros.
- Las fotos del gimnasio (si llegan) pueden llevar el logo negativo en una esquina lisa y oscura, respetando el área de seguridad.

### 6.2 Botones

| Botón | Fondo | Texto/glifo | Borde | Contraste |
|---|---|---|---|---|
| Principal («Agregar al carrito») | Brasa | Blanco, Inter 700 16 px | — | 5.18:1 |
| Principal en hover | Carbón | Blanco | — | 17.93:1 |
| Secundario / fantasma | transparente | Carbón | 1 px Carbón | 16.04:1 sobre Tiza |
| Fantasma en `band--dark` | transparente | Tiza | 1 px Tiza | 16.04:1 |
| Botón dentro de `band--accent` | Carbón | Blanco | — | 17.93:1 (límite con la banda 3.46:1) |
| Foco | contorno 2 px Carbón (Tiza en bandas oscuras o de acento), separación 2 px | | | 3.46:1 contra Brasa, 16.04:1 contra Tiza |

Radio de 4 px (`--radius-sm`), sin sombras, texto en caja de oración, como define `ux.md` §4.10.

### 6.3 Insignias «Oferta», «Agotado» y «Nuevo»

JetBrains Mono 500, 12 px, mayúsculas, tracking 0.04em, padding 4 × 8 px, radio 4 px, arriba a la izquierda de la foto a 8 px.

| Insignia | Fondo | Texto | Borde | Contraste |
|---|---|---|---|---|
| OFERTA | Brasa | Blanco | — | 5.18:1 |
| AGOTADO | Carbón | Blanco | — | 17.93:1 |
| NUEVO | Blanco | Carbón | 1 px Carbón | 17.93:1 |

En oferta el precio actual va en Carbón y el anterior tachado en Piedra (6.84:1 sobre Tiza, 7.65:1 sobre Blanco), con el texto oculto «Precio anterior». No se usa el rojo de error para precios: el rojo significa «algo salió mal». Agotado mantiene la imagen al 60 % de opacidad y el nombre y el precio con contraste completo (`ux.md` §2.2).

En `marca/muestra.html` la tarjeta de ejemplo «Whey Protein 33 Servidas» muestra Q240.00 con un precio anterior **inventado** (Q260.00) solo para enseñar la insignia de oferta. No es un precio real.

### 6.4 Botón de WhatsApp

**El problema:** el verde oficial de WhatsApp `#25D366` con glifo blanco da **1.98:1**. No llega al 3:1 que pide WCAG 1.4.11 para un icono que identifica un control.

**Solución recomendada (opción A): el botón va en los colores de la tienda, y el glifo identifica a WhatsApp.**

| Variante | Fondo | Glifo y texto | Contraste |
|---|---|---|---|
| Flotante (56 × 56, radio 12 px) | Brasa | Blanco | glifo 5.18:1; límite del botón 4.63 sobre Tiza, 5.18 sobre Blanco, 4.08 sobre Arena, 3.46 sobre Carbón |
| Secundario de ficha («Consultar por WhatsApp») | transparente | Carbón, borde 1 px Carbón | 16.04:1 |
| Botón en `band--accent` («Escribir por WhatsApp») | Carbón | Blanco | 17.93:1 |
| Enlace de texto | — | Carbón subrayado, glifo de 20 px | 16.04:1 |

Ventajas: cumple AA en todos los fondos, el botón flotante es el único elemento Brasa que «flota» y el cliente lo encuentra sin buscar, y no compite en color con el verde de éxito ni con las etiquetas verdes de los productos.

**Opción B (solo si el gimnasio exige el verde):** fondo `#25D366` con glifo en **Carbón** (9.04:1). El botón casi no se distingue del fondo Tiza (1.77:1), pero el glifo oscuro sí, y eso basta para 1.4.11. Nunca verde con glifo blanco.

**Glifo:** en la muestra hay un glifo **genérico** de burbuja de chat, marcado como marcador de posición. No se entrega el logotipo de WhatsApp: su uso está sujeto a las normas de marca de WhatsApp/Meta. Si el gimnasio quiere el glifo oficial, hay que descargarlo del kit de recursos oficial y aplicarlo según esas normas (sin cambiar su forma; revisar si admiten el glifo en un color distinto del verde o del blanco antes de usar la opción A con el glifo oficial).

### 6.5 Favicon, avatar y redes

- Favicon: `isotipo.svg` como `<link rel="icon" type="image/svg+xml">` más PNG de 32 × 32 de respaldo y `apple-touch-icon` de 180 × 180, exportados del mismo SVG.
- Avatar de WhatsApp Business y redes: exportar `isotipo.svg` a 640 × 640 PNG. Las plataformas lo recortan en círculo: todos los vértices de las barras quedan a 27 unidades del centro o menos (el radio del círculo es 32), así que nada se corta.
- Plantillas de publicación (fase 2): bandas a sangre en Carbón, Tiza o Brasa, titular en Archivo 800 centrado, etiqueta mono arriba y logo vertical abajo. Sin degradados ni sombras.

## 7. Qué falta para cerrar la marca

1. **Confirmar el nombre** («StideGym» o «StrideGym») y cómo se escribe (mayúsculas, junto o separado). Hasta entonces el nombre no se vectoriza.
2. Aprobación del cliente del concepto, el isotipo y la paleta. Si el gimnasio ya usa colores en su local (paredes, playeras, rótulos), pedirlos: pueden cambiar el acento.
3. Si el gimnasio tiene fotos del local o piezas de redes actuales, pedirlas para validar el tono.
4. Decidir la opción de WhatsApp (A recomendada, B si insisten en el verde).
5. Con la aprobación: vectorizar el nombre, exportar PNG (favicon 32, 180, avatar 640), preparar la versión a una tinta y pasar los tokens a `css/base/variables.css`.
