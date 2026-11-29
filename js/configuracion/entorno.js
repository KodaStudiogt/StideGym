// Configuración pública del cliente. Aquí solo van valores PÚBLICOS:
// la URL del proyecto de Supabase y su clave publicable (anon/publishable), protegida por RLS.
// Nunca se escriben aquí service_role, claves de Recurrente ni tokens de Meta.
// TODO: decidir cómo se selecciona pruebas o producción (ver docs/despliegue.md).
export const ENTORNO = Object.freeze({
  supabaseUrl: 'https://<PROJECT_REF>.supabase.co',
  supabaseClavePublica: '<SUPABASE_PUBLISHABLE_KEY>',
});
