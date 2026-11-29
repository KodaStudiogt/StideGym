// Ayudas para construir DOM sin innerHTML (docs/desarrollo/seguridad.md S-32).
// Todo texto entra por textContent; los atributos, por setAttribute con valores ya validados.

const SVG_NS = 'http://www.w3.org/2000/svg';
const RUTA_ICONOS = '/recursos/iconos.svg';

/**
 * Crea un elemento.
 * @param {string} etiqueta
 * @param {{clase?: string, texto?: string|number, atributos?: Record<string, string|number|boolean|null|undefined>}} [opciones]
 * @param {Array<Node|string|null|undefined|false>} [hijos]
 */
export function crear(etiqueta, opciones = {}, hijos = []) {
  const el = document.createElement(etiqueta);
  if (opciones.clase) el.className = opciones.clase;
  if (opciones.texto !== undefined && opciones.texto !== null) el.textContent = String(opciones.texto);
  if (opciones.atributos) ponerAtributos(el, opciones.atributos);
  anexar(el, hijos);
  return el;
}

export function ponerAtributos(el, atributos) {
  for (const [nombre, valor] of Object.entries(atributos)) {
    if (valor === null || valor === undefined || valor === false) el.removeAttribute(nombre);
    else el.setAttribute(nombre, valor === true ? '' : String(valor));
  }
}

export function anexar(padre, hijos) {
  for (const hijo of hijos) {
    if (hijo === null || hijo === undefined || hijo === false) continue;
    padre.append(typeof hijo === 'string' ? document.createTextNode(hijo) : hijo);
  }
  return padre;
}

export function vaciar(el) {
  el.replaceChildren();
  return el;
}

/** Icono decorativo del sprite recursos/iconos.svg (aria-hidden). */
export function icono(nombre, clase = 'icono') {
  const svg = document.createElementNS(SVG_NS, 'svg');
  svg.setAttribute('class', clase);
  svg.setAttribute('aria-hidden', 'true');
  svg.setAttribute('focusable', 'false');
  const uso = document.createElementNS(SVG_NS, 'use');
  uso.setAttribute('href', `${RUTA_ICONOS}#${nombre}`);
  svg.append(uso);
  return svg;
}

/** Texto solo para lectores de pantalla. */
export function textoOculto(texto) {
  return crear('span', { clase: 'visualmente-oculto', texto });
}

export function buscar(selector, raiz = document) {
  return raiz.querySelector(selector);
}

export function buscarTodos(selector, raiz = document) {
  return Array.from(raiz.querySelectorAll(selector));
}
