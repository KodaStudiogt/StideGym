// Paso 1 de 2: datos de envío (docs/diseno/ux.md §2.5). El pago con Recurrente aún no está conectado:
// el botón queda en «Pago en línea próximamente» (aria-disabled) y nunca se envían datos a ningún servidor.
import { SELECTORES } from '../configuracion/selectores.js';
import { RUTAS } from '../configuracion/tienda.js';
import { DEPARTAMENTOS, ZONAS } from '../datos/guatemala.js';
import { resolverCarrito } from '../modelos/carrito.js';
import {
  esConsumidorFinal, guardarBorrador, leerBorrador, MAXIMO_NOTAS, ORDEN_VALIDACION, usaZonas, validarCampo, validarTodo,
} from '../modelos/formulario-envio.js';
import { anunciar } from '../utilidades/anunciador.js';
import { buscar, buscarTodos, crear, icono, vaciar } from '../utilidades/dom.js';
import { formatearPrecio } from '../utilidades/formato.js';
import { mensajeCompra, mensajeGeneral } from '../utilidades/mensajes-whatsapp.js';
import { filasResumen, listaCompacta } from '../vistas/resumen.js';
import { prepararWhatsApp } from '../vistas/whatsapp.js';

const escritorio = window.matchMedia('(min-width: 900px)');

// En la cabecera de compra no cabe una nota aparte: el texto del enlace la sustituye.
function opcionesEnlace(enlace) {
  return enlace.closest('.cabecera') ? { textoDeshabilitado: 'WhatsApp próximamente' } : {};
}

function datosDe(formulario) {
  const fd = new FormData(formulario);
  const datos = {};
  for (const [clave, valor] of fd.entries()) datos[clave] = typeof valor === 'string' ? valor : '';
  datos.acepta_terminos = formulario.elements.acepta_terminos.checked;
  datos.consentimiento_whatsapp = formulario.elements.consentimiento_whatsapp.checked;
  return datos;
}

function opcion(valor, texto = valor) {
  return crear('option', { texto, atributos: { value: valor } });
}

