# SEO: Tienda StideGym

Versión 0.1 · 29 de noviembre de 2026 · Contenido y SEO, Koda Studio.
**Estado: BORRADOR.** Los textos de suplementos pasan por Legal antes de publicarse (`docs/legal/suplementos.md`: las reglas también valen para títulos, descripciones y textos alternativos).

Base: rutas de `docs/diseno/ux.md` §1.1, fichas de `docs/marketing/contenido/fichas-producto.md`, `vercel.json` (`cleanUrls`, `trailingSlash`, rewrite de `/producto/:slug/`, `X-Robots-Tag` en `/admin/` y `/compra/`).

`[DOMINIO]` = dominio de producción, sin definir (`docs/desarrollo/despliegue.md` §4). El nombre «StideGym» está sin confirmar (`docs/diseno/marca.md`).

---

## 1. Metadatos por página

### 1.1 Reglas comunes

- `<html lang="es-GT">` en todas las páginas (`ux.md` §3.6).
- **`title`**: 60 caracteres como máximo. Patrón: `[Tema de la página] | Tienda StideGym`. Si no cabe, se acorta a `| StideGym`.
- **`meta description`**: entre 110 y 155 caracteres en las páginas indexables, única por página, con «usted» y sin promesas de resultados ni afirmaciones de salud.
- **Un solo `<h1>` por página**, sin saltos de nivel (`h1` → `h2` → `h3`). Los titulares de banda son `h2`; las tarjetas de objetivo y de producto, `h3`.
- **`<link rel="canonical">`** absoluto, con barra final (`trailingSlash: true`), sin parámetros salvo los de §1.3.
- **Afirmaciones pendientes de confirmar.** Ningún metadato dice «envío a toda Guatemala», «productos originales» ni plazos de entrega hasta que el gimnasio confirme la cobertura, los plazos y el distribuidor autorizado (`ux.md` §5.11, `cronograma-y-flujo.md` §2). El `index.html` actual sí dice «con envío a toda Guatemala» en su `meta description`: hay que cambiarlo por el de la tabla siguiente.

### 1.2 Páginas fijas

Los conteos son de caracteres e incluyen espacios.

| Ruta | `title` | `meta description` | `h1` | Indexar |
|---|---|---|---|---|
| `/` | Tienda StideGym: suplementos y accesorios en Guatemala (54) | Proteínas, creatinas, vitaminas y accesorios en la tienda en línea de StideGym. Pague con tarjeta y recoja en el gimnasio o pida envío a domicilio. (147) | Texto del hero, por ejemplo «Suplementos para su siguiente paso» (`marca.md` §2) | Sí |
| `/tienda/` | Tienda: proteínas, creatinas y accesorios \| StideGym (52) | Vea todos los productos de la Tienda StideGym: proteínas, creatinas, pre-entrenos, vitaminas, snacks y accesorios. Filtre por objetivo, marca o precio. (151) | Tienda | Sí |
| `/carrito/` | Su carrito \| Tienda StideGym (28) | Revise los productos de su carrito antes de continuar con la compra en la Tienda StideGym. (90) | Su carrito | **No** |
| `/compra/envio/` | Datos de envío \| Tienda StideGym (32) | — (no hace falta) | Datos de envío | **No** (ya lo cubre `vercel.json`) |
| `/compra/revision/` | Revisión y pago \| Tienda StideGym (33) | — | Revise su pedido | **No** |
| `/compra/confirmacion/` | Pedido confirmado \| Tienda StideGym (35) | — | ¡Gracias por su compra! | **No** |
| `/compra/pago-no-completado/` | Su pago no se completó \| Tienda StideGym (40) | — | Su pago no se completó | **No** |
| `/ayuda/` | Preguntas frecuentes \| Tienda StideGym (38) | Respuestas sobre pedidos, envíos, pagos y productos de la Tienda StideGym. Si no encuentra la suya, escríbanos por WhatsApp. (124) | Preguntas frecuentes | Sí |
| `/ayuda/envios-y-devoluciones/` | Envíos y devoluciones \| Tienda StideGym (39) | Cómo enviamos los pedidos, cómo recogerlos en el gimnasio y qué hacer si necesita un cambio o una devolución en la Tienda StideGym. (131) | Envíos y devoluciones | Sí |
| `/terminos/` | Términos y condiciones de venta \| Tienda StideGym (49) | Condiciones de compra en la Tienda StideGym: pedidos, precios, pagos con tarjeta, entregas, cambios y devoluciones. (115) | Términos y condiciones de venta | Sí (con `noarchive` opcional) |
| `/privacidad/` | Aviso de privacidad \| Tienda StideGym (37) | Qué datos personales recoge la Tienda StideGym, para qué los usa, con quién los comparte y cómo ejercer sus derechos. (117) | Aviso de privacidad | Sí |
| `/404.html` | Página no encontrada \| Tienda StideGym (38) | — | No encontramos esta página | **No** (Vercel la sirve con estado 404) |
| `/admin/` | Panel \| Tienda StideGym (23) | — | Panel de pedidos | **No** (ya lo cubre `vercel.json`, más `Disallow` en robots) |

