// Tarjeta de producto (docs/diseno/ux.md §4.5). Toda la tarjeta es un enlace: el <a> está en el nombre.
import { RUTAS } from '../configuracion/tienda.js';
import { crear } from '../utilidades/dom.js';
import { formatearPrecio, plural } from '../utilidades/formato.js';

export function fotoPendiente(producto) {
  return crear('div', { clase: 'foto-pendiente', atributos: { 'aria-hidden': 'true' } }, [
    crear('span', { clase: 'foto-pendiente__marca', texto: producto.marca }),
    crear('span', { clase: 'etiqueta', texto: 'Foto pendiente' }),
  ]);
}

/**
 * Imagen principal del producto con tamaño fijo (evita saltos de diseño) o, si no hay, el recuadro «Foto pendiente».
 * @param {{ prioritaria?: boolean }} [opciones] prioritaria: está en la primera pantalla (sin carga diferida).
 */
export function imagenProducto(producto, opciones = {}) {
  const imagen = producto.imagenes[0];
  if (!imagen) return fotoPendiente(producto);
  return crear('img', {
    clase: 'imagen-producto',
    atributos: {
      src: imagen.src,
      alt: imagen.alt,
      width: imagen.ancho,
      height: imagen.alto,
      loading: opciones.prioritaria ? 'eager' : 'lazy',
      decoding: 'async',
    },
  });
}

function textoVariantes(producto) {
  const partes = [];
  if (producto.tamanos.length > 1) partes.push(plural(producto.tamanos.length, 'tamaño'));
  if (producto.sabores.length > 1) partes.push(plural(producto.sabores.length, 'sabor', 'sabores'));
  return partes.join(' · ') || producto.resumen;
}

function precio(producto) {
  if (producto.disponibilidad === 'consultar') {
    return crear('p', { clase: 'tarjeta__precio tarjeta__precio--consultar', texto: 'Precio por definir' });
  }
  const texto = formatearPrecio(producto.precioDesdeCentavos);
  return crear('p', { clase: 'tarjeta__precio precio', texto: producto.variaPrecio ? `Desde ${texto}` : texto });
}

/**
 * @param {{ prioritaria?: boolean }} [opciones] prioritaria: la tarjeta sale en la primera pantalla.
 * @returns {HTMLLIElement}
 */
export function tarjetaProducto(producto, opciones = {}) {
  const insignias = [];
  if (producto.disponibilidad === 'agotado') insignias.push(crear('span', { clase: 'insignia insignia--agotado etiqueta', texto: 'Agotado' }));
  if (producto.disponibilidad === 'consultar') insignias.push(crear('span', { clase: 'insignia etiqueta', texto: 'Consultar' }));
  if (producto.etiquetas.includes('nuevo')) insignias.push(crear('span', { clase: 'insignia etiqueta', texto: 'Nuevo' }));

  const variantes = textoVariantes(producto);
  const articulo = crear('article', { clase: `tarjeta${producto.disponibilidad === 'agotado' ? ' tarjeta--agotada' : ''}` }, [
    crear('div', { clase: 'tarjeta__media' }, [
      imagenProducto(producto, { prioritaria: opciones?.prioritaria === true }),
      insignias.length ? crear('div', { clase: 'tarjeta__insignias' }, insignias) : null,
    ]),
    crear('div', { clase: 'tarjeta__cuerpo' }, [
      crear('p', { clase: 'tarjeta__marca etiqueta', texto: producto.marca }),
      crear('h3', { clase: 'tarjeta__nombre' }, [crear('a', { texto: producto.nombre, atributos: { href: RUTAS.producto(producto.slug) } })]),
      variantes ? crear('p', { clase: 'tarjeta__variantes', texto: variantes }) : null,
      precio(producto),
    ]),
  ]);
  return crear('li', {}, [articulo]);
}

export function tarjetaEsqueleto() {
  return crear('li', { atributos: { 'aria-hidden': 'true' } }, [
    crear('div', { clase: 'tarjeta tarjeta--esqueleto' }, [
      crear('span', { clase: 'esqueleto esqueleto--media' }),
      crear('div', { clase: 'tarjeta__cuerpo' }, [
        crear('span', { clase: 'esqueleto esqueleto--linea esqueleto--corta' }),
        crear('span', { clase: 'esqueleto esqueleto--linea' }),
        crear('span', { clase: 'esqueleto esqueleto--linea esqueleto--corta' }),
      ]),
    ]),
  ]);
}
