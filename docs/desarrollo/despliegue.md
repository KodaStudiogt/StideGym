# Despliegue: Vercel + Supabase

DevOps de Koda Studio · 2026-11-29 · Estado: borrador. Nada de esto se ha ejecutado todavía: no hay proyectos creados ni dominios conectados.

Principio (de `docs/operaciones/cronograma-y-flujo.md`): **todas las cuentas se abren a nombre del gimnasio.** Koda entra como colaborador con acceso delegado, nunca con las contraseñas del titular. Así el gimnasio puede cambiar de proveedor sin depender de Koda.

---

## 1. Entornos

| Entorno | Rama de Git | Vercel | Supabase | Recurrente | WhatsApp |
| --- | --- | --- | --- | --- | --- |
| Local | cualquiera | — (servidor estático local) | `supabase start` (Docker) | modo de pruebas | número de prueba de Meta |
| Preview | `develop`, `desarrollo/*` y cada PR | URL de preview automática | proyecto **`stidegym-pruebas`** | modo de pruebas | número de prueba de Meta |
| Producción | `main` | dominio del gimnasio | proyecto **`stidegym-produccion`** | modo real | número verificado del gimnasio |

- `develop` es la rama de integración; `main` solo recibe merges revisados desde `develop` y **cada push a `main` publica en producción**.
- Regla: un preview nunca habla con la base de producción ni usa credenciales reales.
- Pendiente: `docs/direccion/plan.md` (T07) dice que `main` despliega a *staging*. Esta guía propone `main` = producción y previews = pruebas; hay que cerrarlo con Dirección de proyectos.

## 2. Crear el proyecto de Supabase (dos veces: pruebas y producción)

Lo hace el titular del gimnasio con DEV acompañando.

1. El gimnasio crea una cuenta en supabase.com con un correo del negocio (no personal) y una **organización a su nombre** (`StideGym`). Activa la verificación en dos pasos.
2. Invita a Koda a la organización con rol **Developer** (o Administrator solo durante el alta). Se añade un segundo administrador del gimnasio (riesgo R5 de operaciones).
3. Crea los proyectos `stidegym-pruebas` y `stidegym-produccion`. Región: la más cercana a Guatemala disponible (por decidir; probablemente una región de EE. UU. este). La contraseña de la base la genera Supabase y la guarda el gimnasio en su gestor de contraseñas; no se comparte por chat.
4. Plan: pruebas en Free; producción en Pro si se quieren copias de seguridad diarias y que el proyecto no se pause por inactividad (ver `docs/finanzas/pasarela-y-cotizacion.md`).
5. Anotar de cada proyecto el **Project Ref** (aparece en la URL `https://<PROJECT_REF>.supabase.co`) y la **clave publicable** (anon). Ambos son públicos.
6. Backend enlaza y aplica: `supabase link --project-ref <PROJECT_REF>`, `supabase db push`, `supabase functions deploy crear-pago webhook-pago whatsapp-notificar`.
7. Auth → URL Configuration: *Site URL* = dominio de producción (o la URL de preview en pruebas) y *Redirect URLs* = `https://<dominio>/admin/` (en pruebas, el patrón de previews de Vercel del proyecto). Desactivar el registro abierto: solo los administradores invitados entran.
8. Storage: bucket público de solo lectura para fotos de producto (lo crea backend en las migraciones). La URL pública es `https://<PROJECT_REF>.supabase.co/storage/v1/object/public/...`, que es lo que permite la CSP.

### Secretos de las Edge Functions

Se cargan con `supabase secrets set NOMBRE=valor --project-ref <PROJECT_REF>` o desde el panel (Edge Functions → Secrets), **en sesión acompañada y escritos por una persona autorizada del gimnasio**. Nunca se envían por chat o correo ni se guardan en el repo. La lista de nombres está en `supabase/functions/.env.example`:

