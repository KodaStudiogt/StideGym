// Carrito en localStorage, tratado como dato NO confiable (docs/desarrollo/seguridad.md S-33).
// Solo guarda [{ variante_id, cantidad }] con versión de esquema. Nunca precios:
// el precio que se muestra se toma siempre del catálogo recién leído (resolverCarrito).
import { MAXIMO_LINEAS, MAXIMO_POR_LINEA } from '../configuracion/tienda.js';
import { obtenerVariantes } from './catalogo.js';

const CLAVE = 'stidegym.carrito';
const VERSION = 1;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
export const EVENTO_CAMBIO = 'carrito:cambio';

function leerCrudo() {
  try {
    return window.localStorage.getItem(CLAVE);
  } catch {
    return null; // almacenamiento bloqueado: carrito vacío, sin romper la página
  }
}

/** Valida y limpia lo guardado. Lo inválido se descarta. */
export function validarLineas(crudo) {
  let datos;
  try { datos = JSON.parse(crudo); } catch { return []; }
  if (!datos || typeof datos !== 'object' || datos.v !== VERSION || !Array.isArray(datos.lineas)) return [];
  const vistas = new Map();
  for (const linea of datos.lineas.slice(0, 200)) {
    if (!linea || typeof linea !== 'object') continue;
    const id = linea.variante_id;
    const cantidad = linea.cantidad;
    if (typeof id !== 'string' || !UUID.test(id)) continue;
    if (!Number.isInteger(cantidad) || cantidad < 1 || cantidad > MAXIMO_POR_LINEA) continue;
    const clave = id.toLowerCase();
    vistas.set(clave, Math.min(MAXIMO_POR_LINEA, (vistas.get(clave) ?? 0) + cantidad));
    if (vistas.size >= MAXIMO_LINEAS) break;
  }
  return [...vistas].map(([variante_id, cantidad]) => ({ variante_id, cantidad }));
}

export function leerLineas() {
  const crudo = leerCrudo();
  return crudo ? validarLineas(crudo) : [];
}

function guardar(lineas) {
  try {
    window.localStorage.setItem(CLAVE, JSON.stringify({ v: VERSION, lineas }));
  } catch {
    // Sin almacenamiento disponible: el carrito dura lo que dura la página.
  }
  window.dispatchEvent(new CustomEvent(EVENTO_CAMBIO));
}

export function contarUnidades(lineas = leerLineas()) {
  return lineas.reduce((total, l) => total + l.cantidad, 0);
}

/**
 * Agrega unidades de una variante. Devuelve la cantidad final y si se recortó al máximo.
 * @returns {{ cantidad: number, recortada: boolean } | null} null si el carrito está lleno.
 */
export function agregar(varianteId, cantidad, maximo = MAXIMO_POR_LINEA) {
  const lineas = leerLineas();
  const tope = Math.min(maximo, MAXIMO_POR_LINEA);
  const existente = lineas.find((l) => l.variante_id === varianteId.toLowerCase());
  if (!existente && lineas.length >= MAXIMO_LINEAS) return null;
  const deseada = (existente?.cantidad ?? 0) + cantidad;
  const final = Math.max(1, Math.min(deseada, tope));
  if (existente) existente.cantidad = final;
  else lineas.push({ variante_id: varianteId.toLowerCase(), cantidad: final });
  guardar(lineas);
  return { cantidad: final, recortada: final < deseada };
}

export function cambiarCantidad(varianteId, cantidad) {
  const lineas = leerLineas();
  const linea = lineas.find((l) => l.variante_id === varianteId);
  if (!linea) return;
  linea.cantidad = Math.max(1, Math.min(cantidad, MAXIMO_POR_LINEA));
  guardar(lineas);
}

export function quitar(varianteId) {
  guardar(leerLineas().filter((l) => l.variante_id !== varianteId));
}

/** Vuelve a poner una línea quitada (botón «Deshacer»). */
export function restaurar(linea, posicion) {
  const lineas = leerLineas().filter((l) => l.variante_id !== linea.variante_id);
  lineas.splice(Math.max(0, Math.min(posicion, lineas.length)), 0, linea);
  guardar(lineas.slice(0, MAXIMO_LINEAS));
}

/**
 * Cruza el carrito con el catálogo. Precio, máximo y disponibilidad salen del catálogo.
 * Corrige el almacenamiento si algo cambió y devuelve los avisos de docs/diseno/ux.md §2.4.
 */
export async function resolverCarrito() {
  const guardadas = leerLineas();
  const encontradas = await obtenerVariantes(guardadas.map((l) => l.variante_id));
  const lineas = [];
  const avisos = [];
  const corregidas = [];
  for (const guardada of guardadas) {
    const dato = encontradas.get(guardada.variante_id);
    if (!dato || dato.variante.precioPorDefinir) {
      avisos.push({ tipo: 'quitado', texto: 'Quitamos de su carrito un producto que ya no está a la venta.' });
      continue;
    }
    const { producto, variante } = dato;
    if (!variante.disponible) {
      lineas.push({ ...guardada, producto, variante, agotada: true, subtotalCentavos: 0 });
      avisos.push({ tipo: 'agotado', texto: `${producto.nombre} se agotó y lo quitamos del total. Puede quitarlo o consultarnos por WhatsApp.` });
      corregidas.push(guardada);
      continue;
    }
    let cantidad = guardada.cantidad;
    if (cantidad > variante.maximo) {
      cantidad = variante.maximo;
      avisos.push({ tipo: 'reducido', texto: `Solo quedan ${variante.maximo} unidades de ${producto.nombre}; ajustamos la cantidad.` });
    }
    corregidas.push({ variante_id: guardada.variante_id, cantidad });
    lineas.push({ variante_id: guardada.variante_id, cantidad, producto, variante, agotada: false, subtotalCentavos: cantidad * variante.precioCentavos });
  }
  // Se reescribe si algo cambió o si lo guardado no estaba en forma canónica (campos de más, como un precio).
  const canonico = JSON.stringify({ v: VERSION, lineas: corregidas });
  if (leerCrudo() !== null && leerCrudo() !== canonico) guardar(corregidas);
  const activas = lineas.filter((l) => !l.agotada);
  return {
    lineas,
    avisos,
    unidades: activas.reduce((t, l) => t + l.cantidad, 0),
    subtotalCentavos: activas.reduce((t, l) => t + l.subtotalCentavos, 0),
  };
}
