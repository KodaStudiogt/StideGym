// Configuración pública del cliente. Aquí solo van valores PÚBLICOS:
// la URL del proyecto de Supabase y su clave publicable (anon/publishable), protegida por RLS.
// Nunca se escriben aquí service_role, claves de Recurrente ni tokens de Meta.
// TODO: decidir cómo se selecciona pruebas o producción (ver docs/desarrollo/despliegue.md).
export const ENTORNO = Object.freeze({
  supabaseUrl: 'https://<PROJECT_REF>.supabase.co',
  supabaseClavePublica: '<SUPABASE_PUBLISHABLE_KEY>',
});

// Número de WhatsApp Business del gimnasio, solo dígitos y con código de país (p. ej. '502XXXXXXXX').
// Es un dato público (va en el enlace wa.me). Si estuviera vacío, los botones de WhatsApp
// se mostrarían deshabilitados con una nota (js/vistas/whatsapp.js).
// Número de prueba dado por el cliente el 2026-11-29; sustituir por el definitivo.
// OJO: tiene 7 dígitos después del 502 y los números de Guatemala tienen 8. No se corrige aquí:
// js/vistas/whatsapp.js avisa por consola en desarrollo mientras no tenga 8 dígitos.
export const WHATSAPP_NUMERO = '5023343414';

// Fuente del catálogo. 'demo' lee js/datos/catalogo-demo.js y muestra el aviso «Catálogo de demostración».
// Cuando Supabase esté listo se cambia a 'supabase' (y se implementa la consulta en js/modelos/catalogo.js).
export const FUENTE_CATALOGO = 'demo';
