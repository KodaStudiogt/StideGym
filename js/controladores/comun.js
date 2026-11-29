// Comportamiento común a todas las páginas: aviso de demostración, contador del carrito,
// menú móvil, WhatsApp flotante y año del pie.
import { SELECTORES } from '../configuracion/selectores.js';
import { ES_DEMOSTRACION } from '../modelos/catalogo.js';
import { contarUnidades, EVENTO_CAMBIO } from '../modelos/carrito.js';
import { buscar, buscarTodos } from '../utilidades/dom.js';
import { mensajeGeneral } from '../utilidades/mensajes-whatsapp.js';
import { abrirDialogo, prepararDialogo } from '../vistas/dialogo.js';
import { prepararWhatsApp } from '../vistas/whatsapp.js';

function pintarContador() {
  const unidades = contarUnidades();
  const contador = buscar(SELECTORES.contadorCarrito);
  const enlace = buscar(SELECTORES.enlaceCarrito);
  if (contador) {
    contador.textContent = unidades > 99 ? '99+' : String(unidades);
    contador.hidden = unidades === 0;
  }
  if (enlace) enlace.setAttribute('aria-label', `Carrito, ${unidades} ${unidades === 1 ? 'producto' : 'productos'}`);
}

export function iniciarComun() {
  const aviso = buscar(SELECTORES.avisoDemo);
  if (aviso) aviso.hidden = !ES_DEMOSTRACION;

  pintarContador();
  window.addEventListener(EVENTO_CAMBIO, pintarContador);
  window.addEventListener('storage', pintarContador);

  const menu = buscar(SELECTORES.dialogoMenu);
  const botonMenu = buscar(SELECTORES.botonMenu);
  if (menu && botonMenu) {
    prepararDialogo(menu);
    botonMenu.addEventListener('click', () => abrirDialogo(menu));
  }

  const flotante = buscar(SELECTORES.whatsappFlotante);
  if (flotante) prepararWhatsApp(flotante, mensajeGeneral(), { flotante: true });
  for (const enlace of buscarTodos(SELECTORES.whatsappEnlace)) {
    if (enlace.dataset.mensaje === 'general') prepararWhatsApp(enlace, mensajeGeneral());
  }

  const anio = buscar(SELECTORES.anioActual);
  if (anio) anio.textContent = String(new Date().getFullYear());
}
