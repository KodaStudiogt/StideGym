// Tienda: filtros por categoría, objetivo y disponibilidad guardados en la URL (docs/diseno/ux.md §2.2).
import { SELECTORES } from '../configuracion/selectores.js';
import { DISPONIBILIDADES, OBJETIVOS, ORDENES, RUTAS } from '../configuracion/tienda.js';
import { obtenerCatalogo } from '../modelos/catalogo.js';
import { aParametros, contarActivos, contarOpciones, filtrar, leerFiltros, ordenar } from '../modelos/filtros.js';
import { anunciar } from '../utilidades/anunciador.js';
import { buscar, crear, icono, vaciar } from '../utilidades/dom.js';
import { plural } from '../utilidades/formato.js';
import { mensajeGeneral } from '../utilidades/mensajes-whatsapp.js';
import { abrirDialogo, prepararDialogo } from '../vistas/dialogo.js';
import { tarjetaProducto } from '../vistas/tarjeta-producto.js';
import { prepararWhatsApp } from '../vistas/whatsapp.js';

const POR_PAGINA = 12;
// Tarjetas de la primera pantalla (fila superior en escritorio): su imagen se carga sin diferir.
const TARJETAS_PRIORITARIAS = 4;
const escritorio = window.matchMedia('(min-width: 900px)');

