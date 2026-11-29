// Configuración pública del cliente. Aquí solo van valores PÚBLICOS:
// la URL del proyecto de Supabase y su clave publicable (anon/publishable), protegida por RLS.
// Nunca se escriben aquí service_role, claves de Recurrente ni tokens de Meta.
// TODO: decidir cómo se selecciona pruebas o producción (ver docs/desarrollo/despliegue.md).
export const ENTORNO = Object.freeze({
  supabaseUrl: 'https://<PROJECT_REF>.supabase.co',
  supabaseClavePublica: '<SUPABASE_PUBLISHABLE_KEY>',
});

// Número de WhatsApp Business del gimnasio, solo dígitos y con código de país (p. ej. '502XXXXXXXX').
// Es un dato público (va en el enlace wa.me). Mientras esté vacío, los botones de WhatsApp
// se muestran deshabilitados con una nota (js/vistas/whatsapp.js).
// TODO: lo entrega el gimnasio (docs/diseno/ux.md §5, punto 13).
export const WHATSAPP_NUMERO = '';

// Fuente del catálogo. 'demo' lee js/datos/catalogo-demo.js y muestra el aviso «Catálogo de demostración».
// Cuando Supabase esté listo se cambia a 'supabase' (y se implementa la consulta en js/modelos/catalogo.js).
export const FUENTE_CATALOGO = 'demo';
