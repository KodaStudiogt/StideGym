// Punto de entrada de todas las páginas (ES module, sin build).
// Cada página declara su controlador en <body data-pagina="…">.
import { iniciarComun } from './controladores/comun.js';

const CONTROLADORES = {
  inicio: () => import('./controladores/inicio.js'),
  tienda: () => import('./controladores/tienda.js'),
  producto: () => import('./controladores/producto.js'),
  carrito: () => import('./controladores/carrito.js'),
  envio: () => import('./controladores/envio.js'),
};

iniciarComun();

const pagina = document.body.dataset.pagina;
if (Object.hasOwn(CONTROLADORES, pagina)) {
  CONTROLADORES[pagina]()
    .then((modulo) => modulo.iniciar())
    .catch((error) => {
      // Sin datos de usuario en el registro (docs/desarrollo/seguridad.md S-53 aplica también al front).
      console.error(`No se pudo iniciar la página «${pagina}».`, error?.message ?? '');
    });
}