export async function iniciar() {
  const formulario = buscar(SELECTORES.formularioEnvio);
  const resumenErrores = buscar(SELECTORES.resumenErrores);
  const bloqueDireccion = buscar(SELECTORES.bloqueDireccion);
  const campoZona = buscar(SELECTORES.campoZona);
  const campoNombreFactura = buscar(SELECTORES.campoNombreFactura);
  const anuncioMunicipios = buscar(SELECTORES.anuncioMunicipios);
  const contadorNotas = buscar(SELECTORES.contadorNotas);
  const avisoPago = buscar(SELECTORES.avisoPago);
  const campos = formulario.elements;
  const tocados = new Set();

  // ---------- Selectores dependientes ----------
  for (const departamento of Object.keys(DEPARTAMENTOS)) campos.departamento.append(opcion(departamento));
  for (const zona of ZONAS) campos.zona.append(opcion(String(zona), `Zona ${zona}`));

  function llenarMunicipios(anunciarCambio) {
    const lista = DEPARTAMENTOS[campos.departamento.value] ?? [];
    const previo = campos.municipio.value;
    vaciar(campos.municipio).append(opcion('', lista.length ? 'Elija su municipio' : 'Primero elija el departamento'));
    for (const municipio of lista) campos.municipio.append(opcion(municipio));
    campos.municipio.disabled = !lista.length;
    if (lista.includes(previo)) campos.municipio.value = previo;
    if (anunciarCambio && lista.length) anuncioMunicipios.textContent = `Se cargaron ${lista.length} municipios.`;
  }

  function pintarCondicionales() {
    const domicilio = campos.metodo_entrega.value === 'domicilio';
    bloqueDireccion.hidden = !domicilio;
    const conZonas = domicilio && usaZonas(campos.departamento.value, campos.municipio.value);
    campoZona.hidden = !conZonas;
    if (!conZonas) campos.zona.value = '';
    campoNombreFactura.hidden = esConsumidorFinal(campos.nit.value);
    contadorNotas.textContent = `${campos.notas.value.length} / ${MAXIMO_NOTAS}`;
  }

  // ---------- Borrador en sessionStorage ----------
  const borrador = leerBorrador();
  for (const [nombre, valor] of Object.entries(borrador)) {
    if (nombre === 'metodo_entrega') {
      const radio = formulario.querySelector(`input[name="metodo_entrega"][value="${valor === 'recoger' ? 'recoger' : 'domicilio'}"]`);
      if (radio) radio.checked = true;
    } else if (nombre !== 'municipio' && nombre !== 'zona' && campos[nombre] && 'value' in campos[nombre]) {
      campos[nombre].value = valor;
    }
  }
  llenarMunicipios(false);
  if (borrador.municipio) campos.municipio.value = (DEPARTAMENTOS[campos.departamento.value] ?? []).includes(borrador.municipio) ? borrador.municipio : '';
  if (borrador.zona) campos.zona.value = ZONAS.includes(Number(borrador.zona)) ? borrador.zona : '';
  pintarCondicionales();

  // ---------- Errores por campo ----------
  function elementoDe(nombre) {
    const el = campos[nombre];
    return el instanceof RadioNodeList ? el[0] : el;
  }

  function mostrarError(nombre, mensaje) {
    const control = elementoDe(nombre);
    if (!control) return;
    const contenedor = control.closest('[data-campo]') ?? control.parentElement;
    const id = `error-${nombre}`;
    let error = document.getElementById(id);
    const descritos = (control.getAttribute('aria-describedby') ?? '').split(' ').filter((x) => x && x !== id);
    if (!mensaje) {
      error?.remove();
      if (campos[nombre] instanceof RadioNodeList) { for (const r of campos[nombre]) r.removeAttribute('aria-invalid'); } else control.removeAttribute('aria-invalid');
      control.setAttribute('aria-describedby', descritos.join(' '));
      if (!descritos.length) control.removeAttribute('aria-describedby');
      return;
    }
    if (!error) {
      error = crear('p', { clase: 'campo__error', atributos: { id } }, [icono('alerta', 'icono icono--sm'), crear('span')]);
      contenedor.append(error);
    }
    error.querySelector('span').textContent = mensaje;
    if (campos[nombre] instanceof RadioNodeList) { for (const r of campos[nombre]) r.setAttribute('aria-invalid', 'true'); } else control.setAttribute('aria-invalid', 'true');
    control.setAttribute('aria-describedby', [...descritos, id].join(' '));
  }

  function validarUno(nombre) {
    const datos = datosDe(formulario);
    const visible = !elementoDe(nombre)?.closest('[hidden]');
    mostrarError(nombre, visible ? validarCampo(nombre, datos) : null);
  }

  // Validación al salir del campo y al enviar; no mientras se escribe (docs/diseno/ux.md §2.5).
  formulario.addEventListener('focusout', (evento) => {
    const nombre = evento.target.name;
    if (!nombre || !ORDEN_VALIDACION.includes(nombre)) return;
    tocados.add(nombre);
    validarUno(nombre);
  });

  formulario.addEventListener('change', (evento) => {
    const nombre = evento.target.name;
    if (nombre === 'departamento') {
      llenarMunicipios(true);
      campos.municipio.value = '';
    }
    pintarCondicionales();
    if (tocados.has(nombre) && evento.target.getAttribute('aria-invalid') === 'true') validarUno(nombre);
    guardarBorrador(datosDe(formulario));
    pintarResumen();
  });

  formulario.addEventListener('input', (evento) => {
    const nombre = evento.target.name;
    if (nombre === 'notas') contadorNotas.textContent = `${campos.notas.value.length} / ${MAXIMO_NOTAS}`;
    if (nombre === 'nit') campoNombreFactura.hidden = esConsumidorFinal(campos.nit.value);
    // Los errores se muestran al salir del campo, pero se retiran en cuanto el valor es válido:
    // si se retiraran al salir, el formulario se movería bajo el puntero y el siguiente clic se perdería.
    if (evento.target.getAttribute('aria-invalid') === 'true' && !validarCampo(nombre, datosDe(formulario))) mostrarError(nombre, null);
    guardarBorrador(datosDe(formulario));
  });

  formulario.addEventListener('submit', (evento) => {
    evento.preventDefault();
    const datos = datosDe(formulario);
    const errores = validarTodo(datos);
    for (const nombre of ORDEN_VALIDACION) {
      const visible = !elementoDe(nombre)?.closest('[hidden]');
      if (!visible) errores.delete(nombre);
      mostrarError(nombre, visible ? errores.get(nombre) ?? null : null);
    }
    avisoPago.hidden = true;
    if (errores.size) {
      vaciar(resumenErrores).append(
        icono('alerta'),
        crear('div', { clase: 'aviso__cuerpo' }, [
          crear('p', { texto: `Revise ${errores.size === 1 ? '1 campo' : `${errores.size} campos`}:` }),
          crear('ul', {}, [...errores].map(([nombre, mensaje]) => {
            const control = elementoDe(nombre);
            const enlace = crear('a', { texto: mensaje, atributos: { href: `#${control.id}` } });
            enlace.addEventListener('click', (e) => { e.preventDefault(); control.focus(); });
            return crear('li', {}, [enlace]);
          })),
        ]),
      );
      resumenErrores.hidden = false;
      resumenErrores.focus();
      return;
    }
    resumenErrores.hidden = true;
    guardarBorrador(datos);
    avisoPago.hidden = false;
    anunciar('Sus datos están completos. El pago en línea estará disponible pronto; no se hizo ningún cobro.');
  });

  // ---------- Resumen del pedido ----------
  const zonaResumen = buscar(SELECTORES.resumenPedido);
  const totalResumen = buscar(SELECTORES.resumenPedidoTotal);
  const plegable = zonaResumen.closest('details');
  const ajustarPlegable = () => { if (plegable) plegable.open = escritorio.matches; };
  ajustarPlegable();
  escritorio.addEventListener('change', ajustarPlegable);

  let carrito = null;
  async function pintarResumen() {
    if (!carrito) {
      try { carrito = await resolverCarrito(); } catch { carrito = null; }
    }
    vaciar(zonaResumen);
    if (!carrito || !carrito.unidades) {
      totalResumen.textContent = formatearPrecio(0);
      zonaResumen.append(crear('p', {}, ['Su carrito está vacío. ', crear('a', { clase: 'enlace', texto: 'Ver tienda', atributos: { href: RUTAS.tienda } })]));
      for (const enlace of buscarTodos(SELECTORES.whatsappEnlace)) {
        if (enlace.dataset.mensaje === 'compra') prepararWhatsApp(enlace, mensajeGeneral(), opcionesEnlace(enlace));
      }
      return;
    }
    const recoger = campos.metodo_entrega.value === 'recoger';
    zonaResumen.append(
      listaCompacta(carrito.lineas),
      filasResumen({ unidades: carrito.unidades, subtotalCentavos: carrito.subtotalCentavos, envio: recoger ? 'Gratis' : 'Por confirmar' }),
      crear('p', { clase: 'texto-secundario texto-pequeno' }, [crear('a', { clase: 'enlace-suelto', texto: 'Editar carrito', atributos: { href: RUTAS.carrito } })]),
    );
    totalResumen.textContent = formatearPrecio(carrito.subtotalCentavos);
    for (const enlace of buscarTodos(SELECTORES.whatsappEnlace)) {
      if (enlace.dataset.mensaje === 'compra') prepararWhatsApp(enlace, mensajeCompra(carrito.subtotalCentavos), opcionesEnlace(enlace));
    }
  }
  await pintarResumen();
}
