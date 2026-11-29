// Contrato de selectores: todos los data-js="…" del sitio se declaran aquí.
// Las vistas los leen de este archivo; nunca escriben el selector a mano.
const s = (nombre) => `[data-js="${nombre}"]`;

export const SELECTORES = Object.freeze({
  contenido: '#contenido',

  // Comunes (cabecera, pie, avisos)
  avisoDemo: s('aviso-demo'),
  contadorCarrito: s('contador-carrito'),
  enlaceCarrito: s('enlace-carrito'),
  botonMenu: s('boton-menu'),
  dialogoMenu: s('dialogo-menu'),
  cerrarDialogo: s('cerrar-dialogo'),
  whatsappFlotante: s('whatsapp-flotante'),
  whatsappEnlace: s('whatsapp-enlace'),
  anunciador: s('anunciador'),
  anioActual: s('anio-actual'),
  gimnasioDireccion: s('gimnasio-direccion'),
  gimnasioHorario: s('gimnasio-horario'),

  // Inicio
  destacados: s('destacados'),
  bandaDestacados: s('banda-destacados'),

  // Tienda
  tiendaTitulo: s('tienda-titulo'),
  tiendaConteo: s('tienda-conteo'),
  tiendaRejilla: s('tienda-rejilla'),
  tiendaChips: s('tienda-chips'),
  tiendaEstado: s('tienda-estado'),
  migaActual: s('miga-actual'),
  formularioFiltros: s('formulario-filtros'),
  dialogoFiltros: s('dialogo-filtros'),
  botonFiltrar: s('boton-filtrar'),
  verResultados: s('ver-resultados'),
  limpiarFiltros: s('limpiar-filtros'),
  selectorOrden: s('selector-orden'),
  grupoCategoria: s('grupo-categoria'),
  grupoObjetivo: s('grupo-objetivo'),
  grupoDisponibilidad: s('grupo-disponibilidad'),

  // Ficha
  ficha: s('ficha'),
  hojaAgregado: s('hoja-agregado'),
  hojaAgregadoCuerpo: s('hoja-agregado-cuerpo'),
  hojaAgregadoTitulo: s('hoja-agregado-titulo'),

  // Carrito
  carrito: s('carrito'),

  // Envío
  formularioEnvio: s('formulario-envio'),
  resumenErrores: s('resumen-errores'),
  bloqueDireccion: s('bloque-direccion'),
  recogerDetalle: s('recoger-detalle'),
  campoZona: s('campo-zona'),
  campoNombreFactura: s('campo-nombre-factura'),
  anuncioMunicipios: s('anuncio-municipios'),
  contadorNotas: s('contador-notas'),
  resumenPedido: s('resumen-pedido'),
  resumenPedidoTotal: s('resumen-pedido-total'),
  botonPagar: s('boton-pagar'),
  avisoPago: s('aviso-pago'),
});