| Secreto | De dónde sale | Pruebas | Producción |
| --- | --- | --- | --- |
| `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY` | Los inyecta Supabase en las Edge Functions | automático | automático |
| `RECURRENTE_PUBLIC_KEY`, `RECURRENTE_SECRET_KEY` | Panel de Recurrente del gimnasio (nombres por confirmar con su documentación) | claves de prueba | claves reales |
| `RECURRENTE_WEBHOOK_SECRET` | Al registrar el webhook en Recurrente | el de pruebas | el de producción |
| `WHATSAPP_TOKEN` | Token permanente de usuario del sistema en Meta Business | token de prueba | token del número verificado |
| `WHATSAPP_PHONE_NUMBER_ID` | WhatsApp Manager | número de prueba | número real |
| `WHATSAPP_APP_SECRET` | App de Meta (para verificar `X-Hub-Signature-256`) | | |
| `WHATSAPP_VERIFY_TOKEN` | Lo generamos nosotros (aleatorio largo) para el handshake del webhook de Meta | | |
| `NUMERO_AVISOS_GIMNASIO` | Número que recibe los avisos de pedido (operaciones, punto 18) | número de DEV | número del gimnasio |

Webhooks que hay que registrar en los proveedores:

- Recurrente → `https://<PROJECT_REF>.supabase.co/functions/v1/webhook-pago` (uno por entorno).
- Meta (si se reciben estados de entrega de mensajes) → la función que decida backend.

## 3. Crear el proyecto de Vercel

1. El gimnasio crea una cuenta y un **equipo a su nombre** en vercel.com (plan Hobby no permite uso comercial: para una tienda hace falta **Pro**; confirmar en `docs/finanzas/pasarela-y-cotizacion.md`). Invita a Koda como miembro.
2. Conectar el repositorio de GitHub (pendiente: en qué organización vive el repo y si el gimnasio tiene acceso; ver §7).
3. Ajustes del proyecto:
   - Framework Preset: **Other**. Build Command: vacío (sin build). Output Directory: la raíz (`.`). Install Command: vacío.
   - Production Branch: `main`. Previews: activados para el resto de ramas y PR.
   - Deployment Protection: proteger los previews (Vercel Authentication) para que no los indexe nadie ni se compartan sin querer.
4. Variables de entorno en Vercel: **ninguna por ahora**. El sitio es estático y no hay build que las lea; la configuración pública (URL de Supabase y clave publicable) va en `js/configuracion/entorno.js`. Nunca se pone en Vercel ni en el front la `service_role` ni claves de Recurrente o Meta.
5. `vercel.json` ya trae `cleanUrls`, `trailingSlash`, el rewrite de `/producto/<slug>/`, las cabeceras de seguridad y la caché. `.vercelignore` evita publicar `docs/`, `supabase/`, `*.md`, `.claude/` y `marca/`.

### CSP: marcadores que hay que sustituir antes del primer preview

| Marcador / valor en `vercel.json` | Qué es | Estado |
| --- | --- | --- |
| `<PROJECT_REF>` (en `connect-src` e `img-src`) | Ref del proyecto de Supabase | Pendiente. Con dos proyectos y un solo `vercel.json` para todos los entornos hay que listar los dos refs o decidir otra estrategia (§7) |
| `https://app.recurrente.com` (en `form-action`) | Dominio del checkout alojado de Recurrente | **Por verificar** con la documentación de Recurrente y con un checkout de prueba real. Solo hace falta si la salida a la pasarela se hace con un `<form>`; si se hace con `fetch` a `crear-pago` + `location.assign(url)`, `form-action 'self'` basta y se puede quitar |
| `frame-src 'none'` | No se usa iframe de la pasarela | Confirmado por arquitectura |

Cómo probar la CSP en un preview: abrir cada ruta con la consola del navegador abierta y comprobar que no hay violaciones; hacer un recorrido completo de compra en modo de pruebas hasta la confirmación; entrar en `/admin/` y subir una foto. Comprobar las cabeceras con `curl -sI https://<url-preview>/`.

## 4. Dominio

