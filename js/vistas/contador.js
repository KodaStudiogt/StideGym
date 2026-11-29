// Contador de cantidad (docs/diseno/ux.md §4.7): «−», campo y «+», con límites y aria-disabled.
import { crear, icono } from '../utilidades/dom.js';

let secuencia = 0;

/**
 * @param {{ valor: number, maximo: number, compacto?: boolean, etiqueta?: string, alCambiar: (n: number) => void }} opciones
 * @returns {{ elemento: HTMLElement, fijar: (valor: number, maximo?: number) => void, valor: () => number }}
 */
export function crearContador({ valor, maximo, compacto = false, etiqueta = 'Cantidad', alCambiar }) {
  secuencia += 1;
  const idCampo = `cantidad-${secuencia}`;
  let actual = valor;
  let tope = Math.max(1, maximo);

  const menos = crear('button', { clase: 'contador__boton', atributos: { type: 'button', 'aria-label': 'Disminuir cantidad' } }, [icono('menos', 'icono icono--sm')]);
  const mas = crear('button', { clase: 'contador__boton', atributos: { type: 'button', 'aria-label': 'Aumentar cantidad' } }, [icono('mas', 'icono icono--sm')]);
  const campo = crear('input', {
    clase: 'contador__campo',
    atributos: { id: idCampo, type: 'text', inputmode: 'numeric', pattern: '[0-9]*', autocomplete: 'off', value: String(actual) },
  });
  const grupo = crear('div', { clase: `contador${compacto ? ' contador--compacto' : ''}`, atributos: { role: 'group', 'aria-label': etiqueta } }, [
    menos,
    crear('label', { clase: 'visualmente-oculto', texto: etiqueta, atributos: { for: idCampo } }),
    campo,
    mas,
  ]);

  function pintar() {
    campo.value = String(actual);
    menos.setAttribute('aria-disabled', String(actual <= 1));
    mas.setAttribute('aria-disabled', String(actual >= tope));
  }

  function cambiar(nuevo) {
    const limitado = Math.max(1, Math.min(tope, nuevo));
    const cambio = limitado !== actual;
    actual = limitado;
    pintar();
    if (cambio) alCambiar(actual);
  }

  menos.addEventListener('click', () => { if (actual > 1) cambiar(actual - 1); });
  mas.addEventListener('click', () => { if (actual < tope) cambiar(actual + 1); });
  campo.addEventListener('change', () => {
    const n = Number.parseInt(campo.value.replace(/\D/g, ''), 10);
    cambiar(Number.isFinite(n) ? n : 1);
    pintar();
  });

  pintar();
  return {
    elemento: grupo,
    valor: () => actual,
    fijar(nuevo, nuevoMaximo = tope) {
      tope = Math.max(1, nuevoMaximo);
      actual = Math.max(1, Math.min(tope, nuevo));
      pintar();
    },
  };
}
