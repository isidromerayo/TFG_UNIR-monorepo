# Baseline de suites — 2026-12-08

Corrida local del 2026-12-08 sobre `main` de cada submódulo (sin cambios de este plan), Node 24.x / pnpm, backend podman-pod en :8080 (no requerido por las suites, pero entorno idéntico a la corrida a11y).

| Proyecto | Comando | Framework | Resultado |
|---|---|---|---|
| angular | `pnpm run test-headless` | Karma + Chrome Headless 136 | **217/217 SUCCESS** (exit 0) |
| react | `pnpm test-headless` | Jest | **173 tests / 27 suites passed** (exit 0) |
| vue3 | `pnpm test-headless` | Vitest | **121 tests / 23 ficheros passed** (exit 0) |

Regla de no-regresión (F1–F5): estas cifras como suelo; cada fase añade pruebas nuevas y el total debe mantenerse verde (los gates de cobertura por fase se comprueban con `pnpm run test-headless-cc` / equivalentes y el check Sonar del PR).