1. Averiguar quién tiene el dominio actual (bloqueo 8 de `docs/direccion/plan.md`). Si está registrado en Wix: desbloquearlo, pedir el código de autorización y transferirlo a un registrador a nombre del gimnasio (5 a 7 días). Si solo se apunta el DNS, no hace falta transferir.
2. Mientras la tienda Wix siga viva, no se toca el DNS del dominio principal. Se prueba en la URL de Vercel o en un subdominio (por ejemplo `nueva.<dominio>`).
3. En Vercel → Domains: añadir el apex y `www`, elegir cuál es el principal y redirigir el otro. Crear en el DNS los registros exactos que indique Vercel (A del apex y CNAME de `www`). Bajar el TTL a 300 s un día antes del cambio.
4. Esperar el certificado HTTPS y verificar. HSTS va con `includeSubDomains; preload`: **antes de producción, confirmar que ningún subdominio del gimnasio sirve solo por HTTP** (o quitar `includeSubDomains`/`preload`). No enviar el dominio a la lista de preload hasta que todo esté estable: salir de ella tarda meses.
5. Redirecciones de las URL viejas de Wix: tabla en T25; se añaden como `redirects` (301) en `vercel.json`.
6. Correo: si se usa Resend para los recibos, el remitente y los registros SPF/DKIM/DMARC del dominio se coordinan con backend antes de tocar el DNS, para no romper el correo que ya tenga el gimnasio.
7. Verificación del dominio en Meta Business, si Meta la pide (registro TXT o meta-tag; la meta-tag no choca con la CSP).

## 5. Checklist antes de publicar (cada merge a `main`)

- [ ] CI en verde (cuando exista: Playwright + axe sobre el preview).
- [ ] Cambios revisados en PR de `develop` a `main`.
- [ ] Migraciones aplicadas primero en pruebas y compatibles con el código que hoy está en producción.
- [ ] Secretos de producción cargados y sin cambios pendientes; ningún secreto en el diff.
- [ ] `js/configuracion/entorno.js` apunta a producción en `main`.
- [ ] CSP probada en el preview de esa misma versión: cero violaciones en consola, compra de prueba completa.
- [ ] Plan de reversión escrito en el PR (qué deployment se promueve si falla y si hay migración que revertir).

## 6. Cómo revertir

**Se define antes de cada despliegue.**

| Qué falló | Cómo se revierte | Tiempo |
| --- | --- | --- |
| Sitio (HTML/CSS/JS, `vercel.json`) | Vercel → Deployments → el último deployment de producción bueno → **Instant Rollback** (o *Promote to Production*). Después, `git revert` del merge en `main` para que el siguiente push no vuelva a publicar el fallo | Segundos |
| Edge Function | Volver a desplegar la versión anterior: `git checkout <commit-bueno> -- supabase/functions/<nombre>` y `supabase functions deploy <nombre> --project-ref <ref-produccion>` | Minutos |
| Migración de base de datos | No se deshace a mano en producción. Se escribe una migración nueva que revierte el cambio, se prueba en pruebas y se aplica. Por eso las migraciones son aditivas (primero se añade, después se deja de usar, al final se borra). Último recurso: restaurar la copia de seguridad (plan Pro, o PITR si se contrata), sabiendo que se pierden los pedidos posteriores | Minutos a horas |
| Secreto expuesto o erróneo | Rotarlo en el proveedor (Recurrente, Meta), cargar el nuevo con `supabase secrets set` y redesplegar las funciones que lo usan. Si se filtró en Git, rotar siempre: borrar el commit no basta | Minutos |
| Dominio / DNS | Restaurar los registros anteriores (anotarlos antes del cambio). Con TTL de 300 s el efecto es rápido | Minutos |
| Pasarela en modo real con errores | Despublicar el botón de pago (deploy anterior) y atender por WhatsApp; los pedidos «pendiente» no se cobran | Minutos |

## 7. Pendiente de decidir

- Organización de GitHub del repositorio y acceso del gimnasio (el plan habla de `KodaStudiogt/tienda-gimnasio`; este repo es `stidegym`).
- `main` = producción (esta guía) o `main` = staging (plan T07).
- Cómo distingue el front pruebas y producción sin build: dos refs en la CSP y selección por `location.hostname` en `entorno.js`, o un archivo de configuración por rama.
- Dominio exacto del checkout de Recurrente y si la salida es por `<form>` o por `location.assign`.
- Región de Supabase y planes (Vercel Pro, Supabase Free/Pro).
- Si se usa Resend (y su `RESEND_API_KEY` y remitente) o el respaldo por correo va por otro canal.
