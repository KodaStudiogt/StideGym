// Enlaces de WhatsApp: flotante, secundario y de texto (docs/diseno/ux.md §4.8).
// El número sale de js/configuracion/entorno.js. Si estuviera vacío o no fuera válido, el botón queda deshabilitado con una nota.
import { WHATSAPP_NUMERO } from '../configuracion/entorno.js';
import { crear } from '../utilidades/dom.js';

const NUMERO_VALIDO = /^[1-9][0-9]{7,14}$/;
const NOTA_SIN_NUMERO = 'Pronto podrá escribirnos por WhatsApp: el número del gimnasio aún no está configurado.';
let contadorNotas = 0;

export const WHATSAPP_CONFIGURADO = NUMERO_VALIDO.test(WHATSAPP_NUMERO);

// Guatemala (+502) usa números de 8 dígitos. El número de prueba del cliente tiene 7: se usa tal cual,
// pero en desarrollo (localhost) se avisa por consola para no olvidar sustituirlo por el definitivo.
const NUMERO_GUATEMALA = /^502[0-9]{8}$/;
const EN_DESARROLLO = ['localhost', '127.0.0.1', '[::1]'].includes(window.location.hostname);
if (EN_DESARROLLO && WHATSAPP_NUMERO.startsWith('502') && !NUMERO_GUATEMALA.test(WHATSAPP_NUMERO)) {
  console.warn(`WHATSAPP_NUMERO (${WHATSAPP_NUMERO}) no tiene 8 dígitos después del 502: es el número de prueba del cliente; sustitúyalo por el definitivo en js/configuracion/entorno.js.`);
}

/** https://wa.me/<número>?text=<mensaje> o null si no hay número válido. */
export function enlaceWhatsApp(mensaje) {
  if (!WHATSAPP_CONFIGURADO) return null;
  return `https://wa.me/${WHATSAPP_NUMERO}?text=${encodeURIComponent(mensaje)}`;
}

function notaPara(el) {
  const id = el.dataset.notaId;
  if (id) return document.getElementById(id);
  contadorNotas += 1;
  const nota = crear('p', { clase: 'whatsapp-nota', texto: NOTA_SIN_NUMERO, atributos: { id: `nota-whatsapp-${contadorNotas}` } });
  el.dataset.notaId = nota.id;
  el.after(nota);
  return nota;
}

/**
 * Prepara un <a> de WhatsApp con el mensaje del contexto. Se puede llamar de nuevo
 * cuando cambia el mensaje (p. ej. al cambiar de variante en la ficha).
 * @param {HTMLAnchorElement} el
 * @param {string} mensaje
 * @param {{ flotante?: boolean, textoDeshabilitado?: string }} [opciones]
 */
export function prepararWhatsApp(el, mensaje, opciones = {}) {
  const href = enlaceWhatsApp(mensaje);
  if (href) {
    el.href = href;
    el.target = '_blank';
    el.rel = 'noopener noreferrer';
    el.removeAttribute('aria-disabled');
    el.classList.remove('es-deshabilitado');
    return;
  }
  el.removeAttribute('href');
  el.removeAttribute('target');
  el.setAttribute('aria-disabled', 'true');
  el.classList.add('es-deshabilitado');
  if (opciones.textoDeshabilitado) {
    // Enlaces compactos (cabecera de compra): el propio texto hace de nota.
    const texto = el.querySelector('span:not(.visualmente-oculto)');
    if (texto) texto.textContent = opciones.textoDeshabilitado;
    return;
  }
  if (opciones.flotante) {
    el.setAttribute('aria-label', 'WhatsApp próximamente: el número del gimnasio aún no está configurado');
    const texto = el.querySelector('.whatsapp-flotante__texto');
    if (texto) texto.textContent = 'WhatsApp próximamente';
    return;
  }
  el.setAttribute('aria-describedby', notaPara(el).id);
}
