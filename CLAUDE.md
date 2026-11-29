# StideGym · Tienda en línea

Tienda en línea de StideGym (gimnasio en Guatemala): proteínas, suplementos y accesorios, con carrito en el navegador, pago con tarjeta en el checkout alojado de Recurrente y avisos por WhatsApp Cloud API. Proyecto de Koda Studio para el cliente; las cuentas (Vercel, Supabase, Recurrente, Meta, dominio) son del gimnasio.

Alcance, arquitectura y tareas: `docs/direccion/plan.md`. Rutas, pantallas y sistema de diseño: `docs/diseno/ux.md`. Despliegue: `docs/desarrollo/despliegue.md`.

## Stack
- **Front:** sitio estático en Vercel. HTML + CSS + ES modules, **sin build ni bundler**. Lo que está en el repo es lo que se publica (salvo lo excluido en `.vercelignore`).
- **Datos:** Supabase (Postgres + RLS, Auth con enlace mágico para `/admin`, Storage para fotos de producto).
- **Edge Functions** (`supabase/functions/`): `crear-pago` (pública), `webhook-pago` (solo la llama Recurrente), `whatsapp-notificar` (interna, la invoca `webhook-pago`).
- **Pagos:** Recurrente, checkout alojado por redirección. Los datos de tarjeta nunca pasan por el sitio.
- **Mensajería:** WhatsApp Cloud API (plantillas aprobadas) y enlaces `wa.me` para consultas.

## Estructura
- `index.html` y una carpeta con `index.html` por ruta de `docs/diseno/ux.md` (`tienda/`, `producto/`, `carrito/`, `compra/...`, `ayuda/...`, `terminos/`, `privacidad/`), `404.html` y `admin/`.
- `css/base/` (`tokens.css`, `reset.css`), `css/componentes/`, `css/diseno/`.
- `js/configuracion/` (`selectores.js`, `entorno.js`), `js/modelos/`, `js/vistas/`, `js/controladores/`, `js/utilidades/`; entrada en `js/principal.js`.
- `recursos/`: imágenes, iconos y fuentes que se publican.
- `supabase/`: `config.toml`, `functions/`, `migrations/` (las llena backend).
- `docs/`: documentación (no se publica).

## Contratos que no se rompen
1. **El precio siempre se recalcula en el servidor.** El carrito guarda solo `{ variante_id, cantidad }`; el precio que se muestra es orientativo. `crear-pago` ignora cualquier precio que venga del navegador, lee precio y existencias de `variantes`, suma el envío por zona y congela el pedido.
2. **Un pedido pasa a «pagado» solo por el webhook firmado de Recurrente** (`webhook-pago`: firma verificada e idempotente). La página de confirmación solo consulta el estado; nunca confía en los parámetros de la URL de regreso.
3. **CSP sin inline.** `vercel.json` no permite `'unsafe-inline'` ni `'unsafe-eval'`: nada de `<style>`, `style="…"`, `<script>` en línea ni manejadores `onclick=`. Todo CSS va en archivos de `css/` y todo JS en módulos de `js/`. La salida a Recurrente es una navegación normal (sin iframe ni script de la pasarela). Cualquier dominio nuevo en la CSP se justifica y se prueba en un preview.
4. **Colores como tokens en `css/base/tokens.css`.** Ningún otro CSS escribe hex, `rgb()` ni nombres de color: los componentes usan solo tokens semánticos (`--color-*`). Al llegar la marca solo cambia la capa `--palette-*`.
5. **Selectores `data-js` centralizados** en `js/configuracion/selectores.js`.
6. **RLS siempre activa:** la clave pública solo lee productos publicados y variantes activas; nadie sin sesión lee ni escribe `pedidos` ni `eventos`.

## Diseño
Sale de `docs/diseno/ux.md` (estructura, pantallas, tokens, accesibilidad WCAG 2.2 AA) y de la identidad del gimnasio en `marca/` y `docs/diseno/marca.md` (aprobada por el cliente: Carbón, Brasa y Chispa; Archivo, Inter y JetBrains Mono alojadas en `recursos/fuentes/`). Reglas: bandas a sangre, etiquetas mono en mayúsculas, radios ≤ 12 px, sin sombras ni degradados; trato de «usted».

## Cómo probar en local
- **Sitio:** servir la raíz con cualquier servidor estático, por ejemplo `python3 -m http.server 8000` y abrir `http://localhost:8000/`. Ojo: un servidor local no aplica las cabeceras de `vercel.json` (CSP incluida) ni el rewrite de `/producto/<slug>/`; la CSP se comprueba en un preview de Vercel.
- **Backend:** `supabase start` (Docker) levanta Postgres, Auth y Storage locales; `supabase db reset` aplica `migrations/`; `supabase functions serve --env-file supabase/functions/.env` sirve las Edge Functions. Copiar `supabase/functions/.env.example` a `.env` y rellenar con credenciales de **sandbox**.
- Pagos con el modo de pruebas de Recurrente y WhatsApp con el número de prueba de Meta. Nunca con credenciales reales en local.

## Secretos
- **Los secretos nunca se escriben en el repo**: ni en código, ni en `docs/`, ni en commits, ni en issues o PR.
- Viven solo en Supabase (`supabase secrets set`) y, si hiciera falta algo en el front, solo valores públicos (URL de Supabase y clave publicable) en `js/configuracion/entorno.js`.
- La `service_role`, las claves de Recurrente y los tokens de Meta solo existen como secretos de las Edge Functions. Los carga una persona autorizada del gimnasio en sesión acompañada; no se piden por chat ni por correo.
- `supabase/functions/.env.example` lista los nombres; `.env*` está en `.gitignore`.
