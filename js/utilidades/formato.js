// Formato de importes y textos.
const FORMATO_GTQ = new Intl.NumberFormat('es-GT', { style: 'currency', currency: 'GTQ' });

/** 24000 → «Q240.00». Recibe centavos enteros. */
export function formatearPrecio(centavos) {
  return FORMATO_GTQ.format(centavos / 100);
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
