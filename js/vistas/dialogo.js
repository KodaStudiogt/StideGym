// Diálogos modales con <dialog> (docs/diseno/ux.md §3.2): el foco entra al título, Esc cierra y,
// al cerrar, el navegador devuelve el foco al control que lo abrió.
import { SELECTORES } from '../configuracion/selectores.js';

export function abrirDialogo(dialogo) {
  if (dialogo.open) return;
  dialogo.showModal();
  const titulo = dialogo.querySelector('[data-foco-inicial]');
  if (titulo) titulo.focus();
}

/** Botones de cierre y clic en el fondo. Se llama una vez por diálogo. */
export function prepararDialogo(dialogo) {
  if (dialogo.dataset.preparado) return;
  dialogo.dataset.preparado = 'si';
  dialogo.addEventListener('click', (evento) => {
    if (evento.target.closest(SELECTORES.cerrarDialogo)) {
      dialogo.close();
      return;
    }
    // Clic en el fondo (fuera de la caja del diálogo)
    if (evento.target === dialogo && dialogo.matches(':modal')) {
      const caja = dialogo.getBoundingClientRect();
      const dentro = evento.clientX >= caja.left && evento.clientX <= caja.right && evento.clientY >= caja.top && evento.clientY <= caja.bottom;
      if (!dentro) dialogo.close();
    }
  });
}
