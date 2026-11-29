// Inicio: destacados (docs/diseno/ux.md §2.1). Si fallan, la banda se oculta entera.
import { SELECTORES } from '../configuracion/selectores.js';
import { obtenerCatalogo } from '../modelos/catalogo.js';
import { buscar, vaciar } from '../utilidades/dom.js';
import { tarjetaProducto } from '../vistas/tarjeta-producto.js';

export async function iniciar() {
  const banda = buscar(SELECTORES.bandaDestacados);
  const rejilla = buscar(SELECTORES.destacados);
  if (!banda || !rejilla) return;
  try {
    const { productos } = await obtenerCatalogo();
    // Productos del gimnasio con compra en línea. No se usa «Más vendido» sin datos de ventas
    // (docs/marketing/catalogo-propuesto.md §7.5).
    const destacados = productos.filter((p) => p.disponibilidad === 'disponible').slice(0, 8);
    if (!destacados.length) { banda.hidden = true; return; }
    vaciar(rejilla).append(...destacados.map((p) => tarjetaProducto(p)));
    rejilla.setAttribute('aria-busy', 'false');
  } catch {
    banda.hidden = true;
  }
}