> El texto de `/ayuda/envios-y-devoluciones/` debe coincidir con la política que redacte Legal. Si no hay devoluciones de producto abierto, la descripción no debe sugerir lo contrario.
> Los textos legales actuales (`docs/legal/terminos-de-venta.md`, `aviso-de-privacidad.md`) tratan de «tú». La tienda usa «usted» (`ux.md`): hay que unificarlos antes de publicar.

### 1.3 Categorías

Rutas actuales: `/tienda/?categoria=<slug>` (`ux.md` §1.1).

| Slug | `title` | `meta description` | `h1` |
|---|---|---|---|
| `proteinas` | Proteínas en polvo: whey, isolate y vegetal \| StideGym (54) | Proteína whey, hidrolizada, aislada y vegetal de Beyond, Dymatize y Optimum Nutrition. Compare tamaños, sabores y precios en la Tienda StideGym. (144) | Proteínas |
| `creatinas` | Creatinas \| Tienda StideGym (27) | Creatina monohidratada Beyond, con sabor o sin sabor, en varios tamaños. Compare porciones y precios en la Tienda StideGym. (123) | Creatinas |
| `pre-entrenos` | Pre-entrenos \| Tienda StideGym (30) | Pre-entrenos en polvo para tomar antes de entrenar. Revise ingredientes, contenido de cafeína y advertencias en cada ficha de la Tienda StideGym. (145) | Pre-entrenos |
| `aminoacidos` | Aminoácidos \| Tienda StideGym (29) | Aminoácidos en polvo para preparar su bebida de entrenamiento. Revise ingredientes y contenido de cafeína en cada ficha de la Tienda StideGym. (142) | Aminoácidos |
| `vitaminas` | Vitaminas, minerales y omega-3 \| Tienda StideGym (48) | Multivitamínicos, minerales y omega-3 en cápsulas y tabletas. Revise la composición y las advertencias de cada producto en la Tienda StideGym. (142) | Vitaminas y minerales |
| `termogenicos` (propuesto en lugar de `quemadores`) | Termogénicos \| Tienda StideGym (30) | Suplementos termogénicos con cafeína. Revise ingredientes y advertencias antes de comprar. Complementan una dieta y un plan de ejercicio. (137) | Termogénicos |
| `snacks` | Barras y snacks de proteína \| Tienda StideGym (45) | Barras de proteína por unidad o en caja, de Quest y Optimum Nutrition. Revise sabores y alérgenos en cada ficha de la Tienda StideGym. (134) | Barras y snacks |
| `accesorios` | Accesorios para entrenar \| Tienda StideGym (42) | Shakers, guantes, straps y bandas de resistencia para entrenar en el gimnasio o en casa. Compre en línea en la Tienda StideGym. (127) | Accesorios |

