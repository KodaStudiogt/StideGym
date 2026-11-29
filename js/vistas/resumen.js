// Resumen del pedido (docs/diseno/ux.md §4.9).
import { crear } from '../utilidades/dom.js';
import { formatearPrecio, plural } from '../utilidades/formato.js';

function fila(etiqueta, valor, clase = '') {
  return crear('div', { clase: `resumen__fila ${clase}`.trim() }, [crear('dt', { texto: etiqueta }), crear('dd', { texto: valor })]);
}

/**
 * @param {{ unidades: number, subtotalCentavos: number, envio: string, totalVivo?: boolean, lineas?: Array }} datos
 */
export function filasResumen({ unidades, subtotalCentavos, envio, totalVivo = false }) {
  const total = fila('Total', formatearPrecio(subtotalCentavos), 'resumen__fila--total');
  if (totalVivo) total.querySelector('dd').setAttribute('aria-live', 'polite');
  return crear('dl', { clase: 'resumen__filas' }, [
    fila(`Subtotal (${plural(unidades, 'producto')})`, formatearPrecio(subtotalCentavos)),
    fila('Envío', envio),
    total,
  ]);
}

export function listaCompacta(lineas) {
  return crear('ul', { clase: 'resumen__lineas' }, lineas.filter((l) => !l.agotada).map((l) => crear('li', {}, [
    crear('span', { texto: `${l.cantidad} × ${[l.producto.nombre, l.variante.tamano, l.variante.sabor].filter(Boolean).join(' · ')}` }),
    crear('span', { clase: 'precio', texto: formatearPrecio(l.subtotalCentavos) }),
  ])));
}
