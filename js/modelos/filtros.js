// Filtros de la tienda guardados en la URL (docs/diseno/ux.md §1.1 y §2.2).
// Los parámetros se validan contra listas cerradas (docs/desarrollo/seguridad.md S-36).
import { DISPONIBILIDADES, OBJETIVOS, ORDENES } from '../configuracion/tienda.js';

const GRUPOS = ['categoria', 'objetivo', 'disponibilidad'];

function valoresValidos(parametros, nombre, permitidos) {
  const crudo = parametros.getAll(nombre).flatMap((v) => v.split(','));
  return new Set(crudo.map((v) => v.trim()).filter((v) => permitidos.has(v)));
}

/** Lee el estado de los filtros desde la URL. */
export function leerFiltros(parametros, categorias) {
  const orden = parametros.get('orden');
  return {
    categoria: valoresValidos(parametros, 'categoria', new Set(categorias.map((c) => c.slug))),
    objetivo: valoresValidos(parametros, 'objetivo', new Set(OBJETIVOS.map((o) => o.slug))),
    disponibilidad: valoresValidos(parametros, 'disponibilidad', new Set(DISPONIBILIDADES.map((d) => d.slug))),
    orden: ORDENES.some((o) => o.slug === orden) ? orden : 'recomendados',
  };
}

/** Estado → query string (sin los valores por defecto). */
export function aParametros(estado) {
  const parametros = new URLSearchParams();
  for (const grupo of GRUPOS) {
    if (estado[grupo].size) parametros.set(grupo, [...estado[grupo]].join(','));
  }
  if (estado.orden !== 'recomendados') parametros.set('orden', estado.orden);
  return parametros;
}

export function contarActivos(estado) {
  return GRUPOS.reduce((t, g) => t + estado[g].size, 0);
}

function cumpleGrupo(producto, grupo, valores) {
  if (!valores.size) return true;
  if (grupo === 'categoria') return valores.has(producto.categoria.slug);
  if (grupo === 'objetivo') return producto.objetivos.some((o) => valores.has(o));
  return valores.has(producto.disponibilidad);
}

/** Dentro de un grupo, O; entre grupos, Y. */
export function filtrar(productos, estado, excepto = null) {
  return productos.filter((p) => GRUPOS.every((g) => g === excepto || cumpleGrupo(p, g, estado[g])));
}

export function ordenar(productos, orden) {
  const lista = [...productos];
  // Los de precio por definir van al final en los órdenes por precio.
  const precio = (p, alto) => p.precioDesdeCentavos ?? (alto ? -1 : Number.MAX_SAFE_INTEGER);
  if (orden === 'precio-asc') lista.sort((a, b) => precio(a, false) - precio(b, false));
  else if (orden === 'precio-desc') lista.sort((a, b) => precio(b, true) - precio(a, true));
  else if (orden === 'novedades') lista.sort((a, b) => b.publicadoEn.localeCompare(a.publicadoEn) || a.orden - b.orden);
  else lista.sort((a, b) => a.orden - b.orden);
  return lista;
}

/** Cuántos productos daría cada opción de un grupo, con los demás grupos aplicados. */
export function contarOpciones(productos, estado, grupo, opciones) {
  const base = filtrar(productos, estado, grupo);
  return new Map(opciones.map((slug) => [slug, base.filter((p) => cumpleGrupo(p, grupo, new Set([slug]))).length]));
}
