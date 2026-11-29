// Capa de acceso al catálogo. Las vistas y los controladores SOLO hablan con este módulo.
// Hoy lee el módulo de demostración; cuando exista Supabase, se implementa leerFilasSupabase()
// (fetch a PostgREST con la clave publicable, ver docs/desarrollo/seguridad.md S-31) y nada más cambia.
import { FUENTE_CATALOGO } from '../configuracion/entorno.js';
import { MAXIMO_POR_LINEA } from '../configuracion/tienda.js';

export const ES_DEMOSTRACION = FUENTE_CATALOGO === 'demo';

let cache = null;

async function leerFilasDemo() {
  const datos = await import('../datos/catalogo-demo.js');
  return { productos: datos.PRODUCTOS_DEMO, categorias: datos.CATEGORIAS_DEMO };
}

async function leerFilasSupabase() {
  // TODO (T11/T12): GET {supabaseUrl}/rest/v1/productos?select=*,marca:marcas(nombre),
  //   categoria:categorias(slug,nombre),variantes(*)&publicado=eq.true  y  categorias?activa=eq.true
  // con las cabeceras apikey/Authorization de la clave publicable. Requiere connect-src en la CSP (ya está).
  throw new Error('La fuente de catálogo «supabase» aún no está implementada.');
}

function texto(valor) {
  return typeof valor === 'string' && valor.trim() !== '' ? valor.trim() : null;
}

function entero(valor) {
  return Number.isInteger(valor) && valor >= 0 ? valor : null;
}

function normalizarVariante(fila) {
  const precio = entero(fila.precio_centavos);
  const existencias = entero(fila.existencias);
  // existencias null = sin dato: se trata como disponible hasta el máximo por pedido.
  const maximo = precio === null ? 0 : Math.min(existencias ?? MAXIMO_POR_LINEA, MAXIMO_POR_LINEA);
  return Object.freeze({
    id: String(fila.id),
    sku: texto(fila.sku),
    tamano: texto(fila.tamano),
    sabor: texto(fila.sabor),
    porciones: entero(fila.porciones),
    precioCentavos: precio,
    precioAnteriorCentavos: entero(fila.precio_anterior_centavos),
    existencias,
    maximo,
    precioPorDefinir: precio === null,
    disponible: precio !== null && maximo > 0,
  });
}

// Imágenes locales del catálogo de demostración (ilustraciones en recursos/productos/).
const RUTA_IMAGEN_LOCAL = /^\/recursos\/productos\/[a-z0-9-]+\.(svg|webp|jpg|png)$/;

function normalizarImagen(fila) {
  const ruta = texto(fila?.ruta);
  const alt = texto(fila?.alt);
  // TODO (Supabase): las rutas del bucket se convierten en {supabaseUrl}/storage/v1/object/public/<bucket>/<ruta>.
  if (!ruta || !alt || !RUTA_IMAGEN_LOCAL.test(ruta)) return null;
  return Object.freeze({
    src: ruta,
    alt,
    ancho: entero(fila.ancho) || 400,
    alto: entero(fila.alto) || 400,
    orden: Number(fila.orden) || 0,
  });
}

function normalizarProducto(fila) {
  const variantes = (fila.variantes ?? []).map(normalizarVariante);
  const conPrecio = variantes.filter((v) => !v.precioPorDefinir);
  const disponibles = variantes.filter((v) => v.disponible);
  let disponibilidad = 'disponible';
  if (conPrecio.length === 0) disponibilidad = 'consultar';
  else if (disponibles.length === 0) disponibilidad = 'agotado';

  const precios = (disponibles.length ? disponibles : conPrecio).map((v) => v.precioCentavos);
  const tamanos = [...new Set(variantes.map((v) => v.tamano).filter(Boolean))];
  const sabores = [...new Set(variantes.map((v) => v.sabor).filter(Boolean))];

  return Object.freeze({
    id: String(fila.id),
    slug: String(fila.slug),
    nombre: texto(fila.nombre) ?? '',
    marca: texto(fila.marca?.nombre) ?? '',
    categoria: Object.freeze({ slug: String(fila.categoria?.slug ?? ''), nombre: texto(fila.categoria?.nombre) ?? '' }),
    objetivos: Object.freeze([...(fila.objetivos ?? [])]),
    etiquetas: Object.freeze([...(fila.etiquetas ?? [])]),
    resumen: texto(fila.resumen),
    descripcion: texto(fila.descripcion),
    modoDeUso: texto(fila.modo_de_uso),
    avisoLegal: texto(fila.aviso_legal),
    orden: Number(fila.orden) || 0,
    publicadoEn: texto(fila.publicado_en) ?? '',
    imagenes: Object.freeze((fila.imagenes ?? []).map(normalizarImagen).filter(Boolean).sort((a, b) => a.orden - b.orden)),
    variantes: Object.freeze(variantes),
    disponibilidad,
    precioDesdeCentavos: precios.length ? Math.min(...precios) : null,
    variaPrecio: new Set(precios).size > 1,
    tamanos: Object.freeze(tamanos),
    sabores: Object.freeze(sabores),
  });
}

async function cargar() {
  const filas = ES_DEMOSTRACION ? await leerFilasDemo() : await leerFilasSupabase();
  const productos = filas.productos.map(normalizarProducto).sort((a, b) => a.orden - b.orden);
  const categorias = filas.categorias
    .map((c) => Object.freeze({ slug: String(c.slug), nombre: String(c.nombre), orden: Number(c.orden) || 0 }))
    .sort((a, b) => a.orden - b.orden);
  const porVariante = new Map();
  for (const producto of productos) {
    for (const variante of producto.variantes) porVariante.set(variante.id, Object.freeze({ producto, variante }));
  }
  return Object.freeze({ productos: Object.freeze(productos), categorias: Object.freeze(categorias), porVariante });
}

/** Catálogo completo: { productos, categorias }. Se lee una vez por carga de página. */
export async function obtenerCatalogo() {
  if (!cache) cache = cargar().catch((error) => { cache = null; throw error; });
  const { productos, categorias } = await cache;
  return { productos, categorias };
}

/** Producto por slug, o null si no existe o no está publicado. */
export async function obtenerProducto(slug) {
  const { productos } = await obtenerCatalogo();
  return productos.find((p) => p.slug === slug) ?? null;
}

/** Resuelve ids de variante a { producto, variante } con precios recién leídos del catálogo. */
export async function obtenerVariantes(ids) {
  await obtenerCatalogo();
  const { porVariante } = await cache;
  const resultado = new Map();
  for (const id of ids) if (porVariante.has(id)) resultado.set(id, porVariante.get(id));
  return resultado;
}
