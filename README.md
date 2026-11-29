# StideGym · Tienda en línea

Tienda en línea de StideGym (Guatemala): proteínas, suplementos y accesorios, con carrito, pago con tarjeta mediante pasarela (checkout alojado), botón de WhatsApp Business para consultas e integración con la WhatsApp Cloud API de Meta.

Proyecto de **Koda Studio**.

## Estado
- Documentación por departamento en `docs/` (índice: [`docs/README.md`](docs/README.md)).
- Identidad aprobada en `marca/`.
- Tienda navegable con catálogo de demostración en la rama `desarrollo/v1`; pago con Recurrente y avisos por WhatsApp Cloud API pendientes de las cuentas del gimnasio.

## Estructura
| Carpeta | Contenido |
| --- | --- |
| raíz, `tienda/`, `producto/`, `carrito/`, `compra/`, `ayuda/`… | Páginas del sitio (HTML estático) |
| `css/`, `js/`, `recursos/` | Estilos, módulos y recursos que se publican |
| `supabase/` | Migraciones, pruebas y Edge Functions |
| `marca/` | Archivos fuente de la identidad |
| `docs/` | Documentación por departamento (no se publica) |

Las cifras de proveedores (comisiones, tarifas de Meta, planes) están sin verificar: cada documento indica qué falta confirmar.
