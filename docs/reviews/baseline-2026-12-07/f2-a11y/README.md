# Gate F2 — a11y post-fases (2026-12-09)

Corrida `./scripts/a11y-audit.sh` tras F2 en las ramas locales `fix/ui-f2-*`.

| Proyecto | URLs | Passes | Errors | vs baseline F0 |
|---|---|---|---|---|
| angular | 8 | 8 | 0 | sin regresión |
| react | 8 | 8 | 0 | sin regresión |
| vue3 | 8 | 8 | 0 | sin regresión |

Nota: la primera corrida post-F2 detectó 16 hallazgos por proyecto (8 únicos × htmlcs+axe)
causados por la conversión del `h1` del logo a `span` — el texto perdía la regla vendida
`.header .logo h1` (contraste 1.05:1). Corregido en la capa propia de cada proyecto
(`.logo-text` hereda la regla); segunda corrida: 0 errores. El gate literal "menos issues
que el baseline" no admite mejora porque el baseline ya era 0 WCAG2AA por pa11y; el delta
real de F2 se mide con los greps y los tests de keyboard/roles (los hallazgos WIG P1 no
eran detectables por pa11y — ver informe §"Relación con pa11y").