> **Cambio propuesto a `ux.md`:** la categoría `quemadores` pasa a `termogenicos`. `suplementos.md` §4.2 pide un nombre neutro («Termogénicos» o «Control de peso»), nunca uno que sugiera quemar grasa. Si la categoría solo tiene ABS Burner y Legal no lo aprueba, la categoría no se publica. Afecta a la navegación, a los filtros y a la URL (lo aplica `disenador-ui` / desarrollo).
> Las descripciones de `termogenicos` y `pre-entrenos` deben pasar por Legal junto con sus fichas.

### 1.4 Objetivos

Rutas: `/tienda/?objetivo=<slug>`. Son filtros del catálogo; **no se indexan por separado** (canonical a `/tienda/`) hasta que tengan texto propio aprobado.

| Objetivo | Texto de la tarjeta (`ux.md` §2.1) |
|---|---|
| Ganar masa | «Proteínas y ganadores para acompañar su entrenamiento de fuerza.» (`marca.md` §2) |
| Definir | «Proteínas aisladas y productos para acompañar su plan de alimentación.» |
| Energía | «Pre-entrenos y aminoácidos con cafeína. Revise las advertencias.» |
| Recuperación | Ver nota |

> **Para Legal:** «Recuperación» y «Definir» como nombres de objetivo pueden leerse como una promesa de efecto. Alternativas neutras: «Después de entrenar» y «Etapa de definición». La asignación de productos a cada objetivo la valida un entrenador o un nutricionista del gimnasio (`ux.md` §5.7).
> En «Por qué comprar aquí» (`ux.md` §2.1), «Asesoría por WhatsApp» puede sugerir consejo profesional, y la tienda no da consejo médico ni nutricional (`marca.md` §2). Proponemos «Consultas por WhatsApp». «Productos originales» y «Envío a toda Guatemala» solo se publican cuando el gimnasio los confirme.

### 1.5 Ficha de producto (`/producto/<slug>/`)

| Elemento | Regla |
|---|---|
| `title` | `[Nombre del producto] [Marca] [Tamaño principal] \| Tienda StideGym`. Si pasa de 60 caracteres, se quita el tamaño y luego «Tienda». Ejemplo: «Nebula Hidrolized Beyond 2.2 kg \| Tienda StideGym» (49 caracteres) |
| `meta description` | La descripción corta de la ficha (≤ 160), con los [DATO DE ETIQUETA] ya sustituidos. **Una ficha con marcadores sin sustituir no se publica** |
| `h1` | El nombre del producto, sin la marca (la marca va en la etiqueta mono de encima) |
| `canonical` | `https://[DOMINIO]/producto/<slug>/`, **sin** `?tamano=` ni `?sabor=`. Todas las variantes apuntan a la ficha base |
| Producto agotado | Se mantiene indexado si se va a reponer (con `availability` OutOfStock). Si se retira del catálogo: 301 a la categoría o 410 |
| Producto inexistente | Estado 404 real, no una página 200 que diga «ya no está disponible» (ver §5.3) |

---

## 2. Slugs de producto

### 2.1 Reglas

- Minúsculas, sin tildes ni «ñ» (ñ → n), palabras separadas por guion, sin signos.
- Formato: `[marca]-[producto]` o `[producto]-[marca]`, como se busca el producto. Se incluye el tamaño **solo** cuando la presentación es en realidad otro producto (por ejemplo, otro número de servidas con otra fórmula).
- Sin precio, sabor, año ni palabras de promesa («quemador», «mejor», «oferta»).
- **Un slug publicado no se cambia.** Si hay que cambiarlo, se añade una redirección 301 en `vercel.json`.

### 2.2 Lista

