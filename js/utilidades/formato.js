// Formato de importes y textos.
const FORMATO_GTQ = new Intl.NumberFormat('es-GT', { style: 'currency', currency: 'GTQ' });

/**
 * 125000 → «Q1,250.00» (docs/diseno/ux.md). Recibe centavos enteros.
 * Algunas versiones de ICU separan el símbolo con un espacio («Q 1,250.00»): se quita para que el
 * formato sea el mismo en todos los navegadores.
 */
export function formatearPrecio(centavos) {
  return FORMATO_GTQ.formatToParts(centavos / 100)
    .filter((parte) => !(parte.type === 'literal' && parte.value.trim() === ''))
    .map((parte) => parte.value)
    .join('');
}

/** «1 producto» / «3 productos». */
export function plural(n, singular, pluralTexto = `${singular}s`) {
  return `${n} ${n === 1 ? singular : pluralTexto}`;
}

/** Normaliza un texto a slug de URL: «Cookies & Cream» → «cookies-cream». */
export function aSlug(texto) {
  return String(texto)
    .normalize('NFD').replace(/[̀-ͯ]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
}
