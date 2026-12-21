# Skills de diseño y pruebas de terceros

Copiadas el 2026-12-21. Claude Code las carga solo al abrir este repositorio.

| Origen | Versión | Licencia | Qué trae |
| --- | --- | --- | --- |
| [emilkowalski/skills](https://github.com/emilkowalski/skills) | commit `82d613b20ae1ef6e8c1951232d8f8edabf784f95` | MIT (`LICENCIA-emilkowalski.txt`) | 23 skills de animación, interfaz y pulido visual. `/ask-emil` indica cuál usar |
| [Leonxlnx/taste-skill](https://github.com/Leonxlnx/taste-skill) | 2.6.0, paquete compacto oficial | MIT (`design-taste-frontend/LICENSE`) | `design-taste-frontend`: dirección de diseño web y revisión en navegador |
| [microsoft/playwright-cli](https://github.com/microsoft/playwright-cli) | commit `e21cc1fbaaff0f57dedc4e1a07f174978f729403` | Apache-2.0 (`playwright-cli/LICENSE`) | `playwright-cli`: manejar un navegador y probar páginas |
| [figma/mcp-server-guide](https://github.com/figma/mcp-server-guide) | la que publique el marketplace oficial | [Términos de Figma](https://www.figma.com/legal/developer-terms/) | Plugin `figma`: servidor MCP y skills. No se copia: se activa en `.claude/settings.json` |

## Requisitos

- **Playwright:** la skill usa el comando `playwright-cli`. Se instala una vez por computadora con `npm install -g @playwright/cli@latest`.
- **Taste Skill:** Node 22 o superior y Chrome, Edge o Chromium.
- **Figma:** cada persona inicia sesión con su cuenta desde `/plugin` en Claude Code. En claude.ai se conecta el conector de Figma.

## Notas

- De Taste Skill se usa el paquete compacto (2 MB) y no el repositorio completo (122 MB). El compacto no incluye el hook `Stop` que ejecuta un script al terminar cada respuesta.
- Las guías de diseño de este proyecto mandan sobre lo que sugieran estas skills.
- Para actualizar, volver a copiar desde el origen y revisar el diff.