| # | Producto | Slug |
|---|---|---|
| 1 | Whey Protein 33 Servidas (Beyond) | `whey-protein-beyond-33-servidas` |
| 2 | Nebula Hidrolized (Beyond), 2.2 kg y 1 kg | `nebula-hidrolized-beyond` |
| 3 | Creatine Monoh. 200 Serv. (Beyond) | `creatina-monohidratada-beyond-200-servidas` |
| 4 | Creatine Beyond, 160 y 80 Serv. | `creatina-beyond` |
| 5 | Shock Nitric Oxide 3.0 (Beyond) | `shock-nitric-oxide-3-0-beyond` |
| 6 | ABS Burner 65 Servidas (Beyond) | `abs-burner-beyond-65-servidas` |
| 7 | Picolinato de Cromo 60 caps | `picolinato-de-cromo-60-capsulas` |
| 8 | Citrato de Magnesio 90 caps | `citrato-de-magnesio-90-capsulas` |
| 9 | ISO100 Hydrolyzed (Dymatize) | `dymatize-iso100-hydrolyzed` |
| 10 | Gold Standard 100% Plant (ON) | `optimum-nutrition-gold-standard-100-plant` |
| 11 | Essential Amino Energy (ON) | `optimum-nutrition-essential-amino-energy` |
| 12 | Opti-Men (ON) | `optimum-nutrition-opti-men` |
| 13 | Opti-Women (ON) | `optimum-nutrition-opti-women` |
| 14 | Omega-3 (aceite de pescado) | `omega-3-aceite-de-pescado` (con la marca delante cuando se elija) |
| 15 | Quest Bar | `quest-bar` |
| 16 | Protein Crisp Bar (ON) | `optimum-nutrition-protein-crisp-bar` |
| 17 | Shaker 28 oz | `shaker-28-oz` (o `blenderbottle-classic-28-oz` / `shaker-stidegym-28-oz`) |
| 18 | Guantes de entrenamiento | `guantes-de-entrenamiento` |
| 19 | Straps de levantamiento | `straps-de-levantamiento` |
| 20 | Bandas de resistencia | `bandas-de-resistencia` |

Agotados que entran al reponerse: `overload-ganador-de-peso-beyond`, `whey-protein-beyond-2-2-kg` (o tamaño de la ficha 1, si es la misma fórmula), `venus-beyond`, `femme-iso-protein` y `probioticos-10-billones-90-capsulas` (sin «billones» si la etiqueta dice otra cifra). «Precursor»: sin slug hasta que Legal decida (`suplementos.md` §4.1).

> **Agrupación de tamaños:** Nebula 2.2 kg / 1 kg y Creatine Beyond 160 / 80 se proponen como un solo producto con selector de tamaño, si la etiqueta confirma que es la misma fórmula. Así la ficha suma las búsquedas de los dos tamaños y no compiten entre sí. Si las fórmulas son distintas, cada uno lleva su slug con el tamaño.

### 2.3 Redirecciones desde Wix

Las URL viejas de la tienda Wix (formato habitual `/product-page/<slug>`, **[VERIFICAR]** con el sitio real) se redirigen con 301 a la ficha nueva equivalente. Los productos que no pasan a la tienda nueva (por ejemplo, «Precursor») redirigen a la categoría, no a Inicio. La tabla la arma `coordinador-operaciones` en T25 (`plan.md`) a partir de esta lista.

---

## 3. Datos estructurados (JSON-LD)

### 3.1 Cuándo se puede usar `Product`

Solo cuando se cumplen **todas** estas condiciones:

1. El producto está publicado en la tienda (y, si es suplemento, con registro sanitario verificado y la ficha aprobada por Legal).
2. Tiene **precio real en quetzales**. Los complementos con [precio a definir] **no llevan marcado `Product`** hasta tener precio.
3. Los datos del marcado coinciden con lo que se ve en la página (precio, disponibilidad, nombre, imagen). Google penaliza el marcado que no coincide.
4. La disponibilidad sale del stock real que consulta la página, no de un valor fijo.

Nunca se usa:

