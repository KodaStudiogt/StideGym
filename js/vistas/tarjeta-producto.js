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

/** @returns {HTMLLIElement} */
export function tarjetaProducto(producto) {
  const insignias = [];
  if (producto.disponibilidad === 'agotado') insignias.push(crear('span', { clase: 'insignia insignia--agotado etiqueta', texto: 'Agotado' }));
  if (producto.disponibilidad === 'consultar') insignias.push(crear('span', { clase: 'insignia etiqueta', texto: 'Consultar' }));
  if (producto.etiquetas.includes('nuevo')) insignias.push(crear('span', { clase: 'insignia etiqueta', texto: 'Nuevo' }));

  const variantes = textoVariantes(producto);
  const articulo = crear('article', { clase: `tarjeta${producto.disponibilidad === 'agotado' ? ' tarjeta--agotada' : ''}` }, [
    crear('div', { clase: 'tarjeta__media' }, [
      fotoPendiente(producto),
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
