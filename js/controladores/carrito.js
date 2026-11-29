// Carrito (docs/diseno/ux.md §2.4). Precios y disponibilidad siempre del catálogo (resolverCarrito).
import { SELECTORES } from '../configuracion/selectores.js';
import { OBJETIVOS, RUTAS } from '../configuracion/tienda.js';
import { cambiarCantidad, quitar, resolverCarrito, restaurar } from '../modelos/carrito.js';
import { anunciar } from '../utilidades/anunciador.js';
import { buscar, crear, icono, vaciar } from '../utilidades/dom.js';
import { aSlug, formatearPrecio, plural } from '../utilidades/formato.js';
import { mensajeCarrito } from '../utilidades/mensajes-whatsapp.js';
import { crearContador } from '../vistas/contador.js';
import { filasResumen } from '../vistas/resumen.js';
import { prepararWhatsApp } from '../vistas/whatsapp.js';

const DESHACER_MS = 8000;

function rutaVariante(producto, variante) {
  const consulta = new URLSearchParams();
  if (producto.tamanos.length > 1 && variante.tamano) consulta.set('tamano', aSlug(variante.tamano));
  if (producto.sabores.length > 1 && variante.sabor) consulta.set('sabor', aSlug(variante.sabor));
  return `${RUTAS.producto(producto.slug)}${consulta.size ? `?${consulta}` : ''}`;
}

export async function iniciar() {
  const raiz = buscar(SELECTORES.carrito);
  let datos;
  try {
    datos = await resolverCarrito();
  } catch {
    vaciar(raiz).append(crear('div', { clase: 'aviso aviso--error', atributos: { role: 'alert' } }, [icono('alerta'), 'No pudimos actualizar su carrito. Intente de nuevo.']));
    return;
  }
  raiz.setAttribute('aria-busy', 'false');
  pintar(raiz, datos);
}

function carritoVacio(raiz) {
  vaciar(raiz).append(crear('div', { clase: 'estado-vacio' }, [
    crear('h1', { texto: 'Su carrito está vacío' }),
    crear('p', { clase: 'texto-secundario', texto: 'Explore la tienda o elija por objetivo.' }),
    crear('div', { clase: 'acciones' }, [crear('a', { clase: 'boton boton--principal', texto: 'Ver tienda', atributos: { href: RUTAS.tienda } })]),
  ]), crear('ul', { clase: 'rejilla-objetivos' }, OBJETIVOS.map((o, i) => crear('li', {}, [
    crear('a', { clase: 'bloque-enlace', atributos: { href: `${RUTAS.tienda}?objetivo=${o.slug}` } }, [
      crear('span', { clase: 'etiqueta', texto: `Objetivo 0${i + 1}` }),
      crear('span', { clase: 'titulo-3', texto: o.nombre }),
    ]),
  ]))));
}

