// Región global de anuncios (docs/diseno/ux.md §3.5): un único role="status" por página.
import { SELECTORES } from '../configuracion/selectores.js';

let temporizador = null;

/** Anuncia un texto. Con retraso, solo se anuncia el último de una ráfaga (filtros). */
export function anunciar(texto, retrasoMs = 0) {
  const region = document.querySelector(SELECTORES.anunciador);
  if (!region) return;
  clearTimeout(temporizador);
  temporizador = setTimeout(() => {
    region.textContent = '';
    // Un cuadro después, para que el lector de pantalla note el cambio aunque el texto se repita.
    requestAnimationFrame(() => { region.textContent = texto; });
  }, retrasoMs);
}
