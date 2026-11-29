// Mensajes prellenados de WhatsApp (docs/diseno/ux.md §1.3). Se codifican al construir el enlace.
import { formatearPrecio } from './formato.js';

const LIMITE_CARRITO = 1500;

function urlAbsoluta(ruta) {
  return new URL(ruta, window.location.origin).href;
}

export function mensajeGeneral() {
  return 'Hola, le escribo desde la tienda en línea de StideGym. Tengo una consulta:';
}

function describirVariante(variante) {
  return [variante?.tamano, variante?.sabor ? `sabor ${variante.sabor}` : null].filter(Boolean).join(', ');
}

/** Ficha: con variante elegida, sin variante o sin stock. */
export function mensajeFicha(producto, variante, ruta) {
  const url = urlAbsoluta(ruta);
  const detalle = describirVariante(variante);
  if (variante && !variante.precioPorDefinir && !variante.disponible) {
    return `Hola, quisiera saber cuándo vuelve a haber ${producto.nombre}${detalle ? `, ${detalle}` : ''}. ${url}`;
  }
  if (!variante || (!detalle && variante.precioPorDefinir)) {
    return `Hola, me interesa ${producto.nombre}. ¿Me puede dar más información? ${url}`;
  }
  const precio = variante.precioPorDefinir ? 'precio por confirmar' : formatearPrecio(variante.precioCentavos);
  return `Hola, me interesa ${producto.nombre}${detalle ? `, ${detalle}` : ''} (${precio}). ¿Me puede dar más información? ${url}`;
}

/** Carrito: líneas y total; si pasa de ~1500 caracteres se recorta a 10 líneas. */
export function mensajeCarrito(lineas, totalCentavos) {
  const partes = lineas.map((l) => [`${l.cantidad} × ${l.producto.nombre}`, l.variante.tamano, l.variante.sabor].filter(Boolean).join(' '));
  const armar = (lista, resto) => `Hola, tengo una consulta sobre mi carrito: ${lista.join('; ')}${resto ? `; y ${resto} productos más` : ''}. Total: ${formatearPrecio(totalCentavos)}. ¿Me puede ayudar?`;
  let texto = armar(partes, 0);
  if (texto.length > LIMITE_CARRITO) texto = armar(partes.slice(0, 10), partes.length - 10);
  return texto;
}

export function mensajeCompra(totalCentavos) {
  return `Hola, estoy por completar mi compra en línea (total ${formatearPrecio(totalCentavos)}) y tengo una duda:`;
}