- `aggregateRating` ni `review`: no hay reseñas verificables y `suplementos.md` §1.8 desaconseja testimonios.
- Propiedades de salud o medicina (`hasHealthAspect`, `MedicalEntity`, `DietarySupplement` con `healthCondition` o similares). Marcar un efecto en datos estructurados es una afirmación de salud igual que escribirla.
- `award` ni etiquetas «Más vendido».

### 3.2 Campos

**Producto con un solo tamaño y sabor: `Product`**

| Campo | Valor | Obligatorio |
|---|---|---|
| `@context`, `@type` | `https://schema.org`, `Product` | Sí |
| `name` | Nombre de la ficha | Sí |
| `image` | URL absolutas de las fotos originales (mínimo 1200 px; ideal 1:1, 4:3 y 16:9) | Sí |
| `description` | La descripción corta | Sí |
| `brand` | `{ "@type": "Brand", "name": "Beyond" }` | Sí |
| `sku` | SKU interno de la variante (`ux.md` §5.5) | Sí |
| `gtin13` / `gtin12` | Código de barras del envase [DATO DE ETIQUETA] | Si existe |
| `category` | Nombre de la categoría de la tienda | Recomendado |
| `url` | Canonical de la ficha | Sí |
| `offers.@type` | `Offer` | Sí |
| `offers.price` | Número sin símbolo ni separador de miles: `390.00` | Sí |
| `offers.priceCurrency` | `GTQ` | Sí |
| `offers.availability` | `https://schema.org/InStock`, `OutOfStock` o `LimitedAvailability` (5 o menos) | Sí |
| `offers.itemCondition` | `https://schema.org/NewCondition` | Sí |
| `offers.url` | Canonical (o con `?tamano=&sabor=` en variantes) | Sí |
| `offers.seller` | `{ "@type": "Organization", "name": "StideGym" }` | Recomendado |
| `offers.priceValidUntil` | Solo si hay oferta con fecha de fin | Si hay oferta |
| `offers.shippingDetails` | `OfferShippingDetails` con `shippingDestination` (`addressCountry: GT`), tarifa y plazos | Cuando el gimnasio defina tarifas y plazos |
| `offers.hasMerchantReturnPolicy` | `MerchantReturnPolicy` con lo que diga la política de Legal | Cuando exista la política |

**Producto con tamaños o sabores: `ProductGroup`** con `productGroupID`, `variesBy` y `hasVariant`. Google solo admite en `variesBy` tamaño, color, material, diseño (`pattern`), edad y género sugeridos; el sabor no está en la lista **[VERIFICAR]** la documentación vigente. Por eso se usa `variesBy: "https://schema.org/size"` y el sabor va en el `name` de cada variante (no se marca como `pattern`, que significa otra cosa). Cada variante en `hasVariant` es un `Product` con un `Product` por variante, cada uno con su `sku`, `size`, `name` («Nebula Hidrolized 2.2 kg, chocolate») y su `offers`.

Ejemplo mínimo (ficha 1, con los datos que faltan marcados):

```json
{
  "@context": "https://schema.org",
  "@type": "Product",
  "name": "Whey Protein 33 Servidas",
  "image": ["https://[DOMINIO]/recursos/productos/whey-protein-beyond-33-servidas-1x1.jpg"],
  "description": "[descripción corta con los datos de etiqueta sustituidos]",
  "brand": { "@type": "Brand", "name": "Beyond" },
  "sku": "[SKU]",
  "category": "Proteínas",
  "url": "https://[DOMINIO]/producto/whey-protein-beyond-33-servidas/",
  "offers": {
    "@type": "Offer",
    "price": "240.00",
    "priceCurrency": "GTQ",
    "availability": "https://schema.org/InStock",
    "itemCondition": "https://schema.org/NewCondition",
    "url": "https://[DOMINIO]/producto/whey-protein-beyond-33-servidas/",
    "seller": { "@type": "Organization", "name": "StideGym" }
  }
}
```

### 3.3 Otros marcados

