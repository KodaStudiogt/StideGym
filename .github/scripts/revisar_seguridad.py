"""Revisa que no se pierdan las protecciones del sitio estático (contratos 3 y 5 de CLAUDE.md y S-32).

- vercel.json conserva las cabeceras de seguridad y una CSP sin 'unsafe-inline', 'unsafe-eval' ni comodines.
- Ningún HTML publicado usa estilos, scripts ni manejadores en línea, ni scripts de otros dominios.
- El JavaScript no inserta HTML desde texto.
- .vercelignore sigue excluyendo lo interno.
"""
import json
import pathlib
import re
import sys

raiz = pathlib.Path(__file__).resolve().parents[2]
errores = []

config = json.loads((raiz / "vercel.json").read_text(encoding="utf-8"))
cabeceras = {}
for bloque in config.get("headers", []):
    if bloque.get("source") == "/(.*)":
        cabeceras = {h["key"].lower(): h["value"] for h in bloque["headers"]}
for nombre in (
    "content-security-policy", "strict-transport-security", "x-content-type-options", "x-frame-options",
    "referrer-policy", "permissions-policy", "cross-origin-opener-policy", "cross-origin-resource-policy",
):
    if nombre not in cabeceras:
        errores.append(f"vercel.json: falta la cabecera {nombre}")

csp = {}
for parte in cabeceras.get("content-security-policy", "").split(";"):
    if parte.split():
        nombre, *valores = parte.split()
        csp[nombre] = valores
for nombre, valores in csp.items():
    for malo in ("'unsafe-inline'", "'unsafe-eval'", "*", "https:", "http:"):
        if malo in valores:
            errores.append(f"CSP: {nombre} no puede llevar {malo}")
for nombre, esperado in {
    "default-src": ["'none'"], "script-src": ["'self'"], "object-src": ["'none'"],
    "base-uri": ["'none'"], "frame-ancestors": ["'none'"],
}.items():
    if csp.get(nombre) != esperado:
        errores.append(f"CSP: {nombre} debe ser {' '.join(esperado)}")

prohibido_html = {
    "<style>": re.compile(r"<style[\s>]", re.I),
    'style="…"': re.compile(r"<[^>]*\sstyle\s*=", re.I),
    "manejador on*=": re.compile(r"<[^>]*\son[a-z]+\s*=", re.I),
    "<script> en línea": re.compile(r"<script(?![^>]*\ssrc=)[^>]*>", re.I),
    "script de otro dominio": re.compile(r"<script[^>]*\ssrc=[\"']?(https?:)?//", re.I),
    "javascript:": re.compile(r"javascript:", re.I),
}
prohibido_js = re.compile(r"\.(innerHTML|outerHTML)\s*\+?=|insertAdjacentHTML\(|document\.write\(|\beval\(|new Function\(")
internas = {".claude", ".git", "node_modules", "docs", "marca", "supabase", "graphify-out"}
paginas = 0
for ruta in raiz.rglob("*"):
    if internas & set(ruta.relative_to(raiz).parts) or ruta.suffix not in (".html", ".js"):
        continue
    texto = ruta.read_text(encoding="utf-8")
    if ruta.suffix == ".html":
        paginas += 1
        for nombre, patron in prohibido_html.items():
            if patron.search(texto):
                errores.append(f"{ruta.relative_to(raiz)}: contiene {nombre}")
    elif prohibido_js.search(texto):
        errores.append(f"{ruta.relative_to(raiz)}: inserta HTML o ejecuta texto; use js/utilidades/dom.js")
if not paginas:
    errores.append("No se encontró ninguna página HTML: revise las rutas de este script.")

ignorados = (raiz / ".vercelignore").read_text(encoding="utf-8").split("\n")
for ruta in ("docs/", "supabase/", "*.md", ".claude/", ".github/", "marca/", ".env*"):
    if ruta not in ignorados:
        errores.append(f".vercelignore: falta {ruta}")

if errores:
    print("\n".join(errores))
    sys.exit(1)
print(f"Cabeceras, CSP, JavaScript y {paginas} páginas en orden.")
