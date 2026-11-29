// Constantes de la tienda que no dependen de la fuente de datos.

// Objetivos de compra: lista cerrada (coincide con el check de productos.objetivos en supabase/).
export const OBJETIVOS = Object.freeze([
  Object.freeze({ slug: 'ganar-masa', nombre: 'Ganar masa', descripcion: 'Proteínas y creatinas para acompañar su entrenamiento de fuerza.' }),
  Object.freeze({ slug: 'definir', nombre: 'Definir', descripcion: 'Proteínas magras y apoyo para su etapa de definición.' }),
  Object.freeze({ slug: 'energia', nombre: 'Energía', descripcion: 'Para antes y durante su entrenamiento.' }),
  Object.freeze({ slug: 'recuperacion', nombre: 'Recuperación', descripcion: 'Proteína, minerales y descanso entre sesiones.' }),
]);

// Disponibilidad: lista cerrada para el filtro de la tienda.
export const DISPONIBILIDADES = Object.freeze([
  Object.freeze({ slug: 'disponible', nombre: 'Disponible para comprar' }),
  Object.freeze({ slug: 'consultar', nombre: 'Precio por definir (consultar)' }),
  Object.freeze({ slug: 'agotado', nombre: 'Agotado' }),
]);

export const ORDENES = Object.freeze([
  Object.freeze({ slug: 'recomendados', nombre: 'Recomendados' }),
  Object.freeze({ slug: 'precio-asc', nombre: 'Precio: de menor a mayor' }),
  Object.freeze({ slug: 'precio-desc', nombre: 'Precio: de mayor a menor' }),
  Object.freeze({ slug: 'novedades', nombre: 'Novedades' }),
]);

// Límites del carrito (docs/desarrollo/seguridad.md S-33 y docs/diseno/ux.md §4.7).
export const MAXIMO_POR_LINEA = 10;
export const MAXIMO_LINEAS = 20;

// Recoger en el gimnasio. DATOS DE DEMOSTRACIÓN: el gimnasio aún no tiene una dirección pública
// (TODO: dirección y horario reales; los entrega el gimnasio, docs/diseno/ux.md §5 punto 11).
// Mientras `provisional` sea true o la franja «Catálogo de demostración» esté activa, la interfaz
// los marca como provisionales (js/controladores/comun.js).
export const RECOGER_EN_GIMNASIO = Object.freeze({
  direccion: 'StideGym · Dirección de demostración, Zona 10, Ciudad de Guatemala',
  horario: 'Lunes a sábado, 6:00 a 21:00 (demostración)',
  provisional: true,
});

export const RUTAS = Object.freeze({
  inicio: '/',
  tienda: '/tienda/',
  producto: (slug) => `/producto/${encodeURIComponent(slug)}/`,
  carrito: '/carrito/',
  envio: '/compra/envio/',
  terminos: '/terminos/',
  privacidad: '/privacidad/',
});