| Página | Marcado |
|---|---|
| Ficha, categoría, ayuda | `BreadcrumbList` que refleje las migas visibles («Inicio / Tienda / Proteínas / Nebula Hidrolized») |
| Inicio | `Organization` (nombre, `url`, `logo` cuadrado ≥ 112 px, `sameAs` con las redes del gimnasio) y `WebSite` (nombre, `url`). Sin `SearchAction` |
| Página del gimnasio o pie | `ExerciseGym` (subtipo de `LocalBusiness`) con dirección, teléfono y horario, **solo** cuando el gimnasio confirme esos datos |
| Preguntas frecuentes | `FAQPage` no da resultados enriquecidos a tiendas en Google; se puede omitir |

### 3.4 Cómo se inserta (decisión de desarrollo)

- La CSP de `vercel.json` (`script-src 'self'`) no ejecuta scripts en línea, pero un bloque `<script type="application/ld+json">` es un bloque de datos: el navegador no lo ejecuta y la CSP no lo bloquea. Aun así, el contrato 3 de `CLAUDE.md` prohíbe `<script>` en línea. **Desarrollo decide** entre (a) admitir los bloques JSON-LD como excepción documentada, o (b) crearlos desde un módulo de `js/` (`document.createElement('script')`, `type = 'application/ld+json'`, `textContent = JSON.stringify(...)`). Google lee los dos.
- La ficha es una sola página (`/producto/index.html`) que se rellena con JavaScript. Google ejecuta JavaScript y leerá título, descripción y JSON-LD, aunque con retraso. **Los rastreadores de vista previa de WhatsApp, Facebook y X no ejecutan JavaScript** (ver §4.3).

---

## 4. Open Graph y tarjetas sociales

### 4.1 Etiquetas en todas las páginas indexables

| Etiqueta | Valor |
|---|---|
| `og:site_name` | `Tienda StideGym` |
| `og:locale` | `es_LA` **[VERIFICAR]** que Meta acepte `es_GT`; si no, `es_LA` |
| `og:type` | `website` (en fichas, `product`; ver 4.2) |
| `og:title` | El `title` sin «\| Tienda StideGym» (el nombre ya va en `og:site_name`) |
| `og:description` | La `meta description` |
| `og:url` | El canonical |
| `og:image` | URL absoluta HTTPS, 1200 × 630 px, JPG o PNG, menos de 300 KB (WhatsApp descarta imágenes muy pesadas **[VERIFICAR]** el límite vigente) |
| `og:image:alt` | Descripción de la imagen, con las reglas de texto alternativo de las fichas |
| `twitter:card` | `summary_large_image` |

Imagen por defecto (Inicio, tienda, ayuda, legales): logo vertical de StideGym en banda Carbón, con la etiqueta mono «TIENDA EN LÍNEA» (`marca.md` §6.5). Sin promesas en la imagen.

### 4.2 Fichas de producto

- `og:type` = `product`, con `product:price:amount` (`390.00`) y `product:price:currency` (`GTQ`). Sin precio definido, no se ponen las etiquetas de precio.
- `og:image`: foto original del producto sobre fondo Arena (`marca.md` §6.1), en 1200 × 630 con el envase centrado o en 1200 × 1200. Nunca capturas de Wix.

### 4.3 Problema: vistas previas al compartir una ficha por WhatsApp

`vercel.json` sirve el mismo `producto/index.html` para todas las fichas y el contenido se carga con JavaScript. WhatsApp, Facebook y X leen solo el HTML inicial, así que **todas las fichas compartidas mostrarán la misma vista previa genérica**. La tienda vende mucho por WhatsApp (`ux.md` §1.2), así que esto importa.

Opciones para desarrollo:

1. **Generar un HTML estático por producto** (`producto/<slug>/index.html`) con sus metadatos, su Open Graph y su JSON-LD, con un script que se ejecuta cuando cambia el catálogo y cuyo resultado se sube al repositorio. No es un bundler ni cambia el código del front, pero hay que acordarlo con el contrato «sin build».
2. Aceptar la vista previa genérica en la v1 y, en el `og:description` de `producto/index.html`, poner un texto que sirva para cualquier producto.

