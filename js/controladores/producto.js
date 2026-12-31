// Ficha de producto: variante, cantidad, agregar al carrito y WhatsApp (docs/diseno/ux.md §2.3).
import { SELECTORES } from '../configuracion/selectores.js';
import { MAXIMO_POR_LINEA, RUTAS } from '../configuracion/tienda.js';
import { agregar, contarUnidades, resolverCarrito } from '../modelos/carrito.js';
import { obtenerCatalogo, obtenerProducto } from '../modelos/catalogo.js';
import { anunciar } from '../utilidades/anunciador.js';
import { buscar, crear, icono, vaciar } from '../utilidades/dom.js';
import { aSlug, formatearPrecio, plural } from '../utilidades/formato.js';
import { mensajeFicha } from '../utilidades/mensajes-whatsapp.js';
import { abrirDialogo, prepararDialogo } from '../vistas/dialogo.js';
import { crearContador } from '../vistas/contador.js';
import * as vista from '../vistas/ficha.js';
import { prepararWhatsApp } from '../vistas/whatsapp.js';

const SLUG = /^[a-z0-9]+(-[a-z0-9]+)*$/;

function slugDeLaRuta() {
  const partes = window.location.pathname.split('/').filter(Boolean);
  // Sin decodeURIComponent: un slug válido no lleva «%», y una ruta mal codificada (/producto/%E0/) lanzaría un error.
  const candidato = partes[0] === 'producto' && partes[1] ? partes[1] : new URLSearchParams(window.location.search).get('producto');
  return candidato && SLUG.test(candidato) && candidato.length <= 120 ? candidato : null;
}

function textoVariante(variante) {
  return [variante.tamano, variante.sabor].filter(Boolean).join(' · ');
}

export async function iniciar() {
  const raiz = buscar(SELECTORES.ficha);
  const slug = slugDeLaRuta();
  let producto = null;
  try {
    producto = slug ? await obtenerProducto(slug) : null;
  } catch {
    raiz.setAttribute('aria-busy', 'false');
    vaciar(raiz).append(crear('div', { clase: 'estado-vacio' }, [
      crear('h1', { texto: 'No pudimos cargar este producto.' }),
      crear('div', { clase: 'acciones' }, [crear('button', { clase: 'boton boton--principal', texto: 'Intentar de nuevo', atributos: { type: 'button' } })]),
    ]));
    raiz.querySelector('button').addEventListener('click', () => window.location.reload());
    return;
  }
  raiz.setAttribute('aria-busy', 'false');
  if (!producto) {
    document.title = 'Producto no disponible · StideGym';
    vaciar(raiz).append(vista.productoInexistente());
    return;
  }
  document.title = `${producto.nombre} · StideGym`;
  const { productos } = await obtenerCatalogo();
  pintarFicha(raiz, producto, productos);
}

