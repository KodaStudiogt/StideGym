// Reglas del formulario de envío (docs/diseno/ux.md §2.5) y su copia en sessionStorage.
// Los `name` de los campos son el contrato con la Edge Function crear-pago (parámetros p_* de
// supabase/migrations/…_funciones_pedidos.sql): nombre, correo, telefono, metodo_entrega, departamento,
// municipio, zona, direccion, referencias, nit, nombre_factura, notas, acepta_terminos, consentimiento_whatsapp.
import { DEPARTAMENTOS, MUNICIPIOS_CON_ZONAS, ZONAS } from '../datos/guatemala.js';

const CLAVE = 'stidegym.envio';
// Solo se guarda lo que está en el formulario (docs/desarrollo/seguridad.md S-33). Las casillas no se guardan:
// el cliente vuelve a aceptar los términos y a decidir sobre WhatsApp en cada visita.
const CAMPOS_GUARDADOS = ['nombre', 'correo', 'telefono', 'metodo_entrega', 'departamento', 'municipio', 'zona', 'direccion', 'referencias', 'nit', 'nombre_factura', 'notas'];
export const MAXIMO_NOTAS = 300;

export function usaZonas(departamento, municipio) {
  return (MUNICIPIOS_CON_ZONAS[departamento] ?? []).includes(municipio);
}

export function esConsumidorFinal(nit) {
  return nit.replace(/[\s-]/g, '').toUpperCase() === 'CF' || nit.trim() === '';
}

/** Comprueba el dígito verificador del NIT guatemalteco (módulo 11). */
function nitValido(nit) {
  const limpio = nit.replace(/[\s-]/g, '').toUpperCase();
  if (limpio === 'CF') return true;
  if (!/^[0-9]{1,12}[0-9K]$/.test(limpio)) return false;
  const cuerpo = limpio.slice(0, -1);
  const verificador = limpio.slice(-1);
  let suma = 0;
  for (let i = 0; i < cuerpo.length; i += 1) suma += Number(cuerpo[cuerpo.length - 1 - i]) * (i + 2);
  const resto = (11 - (suma % 11)) % 11;
  return (resto === 10 ? 'K' : String(resto)) === verificador;
}

/** Valida un campo. Devuelve el mensaje de error de docs/diseno/ux.md o null. */
export function validarCampo(nombre, datos) {
  const v = (datos[nombre] ?? '').toString().trim();
  const domicilio = datos.metodo_entrega === 'domicilio';
  switch (nombre) {
    case 'nombre':
      return v.length >= 2 ? null : 'Escriba su nombre completo.';
    case 'correo':
      return /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(v) && v.length <= 254 ? null : 'Revise su correo; debe tener la forma nombre@dominio.com.';
    case 'telefono':
      return /^[2-7][0-9]{7}$/.test(v.replace(/[\s-]/g, '')) ? null : 'Escriba un número de 8 dígitos, sin el +502.';
    case 'metodo_entrega':
      return v === 'domicilio' || v === 'recoger' ? null : 'Elija cómo quiere recibir su pedido.';
    case 'departamento':
      return !domicilio || Object.hasOwn(DEPARTAMENTOS, v) ? null : 'Elija su departamento.';
    case 'municipio':
      return !domicilio || (DEPARTAMENTOS[datos.departamento] ?? []).includes(v) ? null : 'Elija su municipio.';
    case 'zona':
      return !domicilio || !usaZonas(datos.departamento, datos.municipio) || ZONAS.includes(Number(v)) ? null : 'Elija su zona.';
    case 'direccion':
      return !domicilio || (v.length >= 5 && v.length <= 200) ? null : 'Escriba su dirección para que podamos entregarle.';
    case 'nit':
      return nitValido(v || 'CF') ? null : 'Revise el NIT o escriba CF.';
    case 'nombre_factura':
      return esConsumidorFinal(datos.nit ?? '') || v.length >= 2 ? null : 'Escriba el nombre para la factura.';
    case 'notas':
      return v.length <= MAXIMO_NOTAS ? null : `Las notas pueden tener hasta ${MAXIMO_NOTAS} caracteres.`;
    case 'acepta_terminos':
      return datos.acepta_terminos ? null : 'Para continuar, acepte los términos y condiciones.';
    default:
      return null;
  }
}

export const ORDEN_VALIDACION = ['nombre', 'correo', 'telefono', 'metodo_entrega', 'departamento', 'municipio', 'zona', 'direccion', 'nit', 'nombre_factura', 'notas', 'acepta_terminos'];

export function validarTodo(datos) {
  const errores = new Map();
  for (const nombre of ORDEN_VALIDACION) {
    const error = validarCampo(nombre, datos);
    if (error) errores.set(nombre, error);
  }
  return errores;
}

export function guardarBorrador(datos) {
  const copia = {};
  for (const campo of CAMPOS_GUARDADOS) {
    if (typeof datos[campo] === 'string') copia[campo] = datos[campo].slice(0, 400);
  }
  try { window.sessionStorage.setItem(CLAVE, JSON.stringify(copia)); } catch { /* sin almacenamiento */ }
}

/** Lee el borrador; solo devuelve campos conocidos con texto (dato no confiable). */
export function leerBorrador() {
  try {
    const datos = JSON.parse(window.sessionStorage.getItem(CLAVE) ?? '{}');
    if (!datos || typeof datos !== 'object') return {};
    return Object.fromEntries(CAMPOS_GUARDADOS
      .filter((c) => typeof datos[c] === 'string')
      .map((c) => [c, datos[c].slice(0, 400)]));
  } catch {
    return {};
  }
}