Recomendamos la opción 1: con 20 productos el archivo generado es pequeño y además mejora la indexación en Google.

---

## 5. Robots, sitemap e indexación

### 5.1 `robots.txt` (en la raíz)

```
User-agent: *
Disallow: /admin/
Disallow: /*?*orden=
Disallow: /*?*precio=
Disallow: /*?*marca=

Sitemap: https://[DOMINIO]/sitemap.xml
```

- `/compra/` y `/carrito/` **no** van en `Disallow`: llevan `noindex` y Google tiene que poder rastrearlas para verlo. `/compra/` ya lo trae en `vercel.json`. **Falta añadir** `/carrito/` con `X-Robots-Tag: noindex` en `vercel.json` (o `<meta name="robots" content="noindex">` en `carrito/index.html`).
- Las combinaciones de filtros (`orden`, `precio`, `marca`) no se rastrean para no gastar presupuesto de rastreo en miles de URL casi iguales. `categoria` sí se rastrea.
- `404.html`: `<meta name="robots" content="noindex">`.
- **Previews de Vercel y staging:** no deben indexarse. **[VERIFICAR]** que Vercel envíe `X-Robots-Tag: noindex` en los despliegues de preview (lo hace por defecto en las URL `*.vercel.app` de preview). Si se usa un subdominio de pruebas (`nueva.[DOMINIO]`, `despliegue.md` §4), hay que añadirle `noindex` a mano y quitarlo al pasar a producción.

### 5.2 `sitemap.xml`

Archivo estático en la raíz. Incluye solo URL canónicas, indexables y que respondan 200.

| Incluir | No incluir |
|---|---|
| `/` | `/carrito/` |
| `/tienda/` | `/compra/*` |
| `/tienda/?categoria=<slug>` de cada categoría publicada (ver 5.3) | `/admin/` |
| `/producto/<slug>/` de cada producto publicado (agotados que se van a reponer, sí; retirados, no) | URL con `?tamano=`, `?sabor=`, `?objetivo=`, `?orden=`, `?precio=`, `?marca=` |
| `/ayuda/`, `/ayuda/envios-y-devoluciones/` | `/404.html` |
| `/terminos/`, `/privacidad/` | Productos sin precio o sin aprobación de Legal |

- `<lastmod>` con la fecha real del último cambio del contenido de la página (no la fecha del despliegue). Sin `<priority>` ni `<changefreq>`: Google los ignora.
- **Quién lo actualiza:** el catálogo vive en Supabase y el sitemap es estático. Hay que regenerarlo cada vez que se publique o despublique un producto: con el mismo script de §4.3 o a mano desde el panel. Lo define desarrollo; documentarlo en el runbook (T24).
- Enviar el sitemap en Google Search Console con la cuenta del gimnasio (propiedad de dominio, verificada por DNS).

### 5.3 Notas para desarrollo

- **Categorías con parámetro.** `/tienda/?categoria=proteinas` funciona, pero el título, la descripción y el canonical se ponen con JavaScript. Para que cada categoría tenga su propio HTML (y su vista previa al compartirla), conviene a medio plazo rutas `/tienda/proteinas/` con un rewrite, igual que las fichas. Si se mantiene el parámetro: canonical de cada categoría a sí misma (`/tienda/?categoria=proteinas`), y de cualquier combinación con otros filtros a la categoría sola.
- **Producto inexistente:** hoy el rewrite sirve `producto/index.html` (200) para cualquier slug. La página debe poner `<meta name="robots" content="noindex">` cuando el slug no existe, para no indexar páginas vacías. Con la opción 1 de §4.3, un slug inexistente cae en `404.html` con estado 404 real.
- **Imágenes:** nombre de archivo con el slug (`nebula-hidrolized-beyond-2-2-kg-chocolate.jpg`), `width` y `height` en el HTML y texto alternativo según las fichas.