function pintarFicha(raiz, producto, todos) {
  const parametros = new URLSearchParams(window.location.search);
  const variantes = producto.variantes;
  const tamanos = producto.tamanos;
  const sabores = producto.sabores;

  // Variante inicial: la de la URL si existe; si no, el primer tamaño y el primer sabor disponible en él.
  const deUrl = variantes.find((v) => (!v.tamano || aSlug(v.tamano) === parametros.get('tamano')) && (!v.sabor || aSlug(v.sabor) === parametros.get('sabor')));
  let tamano = deUrl?.tamano ?? tamanos[0] ?? null;
  let sabor = deUrl?.sabor ?? null;

  const enTamano = (t) => variantes.filter((v) => v.tamano === t);
  const elegirSabor = (t, preferido) => {
    const lista = enTamano(t);
    const preferida = lista.find((v) => v.sabor === preferido && (v.disponible || v.precioPorDefinir));
    return (preferida ?? lista.find((v) => v.disponible || v.precioPorDefinir) ?? lista[0])?.sabor ?? null;
  };
  if (!deUrl) sabor = elegirSabor(tamano, null);
  const varianteActual = () => variantes.find((v) => v.tamano === tamano && v.sabor === sabor) ?? variantes[0];

  // ---------- Estructura ----------
  const zonaTamano = crear('div');
  const zonaSabor = crear('div');
  const zonaPrecio = crear('div');
  const zonaDisponibilidad = crear('div', { atributos: { 'aria-live': 'polite' } });
  const zonaCantidad = crear('div', { clase: 'ficha__grupo' });
  const ayudaCantidad = crear('p', { clase: 'ficha__ayuda', atributos: { id: 'ayuda-cantidad' } });
  const comprable = producto.disponibilidad !== 'consultar';

  const botonAgregar = crear('button', { clase: 'boton boton--principal boton--grande boton--ancho', texto: 'Agregar al carrito', atributos: { type: 'button' } });
  const enlaceWhatsApp = crear('a', { clase: 'boton boton--secundario boton--ancho whatsapp-secundario' }, [
    icono('chat'),
    crear('span', { texto: 'Consultar por WhatsApp' }),
    crear('span', { clase: 'visualmente-oculto', texto: ' (se abre en WhatsApp)' }),
  ]);
  const textoWhatsApp = enlaceWhatsApp.querySelector('span');
  const acciones = crear('div', { clase: 'ficha__acciones' }, [comprable ? botonAgregar : null, enlaceWhatsApp]);

  const contador = crearContador({
    valor: 1,
    maximo: MAXIMO_POR_LINEA,
    alCambiar: (n) => { pintarAyudaCantidad(); anunciar(`Cantidad: ${n}.`); },
  });
  contador.elemento.querySelector('input').setAttribute('aria-describedby', 'ayuda-cantidad');
  zonaCantidad.append(crear('p', { clase: 'ficha__grupo-titulo', texto: 'Cantidad', atributos: { 'aria-hidden': 'true' } }), contador.elemento, ayudaCantidad);

  const compra = crear('div', { clase: 'ficha__compra' }, [
    crear('div', { clase: 'ficha__cabeza' }, [
      crear('p', { clase: 'etiqueta', texto: producto.marca }),
      crear('h1', { texto: producto.nombre }),
      producto.resumen ? crear('p', { clase: 'texto-secundario', texto: producto.resumen }) : null,
    ]),
    zonaPrecio,
    zonaTamano,
    zonaSabor,
    zonaDisponibilidad,
    comprable ? zonaCantidad : null,
    acciones,
    vista.confianza(),
  ]);

  const relacionados = todos.filter((p) => p.id !== producto.id && p.categoria.slug === producto.categoria.slug)
    .concat(todos.filter((p) => p.id !== producto.id && p.categoria.slug !== producto.categoria.slug && p.disponibilidad === 'disponible'))
    .slice(0, 4);

  vaciar(raiz).append(
    vista.migas(producto),
    crear('div', { clase: 'ficha' }, [vista.galeria(producto), compra]),
    vista.acordeones(producto),
    vista.relacionados(relacionados),
  );

  // Barra fija inferior en móvil (aparece cuando «Agregar al carrito» sale de la vista)
  let barra = null;
  if (comprable) {
    const barraPrecio = crear('span', { clase: 'precio' });
    const barraVariante = crear('span', { clase: 'etiqueta' });
    const barraBoton = crear('button', { clase: 'boton boton--principal', texto: 'Agregar', atributos: { type: 'button', 'aria-label': 'Agregar al carrito' } });
    barra = crear('div', { clase: 'barra-fija', atributos: { hidden: true } }, [crear('div', { clase: 'barra-fija__datos' }, [barraPrecio, barraVariante]), barraBoton]);
    barra.actualizar = (v) => {
      barraPrecio.textContent = v.precioPorDefinir ? 'Precio por definir' : formatearPrecio(v.precioCentavos);
      barraVariante.textContent = textoVariante(v);
    };
    document.body.append(barra);
    barraBoton.addEventListener('click', () => botonAgregar.click());
    const observador = new IntersectionObserver(([entrada]) => {
      const pasado = !entrada.isIntersecting && entrada.boundingClientRect.top < 0;
      barra.hidden = !pasado;
      document.body.classList.toggle('con-barra-fija', pasado);
    });
    observador.observe(botonAgregar);
  }

  // ---------- Pintado según variante ----------
  function pintarAyudaCantidad() {
    const v = varianteActual();
    if (!v.disponible) { ayudaCantidad.textContent = ''; return; }
    const enLimite = contador.valor() >= v.maximo;
    if (!enLimite) ayudaCantidad.textContent = '';
    else if (v.maximo < MAXIMO_POR_LINEA) ayudaCantidad.textContent = `Solo quedan ${v.maximo} unidades.`;
    else ayudaCantidad.textContent = `Puede agregar hasta ${MAXIMO_POR_LINEA} unidades por pedido.`;
  }

  function pintarSelectores() {
    vaciar(zonaTamano);
    vaciar(zonaSabor);
    if (tamanos.length > 1) {
      const opciones = tamanos.map((t) => {
        const lista = enTamano(t);
        const conPrecio = lista.filter((v) => !v.precioPorDefinir);
        const precios = conPrecio.map((v) => v.precioCentavos);
        const porciones = lista[0]?.porciones > 1 && !/porciones|caja|unidad/i.test(t) ? `${lista[0].porciones} porciones` : null;
        const precio = precios.length ? formatearPrecio(Math.min(...precios)) : null;
        return {
          valor: t,
          detalle: [porciones, precio].filter(Boolean).join(' · ') || null,
          agotada: conPrecio.length > 0 && lista.every((v) => !v.disponible),
        };
      });
      const grupo = vista.grupoOpciones({ nombre: 'tamano', leyenda: 'Tamaño', opciones, seleccion: tamano, mosaico: true });
      zonaTamano.append(grupo.elemento);
    } else if (tamano) {
      zonaTamano.append(vista.textoFijo('Tamaño', tamano));
    }

    const saboresDelTamano = [...new Set(enTamano(tamano).map((v) => v.sabor).filter(Boolean))];
    if (saboresDelTamano.length > 1) {
      const opciones = saboresDelTamano.map((s) => {
        const v = enTamano(tamano).find((x) => x.sabor === s);
        return { valor: s, agotada: !v.precioPorDefinir && !v.disponible };
      });
      const grupo = vista.grupoOpciones({ nombre: 'sabor', leyenda: `Sabor: ${sabor}`, opciones, seleccion: sabor, mosaico: false });
      zonaSabor.append(grupo.elemento);
    } else if (saboresDelTamano.length === 1) {
      zonaSabor.append(vista.textoFijo('Sabor', saboresDelTamano[0]));
    } else if (sabores.length === 0 && producto.variantes.length === 1 && !tamano && producto.variantes[0].porciones) {
      zonaSabor.append(vista.textoFijo('Presentación', `${producto.variantes[0].porciones} porciones`));
    }
  }

  function pintarVariante({ conSelectores = true } = {}) {
    const v = varianteActual();
    if (conSelectores) pintarSelectores();
    vaciar(zonaPrecio).append(vista.precioFicha(v));
    vaciar(zonaDisponibilidad).append(vista.disponibilidadFicha(v));
    contador.fijar(contador.valor(), v.maximo || 1);
    pintarAyudaCantidad();

    if (comprable) {
      botonAgregar.hidden = !v.disponible;
      textoWhatsApp.textContent = v.disponible ? 'Consultar por WhatsApp' : 'Avisarme por WhatsApp';
      enlaceWhatsApp.classList.toggle('boton--principal', !v.disponible);
      enlaceWhatsApp.classList.toggle('boton--secundario', v.disponible);
      zonaCantidad.hidden = !v.disponible;
      barra?.actualizar(v);
    } else {
      // Complemento sin precio: sin compra en línea, la acción es consultar por WhatsApp.
      enlaceWhatsApp.classList.replace('boton--secundario', 'boton--principal');
      enlaceWhatsApp.classList.add('boton--grande');
    }

    // La URL refleja la variante para que el enlace de WhatsApp lleve a la misma selección.
    const consulta = new URLSearchParams();
    if (tamanos.length > 1 && v.tamano) consulta.set('tamano', aSlug(v.tamano));
    if (sabores.length > 1 && v.sabor) consulta.set('sabor', aSlug(v.sabor));
    const ruta = `${RUTAS.producto(producto.slug)}${consulta.size ? `?${consulta}` : ''}`;
    window.history.replaceState(null, '', ruta);
    prepararWhatsApp(enlaceWhatsApp, mensajeFicha(producto, v, ruta));
  }

  compra.addEventListener('change', (evento) => {
    const input = evento.target;
    if (!(input instanceof HTMLInputElement) || input.type !== 'radio') return;
    if (input.getAttribute('aria-disabled') === 'true') {
      // Se puede enfocar (para anunciarlo) pero no elegir: se vuelve a la opción anterior.
      const previo = input.name === 'tamano' ? tamano : sabor;
      const anterior = compra.querySelector(`input[name="${input.name}"][value="${CSS.escape(previo)}"]`);
      if (anterior) anterior.checked = true;
      anunciar(`${input.value}: agotado.`);
      return;
    }
    if (input.name === 'tamano') {
      tamano = input.value;
      sabor = elegirSabor(tamano, sabor);
    } else {
      sabor = input.value;
    }
    pintarVariante();
    const nuevo = compra.querySelector(`input[name="${input.name}"][value="${CSS.escape(input.value)}"]`);
    nuevo?.focus();
  });

  // ---------- Agregar al carrito ----------
  const hoja = buscar(SELECTORES.hojaAgregado);
  if (hoja) prepararDialogo(hoja);

  botonAgregar.addEventListener('click', async () => {
    const v = varianteActual();
    if (!v.disponible || botonAgregar.getAttribute('aria-disabled') === 'true') return;
    // aria-disabled (no disabled) para que el foco pueda volver al botón al cerrar la hoja.
    botonAgregar.setAttribute('aria-disabled', 'true');
    botonAgregar.textContent = 'Agregando…';
    const cantidad = contador.valor();
    const resultado = agregar(v.id, cantidad, v.maximo);
    if (!resultado) {
      botonAgregar.removeAttribute('aria-disabled');
      botonAgregar.textContent = 'Agregar al carrito';
      anunciar('Su carrito ya tiene el máximo de productos distintos por pedido.');
      return;
    }
    const resumen = await resolverCarrito();
    const unidades = contarUnidades();
    const detalle = [producto.nombre, v.tamano, v.sabor].filter(Boolean).join(', ');
    anunciar(`Se agregó ${detalle}, al carrito. Su carrito tiene ${plural(unidades, 'producto')}.`);
    botonAgregar.textContent = 'Agregado';
    if (hoja) {
      const cuerpo = buscar(SELECTORES.hojaAgregadoCuerpo, hoja);
      vaciar(cuerpo).append(
        crear('div', { clase: 'agregado' }, [
          crear('div', { clase: 'agregado__miniatura', atributos: { 'aria-hidden': 'true' } }),
          crear('div', { clase: 'agregado__datos' }, [
            crear('p', { clase: 'etiqueta texto-secundario', texto: producto.marca }),
            crear('p', { texto: producto.nombre, atributos: { 'data-peso': 'medio' } }),
            textoVariante(v) ? crear('p', { clase: 'texto-secundario', texto: textoVariante(v) }) : null,
            crear('p', { clase: 'texto-secundario', texto: `Cantidad en el carrito: ${resultado.cantidad}${resultado.recortada ? ' (máximo por pedido)' : ''}` }),
          ]),
        ]),
        crear('p', { clase: 'agregado__subtotal' }, [
          crear('span', { texto: `Subtotal del carrito (${plural(resumen.unidades, 'producto')})` }),
          crear('strong', { clase: 'precio', texto: formatearPrecio(resumen.subtotalCentavos) }),
        ]),
      );
      abrirDialogo(hoja);
    }
    window.setTimeout(() => {
      botonAgregar.removeAttribute('aria-disabled');
      botonAgregar.textContent = 'Agregar al carrito';
    }, 1200);
  });

  pintarVariante();
}