export async function iniciar() {
  const el = {
    titulo: buscar(SELECTORES.tiendaTitulo),
    conteo: buscar(SELECTORES.tiendaConteo),
    rejilla: buscar(SELECTORES.tiendaRejilla),
    chips: buscar(SELECTORES.tiendaChips),
    estado: buscar(SELECTORES.tiendaEstado),
    miga: buscar(SELECTORES.migaActual),
    formulario: buscar(SELECTORES.formularioFiltros),
    dialogo: buscar(SELECTORES.dialogoFiltros),
    botonFiltrar: buscar(SELECTORES.botonFiltrar),
    verResultados: buscar(SELECTORES.verResultados),
    limpiar: buscar(SELECTORES.limpiarFiltros),
    orden: buscar(SELECTORES.selectorOrden),
    grupos: {
      categoria: buscar(SELECTORES.grupoCategoria),
      objetivo: buscar(SELECTORES.grupoObjetivo),
      disponibilidad: buscar(SELECTORES.grupoDisponibilidad),
    },
  };

  // Filtros: hoja modal en móvil, barra lateral (dialog abierto sin modal) en escritorio.
  prepararDialogo(el.dialogo);
  const ajustarDisposicion = () => {
    if (escritorio.matches) {
      if (el.dialogo.open && el.dialogo.matches(':modal')) el.dialogo.close();
      // Atributo open (no show()) para no mover el foco a los filtros al cargar la página.
      if (!el.dialogo.open) el.dialogo.setAttribute('open', '');
    } else if (el.dialogo.open && !el.dialogo.matches(':modal')) {
      el.dialogo.close();
    }
  };
  ajustarDisposicion();
  escritorio.addEventListener('change', ajustarDisposicion);
  el.botonFiltrar.addEventListener('click', () => abrirDialogo(el.dialogo));
  el.verResultados.addEventListener('click', () => el.dialogo.close());

  for (const orden of ORDENES) el.orden.append(crear('option', { texto: orden.nombre, atributos: { value: orden.slug } }));

  let catalogo;
  try {
    catalogo = await obtenerCatalogo();
  } catch {
    el.rejilla.setAttribute('aria-busy', 'false');
    vaciar(el.rejilla);
    vaciar(el.estado).append(crear('div', { clase: 'estado-vacio' }, [
      crear('h2', { texto: 'No pudimos cargar los productos. Revise su conexión e intente de nuevo.' }),
      crear('div', { clase: 'acciones' }, [crear('button', { clase: 'boton boton--principal', texto: 'Intentar de nuevo', atributos: { type: 'button' } })]),
    ]));
    el.estado.querySelector('button').addEventListener('click', () => window.location.reload());
    return;
  }

  const { productos, categorias } = catalogo;
  const opciones = {
    categoria: categorias.map((c) => ({ slug: c.slug, nombre: c.nombre })),
    objetivo: OBJETIVOS,
    disponibilidad: DISPONIBILIDADES,
  };
  let estado = leerFiltros(new URLSearchParams(window.location.search), categorias);
  let mostrados = POR_PAGINA;

  function pintarGrupos() {
    for (const [grupo, lista] of Object.entries(opciones)) {
      const conteos = contarOpciones(productos, estado, grupo, lista.map((o) => o.slug));
      const contenedor = vaciar(el.grupos[grupo]);
      for (const opcion of lista) {
        const n = conteos.get(opcion.slug);
        const marcada = estado[grupo].has(opcion.slug);
        const id = `filtro-${grupo}-${opcion.slug}`;
        contenedor.append(crear('div', { clase: `filtro-opcion${n === 0 && !marcada ? ' filtro-opcion--vacia' : ''}` }, [
          crear('input', { atributos: { type: 'checkbox', id, name: grupo, value: opcion.slug, checked: marcada, disabled: n === 0 && !marcada } }),
          crear('label', { atributos: { for: id } }, [`${opcion.nombre} `, crear('span', { clase: 'filtro-opcion__conteo', texto: `(${n})` })]),
        ]));
      }
    }
  }

  function nombreDe(grupo, slug) {
    return opciones[grupo].find((o) => o.slug === slug)?.nombre ?? slug;
  }

  function pintarChips() {
    vaciar(el.chips);
    for (const grupo of Object.keys(opciones)) {
      for (const slug of estado[grupo]) {
        const nombre = nombreDe(grupo, slug);
        const chip = crear('button', { clase: 'chip', atributos: { type: 'button', 'aria-label': `Quitar filtro: ${nombre}` } }, [nombre, crear('span', { texto: '×', atributos: { 'aria-hidden': 'true' } })]);
        chip.addEventListener('click', () => {
          estado[grupo].delete(slug);
          aplicar({ foco: el.titulo });
        });
        el.chips.append(crear('li', {}, [chip]));
      }
    }
    if (contarActivos(estado)) {
      const todo = crear('button', { clase: 'boton-texto', texto: 'Quitar todo', atributos: { type: 'button' } });
      todo.addEventListener('click', () => limpiar());
      el.chips.append(crear('li', {}, [todo]));
    }
    el.chips.hidden = !contarActivos(estado);
  }

  function pintarResultados() {
    const resultado = ordenar(filtrar(productos, estado), estado.orden);
    const activos = contarActivos(estado);
    const unaCategoria = estado.categoria.size === 1 ? nombreDe('categoria', [...estado.categoria][0]) : null;
    el.titulo.textContent = unaCategoria ?? 'Tienda';
    el.miga.textContent = unaCategoria ?? 'Tienda';
    document.title = `${unaCategoria ?? 'Tienda'} · StideGym`;
    el.conteo.textContent = plural(resultado.length, 'producto');
    el.botonFiltrar.querySelector('span').textContent = activos ? `Filtrar (${activos})` : 'Filtrar';
    el.verResultados.textContent = `Ver ${plural(resultado.length, 'producto')}`;
    el.orden.value = estado.orden;

    el.rejilla.setAttribute('aria-busy', 'false');
    vaciar(el.rejilla).append(...resultado.slice(0, mostrados).map((p, i) => tarjetaProducto(p, { prioritaria: i < TARJETAS_PRIORITARIAS })));
    vaciar(el.estado);

    if (!resultado.length) {
      const boton = crear('button', { clase: 'boton boton--principal', texto: 'Quitar filtros', atributos: { type: 'button' } });
      boton.addEventListener('click', () => limpiar());
      const whatsapp = crear('a', { clase: 'boton boton--secundario' }, [icono('chat'), 'Preguntar por WhatsApp', crear('span', { clase: 'visualmente-oculto', texto: ' (se abre en WhatsApp)' })]);
      const acciones = crear('div', { clase: 'acciones' }, [boton, whatsapp]);
      el.estado.append(crear('div', { clase: 'estado-vacio' }, [
        crear('h2', { texto: 'No encontramos productos con esos filtros' }),
        crear('p', { clase: 'texto-secundario', texto: 'Pruebe quitando algún filtro o escríbanos y le ayudamos a encontrarlo.' }),
        acciones,
      ]));
      prepararWhatsApp(whatsapp, mensajeGeneral());
    } else if (resultado.length > mostrados) {
      const mas = crear('button', { clase: 'boton boton--secundario', texto: 'Cargar más productos', atributos: { type: 'button' } });
      mas.addEventListener('click', () => {
        const antes = mostrados;
        mostrados += POR_PAGINA;
        pintarResultados();
        const total = Math.min(mostrados, resultado.length);
        anunciar(`Se cargaron ${total - antes} productos más. Mostrando ${total} de ${resultado.length}.`);
        el.rejilla.children[antes]?.querySelector('a')?.focus();
      });
      el.estado.append(crear('div', { clase: 'banda__pie' }, [
        mas,
        crear('p', { clase: 'texto-secundario', texto: `Mostrando ${mostrados} de ${resultado.length}` }),
      ]));
    }
    return resultado.length;
  }

  function pintar() {
    pintarGrupos();
    pintarChips();
    return pintarResultados();
  }

  function aplicar({ foco = null, historial = 'push' } = {}) {
    mostrados = POR_PAGINA;
    const consulta = aParametros(estado).toString();
    const url = `${RUTAS.tienda}${consulta ? `?${consulta}` : ''}`;
    if (historial === 'push' && url !== `${window.location.pathname}${window.location.search}`) window.history.pushState(null, '', url);
    const n = pintar();
    anunciar(`${plural(n, 'producto')}.`, 200);
    if (foco) foco.focus();
  }

  function limpiar() {
    estado = { categoria: new Set(), objetivo: new Set(), disponibilidad: new Set(), orden: estado.orden };
    aplicar({ foco: el.titulo });
  }

  el.formulario.addEventListener('change', (evento) => {
    const input = evento.target;
    if (!(input instanceof HTMLInputElement) || !Object.hasOwn(opciones, input.name)) return;
    if (input.checked) estado[input.name].add(input.value);
    else estado[input.name].delete(input.value);
    const id = input.id;
    aplicar();
    document.getElementById(id)?.focus();
  });
  el.formulario.addEventListener('submit', (evento) => evento.preventDefault());
  el.limpiar.addEventListener('click', () => {
    estado = { categoria: new Set(), objetivo: new Set(), disponibilidad: new Set(), orden: estado.orden };
    aplicar({ foco: buscar('[data-foco-inicial]', el.dialogo) });
  });
  el.orden.addEventListener('change', () => {
    estado.orden = ORDENES.some((o) => o.slug === el.orden.value) ? el.orden.value : 'recomendados';
    aplicar();
  });
  window.addEventListener('popstate', () => {
    estado = leerFiltros(new URLSearchParams(window.location.search), categorias);
    mostrados = POR_PAGINA;
    pintar();
  });

  pintar();
}

