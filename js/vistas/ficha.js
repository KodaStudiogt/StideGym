// Ficha de producto (docs/diseno/ux.md §2.3 y §4.6). Solo construye DOM; la lógica vive en el controlador.
import { RUTAS } from '../configuracion/tienda.js';
import { crear, icono, textoOculto } from '../utilidades/dom.js';
import { aSlug, formatearPrecio } from '../utilidades/formato.js';
import { imagenProducto, tarjetaProducto } from './tarjeta-producto.js';

export function migas(producto) {
  const separador = () => crear('span', { clase: 'migas__separador', texto: '/', atributos: { 'aria-hidden': 'true' } });
  return crear('nav', { clase: 'migas', atributos: { 'aria-label': 'Migas de pan' } }, [
    crear('ol', {}, [
      crear('li', {}, [crear('a', { texto: 'Inicio', atributos: { href: RUTAS.inicio } }), separador()]),
      crear('li', {}, [crear('a', { texto: 'Tienda', atributos: { href: RUTAS.tienda } }), separador()]),
      crear('li', {}, [crear('a', { texto: producto.categoria.nombre, atributos: { href: `${RUTAS.tienda}?categoria=${encodeURIComponent(producto.categoria.slug)}` } }), separador()]),
      crear('li', {}, [crear('span', { texto: producto.nombre, atributos: { 'aria-current': 'page' } })]),
    ]),
  ]);
}

/** Grupo de radios (tamaño en mosaicos, sabor en chips). */
export function grupoOpciones({ nombre, leyenda, opciones, seleccion, mosaico }) {
  const leyendaEl = crear('legend', { texto: leyenda });
  const lista = crear('div', { clase: `opciones${mosaico ? ' opciones--mosaico' : ''}` });
  for (const opcion of opciones) {
    const id = `opcion-${nombre}-${aSlug(opcion.valor)}`;
    const input = crear('input', {
      atributos: {
        type: 'radio', id, name: nombre, value: opcion.valor,
        checked: opcion.valor === seleccion,
        'aria-disabled': opcion.agotada ? 'true' : null,
        'aria-describedby': opcion.agotada ? `${id}-agotado` : null,
      },
    });
    const caja = crear('label', { clase: 'opcion__caja', atributos: { for: id } }, [
      icono('check', 'icono icono--sm opcion__check'),
      crear('span', { clase: mosaico ? 'opcion__principal' : '', texto: opcion.valor }),
      opcion.detalle ? crear('span', { clase: 'opcion__detalle', texto: opcion.detalle }) : null,
      opcion.agotada ? crear('span', { clase: 'opcion__detalle', texto: mosaico ? 'Agotado' : '· Agotado', atributos: { id: `${id}-agotado` } }) : null,
    ]);
    lista.append(crear('div', { clase: 'opcion' }, [input, caja]));
  }
  return { elemento: crear('fieldset', { clase: 'ficha__grupo' }, [leyendaEl, lista]), leyenda: leyendaEl };
}

export function textoFijo(etiqueta, valor) {
  return crear('p', { clase: 'ficha__grupo' }, [crear('span', { clase: 'ficha__grupo-titulo', texto: `${etiqueta}: ` }), valor]);
}

export function precioFicha(variante) {
  if (!variante || variante.precioPorDefinir) {
    return crear('p', { clase: 'ficha__precio ficha__precio--consultar', texto: 'Precio por definir' });
  }
  const precio = crear('p', { clase: 'ficha__precio precio', texto: formatearPrecio(variante.precioCentavos) });
  if (variante.precioAnteriorCentavos) {
    precio.append(' ', crear('s', { clase: 'texto-secundario' }, [textoOculto('Precio anterior: '), formatearPrecio(variante.precioAnteriorCentavos)]));
  }
  return precio;
}

export function disponibilidadFicha(variante) {
  if (!variante || variante.precioPorDefinir) {
    return crear('p', { clase: 'ficha__disponibilidad' }, [icono('info', 'icono icono--sm'), 'Aún sin precio: consúltenos por WhatsApp y le avisamos.']);
  }
  if (!variante.disponible) {
    return crear('p', { clase: 'ficha__disponibilidad' }, [icono('alerta', 'icono icono--sm'), 'Este sabor y tamaño está agotado.']);
  }
  const pocas = variante.existencias !== null && variante.existencias <= 5;
  return crear('p', { clase: 'ficha__disponibilidad ficha__disponibilidad--si' }, [
    icono('check', 'icono icono--sm'),
    pocas ? `Quedan ${variante.existencias} unidades` : 'Disponible',
  ]);
}

export function confianza() {
  return crear('ul', { clase: 'ficha__confianza' }, [
    crear('li', {}, [icono('camion'), 'Envío a toda Guatemala (plazo por confirmar)']),
    crear('li', {}, [icono('sello'), 'Recoja su pedido en el gimnasio sin costo de envío']),
    crear('li', {}, [icono('candado'), 'Pago con tarjeta en página segura (próximamente)']),
  ]);
}

export function acordeones(producto) {
  const acordeon = (titulo, contenido, abierto = false) => crear('details', { clase: 'acordeon', atributos: { open: abierto } }, [
    crear('summary', { texto: titulo }),
    crear('div', { clase: 'acordeon__cuerpo prosa' }, contenido),
  ]);
  const parrafos = (texto) => texto.split(/\n+/).map((p) => crear('p', { texto: p }));
  return crear('div', { clase: 'acordeones' }, [
    acordeon('Descripción', parrafos(producto.descripcion ?? 'Descripción por confirmar.'), true),
    acordeon('Modo de uso', parrafos(producto.modoDeUso ?? 'Se copiará de la etiqueta del producto.')),
    acordeon('Advertencias', parrafos(producto.avisoLegal ?? 'Sin advertencias especiales.')),
    acordeon('Envíos y devoluciones', [
      crear('p', {}, ['Consulte las condiciones en ', crear('a', { texto: 'Envíos y devoluciones', atributos: { href: '/ayuda/envios-y-devoluciones/' } }), '.']),
    ]),
  ]);
}

export function relacionados(productos) {
  if (!productos.length) return null;
  return crear('section', { clase: 'relacionados', atributos: { 'aria-labelledby': 'titulo-relacionados' } }, [
    crear('h2', { texto: 'También le puede interesar', atributos: { id: 'titulo-relacionados' } }),
    crear('ul', { clase: 'desplazable desplazable--escritorio-rejilla' }, productos.map((p) => tarjetaProducto(p))),
  ]);
}

export function galeria(producto) {
  // La imagen principal está en la primera pantalla: sin carga diferida.
  return crear('div', { clase: 'galeria' }, [imagenProducto(producto, { prioritaria: true })]);
}

export function productoInexistente() {
  return crear('div', { clase: 'estado-vacio' }, [
    crear('h1', { texto: 'Este producto ya no está disponible' }),
    crear('p', { clase: 'texto-secundario', texto: 'Puede que lo hayamos retirado o que el enlace esté incompleto.' }),
    crear('div', { clase: 'acciones' }, [
      crear('a', { clase: 'boton boton--principal', texto: 'Ver productos similares', atributos: { href: RUTAS.tienda } }),
    ]),
  ]);
}
