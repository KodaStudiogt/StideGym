# Origen de las skills de ingeniería, marketing, SEO y navegador

Copias agregadas el 30 de diciembre de 2026 para Claude Code. Están copiadas aquí, y no como plugins, porque las sesiones en la nube no cargan los marketplaces que declara un repositorio.

| Fuente | Versión | Licencia | Skills |
| --- | --- | --- | --- |
| [mattpocock/skills](https://github.com/mattpocock/skills) | 1.3.2 (`558baad`) | MIT, `LICENCIA-mattpocock.txt` | `ask-matt`, `codebase-design`, `diagnosing-bugs`, `domain-modeling`, `grill-me`, `grill-with-docs`, `grilling`, `handoff`, `implement`, `implement-spec`, `improve-codebase-architecture`, `matt-code-review`, `matt-prototype`, `pr`, `research`, `retro`, `setup-matt-pocock-skills`, `tdd`, `teach`, `to-questionnaire`, `to-spec`, `to-tickets`, `triage`, `wait-what`, `wayfinder`, `wizard`, `writing-for-agents` |
| [coreyhaines31/marketingskills](https://github.com/coreyhaines31/marketingskills) | 2.14.66 (`47035bb`) | MIT, `LICENCIA-coreyhaines31.txt` | `ab-testing`, `ad-creative`, `ads`, `ai-seo`, `analytics`, `aso`, `attribution`, `churn-prevention`, `co-marketing`, `cold-email`, `community-marketing`, `competitor-profiling`, `competitors`, `content-strategy`, `conversion-tracking`, `copy-editing`, `copywriting`, `cro`, `customer-research`, `directory-submissions`, `emails`, `events`, `free-tools`, `image`, `influencer-marketing`, `launch`, `lead-magnets`, `link-building`, `marketing-council`, `marketing-ideas`, `marketing-loops`, `marketing-plan`, `marketing-psychology`, `offers`, `onboarding`, `paywalls`, `popups`, `pricing`, `product-marketing`, `programmatic-seo`, `prospecting`, `public-relations`, `referrals`, `reverse-engineer-marketing`, `revops`, `sales-enablement`, `schema`, `seo-audit`, `signup`, `site-architecture`, `sms`, `social`, `video` |
| [vercel-labs/agent-skills](https://github.com/vercel-labs/agent-skills) | `18e8440` | MIT según su README (no trae archivo de licencia) | `composition-patterns`, `deploy-to-vercel`, `react-best-practices`, `react-native-skills`, `react-view-transitions`, `vercel-cli-with-tokens`, `vercel-optimize`, `web-design-guidelines`, `writing-guidelines` |
| [vercel-labs/agent-browser](https://github.com/vercel-labs/agent-browser) | `e8d8cd2` | Apache-2.0, `LICENCIA-agent-browser.txt` | `agent-browser` |
| [anti-ui-slop](https://buildwithclaude.com/skill/anti-ui-slop) (davepoon/buildwithclaude) | `4dd07b0` | MIT, `LICENCIA-buildwithclaude.txt` | `anti-ui-slop` |

[SNLabat/SEO-GEO-AEO-Skill](https://github.com/SNLabat/SEO-GEO-AEO-Skill) no se copió: no publica licencia y este repositorio es público. `seo-audit` y `ai-seo` cubren un trabajo parecido.

## Cambios respecto al original

- `prototype` y `code-review` de Matt Pocock se llaman aquí `matt-prototype` y `matt-code-review`, para no chocar con la `prototype` de Emil Kowalski ni con el `/code-review` de Claude Code. Las skills que las mencionan apuntan al nombre nuevo.
- `deploy-to-vercel` solo se activa si una persona escribe `/deploy-to-vercel`, porque puede publicar el sitio en una dirección temporal pública sin iniciar sesión.
- `agent-browser` lleva una nota para usar el Chromium que ya trae la nube.
- Se quitaron las evaluaciones (`evals/`) y los archivos para otros agentes. Los enlaces a `tools/` de marketing apuntan a GitHub.

## Qué necesitan

- `agent-browser`: el programa del mismo nombre (`npm i -g agent-browser@0.45.1`).
- `writing-guidelines`: descarga sus reglas de GitHub cada vez que se usa.
- `vercel-optimize` y `vercel-cli-with-tokens`: una cuenta de Vercel. Las claves nunca se guardan en el repositorio.

Las reglas de `AGENTS.md`, `CLAUDE.md` y la guía de diseño de cada proyecto mandan sobre cualquier skill.