function pintar(raiz, datos) {
  if (!datos.lineas.length) {
    carritoVacio(raiz);
    return;
  }
  const titulo = crear('h1', { clase: 'titulo-pagina', atributos: { tabindex: '-1' } }, [
    'Su carrito ',
    crear('span', { clase: 'titulo-pagina__conteo', texto: `(${plural(datos.unidades, 'producto')})` }),
  ]);
  const avisos = datos.avisos.length
    ? crear('div', { clase: 'lista-avisos', atributos: { role: 'status' } }, datos.avisos.map((a) => crear('p', { clase: 'aviso aviso--acento' }, [icono('info'), a.texto])))
    : null;

  const lista = crear('ul', { clase: 'lineas', atributos: { 'aria-label': 'Productos en su carrito' } });
  const zonaResumen = crear('div');
  const whatsapp = crear('a', { clase: 'enlace-suelto' }, [icono('chat', 'icono icono--sm'), '¿Dudas con su pedido? Escríbanos por WhatsApp', crear('span', { clase: 'visualmente-oculto', texto: ' (se abre en WhatsApp)' })]);
  const resumen = crear('section', { clase: 'resumen', atributos: { 'aria-labelledby': 'titulo-resumen' } }, [
    crear('h2', { texto: 'Resumen del pedido', atributos: { id: 'titulo-resumen' } }),
    zonaResumen,
    crear('div', { clase: 'resumen__acciones' }, [
      crear('a', { clase: 'boton boton--principal boton--grande boton--ancho', texto: 'Continuar con la compra', atributos: { href: RUTAS.envio } }),
      whatsapp,
    ]),
  ]);

  let actual = datos;
  const lineasEl = new Map();

  function pintarResumen() {
    vaciar(zonaResumen).append(filasResumen({ unidades: actual.unidades, subtotalCentavos: actual.subtotalCentavos, envio: 'Se calcula en el siguiente paso', totalVivo: true }));
    titulo.querySelector('span').textContent = `(${plural(actual.unidades, 'producto')})`;
    prepararWhatsApp(whatsapp, mensajeCarrito(actual.lineas.filter((l) => !l.agotada), actual.subtotalCentavos));
  }

  async function refrescar() {
    actual = await resolverCarrito();
    for (const linea of actual.lineas) lineasEl.get(linea.variante_id)?.actualizar(linea);
    pintarResumen();
    if (!actual.lineas.length && !lista.querySelector('.linea--quitada')) carritoVacio(raiz);
  }

  function crearLinea(linea, posicion) {
    const { producto, variante } = linea;
    const variante_txt = [variante.tamano, variante.sabor].filter(Boolean).join(' · ');
    const subtotal = crear('p', { clase: 'linea__subtotal precio' });
    const unitario = crear('p', { clase: 'linea__unitario', texto: `${formatearPrecio(variante.precioCentavos)} c/u` });
    const quitarBoton = crear('button', { clase: 'boton-texto', texto: 'Quitar', atributos: { type: 'button', 'aria-label': `Quitar ${producto.nombre}` } });
    const controles = crear('div', { clase: 'linea__controles' });
    let contador = null;
    if (!linea.agotada) {
      contador = crearContador({
        valor: linea.cantidad,
        maximo: variante.maximo,
        compacto: true,
        etiqueta: `Cantidad de ${producto.nombre}`,
        alCambiar: async (n) => {
          cambiarCantidad(linea.variante_id, n);
          await refrescar();
          const nueva = actual.lineas.find((l) => l.variante_id === linea.variante_id);
          anunciar(`Cantidad de ${producto.nombre}: ${n}. Subtotal: ${formatearPrecio(nueva?.subtotalCentavos ?? 0)}.`);
        },
      });
      controles.append(contador.elemento);
    } else {
      controles.append(crear('span', { clase: 'insignia insignia--agotado etiqueta', texto: 'Agotado' }));
    }
    controles.append(quitarBoton, subtotal);

    const li = crear('li', { clase: `linea${linea.agotada ? ' linea--agotada' : ''}` }, [
      crear('div', { clase: 'linea__media', atributos: { 'aria-hidden': 'true' } }),
      crear('div', { clase: 'linea__datos' }, [
        crear('p', { clase: 'linea__marca etiqueta', texto: producto.marca }),
        crear('a', { clase: 'linea__nombre', texto: producto.nombre, atributos: { href: rutaVariante(producto, variante) } }),
        variante_txt ? crear('p', { clase: 'linea__variante', texto: variante_txt }) : null,
        unitario,
        controles,
      ]),
    ]);
    li.actualizar = (l) => {
      subtotal.textContent = l.agotada ? formatearPrecio(0) : formatearPrecio(l.subtotalCentavos);
      if (contador) contador.fijar(l.cantidad, l.variante.maximo);
    };
    li.actualizar(linea);

    quitarBoton.addEventListener('click', async () => {
      const guardada = { variante_id: linea.variante_id, cantidad: contador ? contador.valor() : linea.cantidad };
      quitar(linea.variante_id);
      anunciar(`Se quitó ${producto.nombre} del carrito.`);
      const deshacer = crear('button', { clase: 'boton-texto', texto: 'Deshacer', atributos: { type: 'button' } });
      const aviso = crear('li', { clase: 'linea--quitada' }, [crear('span', { texto: `Quitó ${producto.nombre}.` }), deshacer]);
      li.replaceWith(aviso);
      deshacer.focus();
      let temporizador = null;
      const retirar = () => {
        // «Deshacer» no desaparece mientras tenga el foco.
        if (aviso.contains(document.activeElement)) { temporizador = window.setTimeout(retirar, 1000); return; }
        aviso.remove();
        if (!actual.lineas.length) carritoVacio(raiz);
      };
      temporizador = window.setTimeout(retirar, DESHACER_MS);
      deshacer.addEventListener('click', async () => {
        window.clearTimeout(temporizador);
        restaurar(guardada, posicion);
        actual = await resolverCarrito();
        const restaurada = actual.lineas.find((l) => l.variante_id === guardada.variante_id);
        if (restaurada) {
          const nueva = crearLinea(restaurada, posicion);
          aviso.replaceWith(nueva);
          nueva.querySelector('.linea__nombre').focus();
        } else {
          aviso.remove();
        }
        pintarResumen();
      });
      await refrescar();
    });
    lineasEl.set(linea.variante_id, li);
    return li;
  }

  datos.lineas.forEach((linea, i) => lista.append(crearLinea(linea, i)));
  pintarResumen();

  vaciar(raiz).append(
    titulo,
    avisos,
    crear('div', { clase: 'disposicion-carrito' }, [
      crear('div', {}, [lista]),
      crear('div', {}, [resumen]),
    ]),
  );
}
