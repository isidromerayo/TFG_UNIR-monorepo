# Proposal

## Why

El SAST está desalineado entre los cuatro repositorios: `codeql.yml` solo existe en angular, react y vue3 y únicamente analiza `javascript-typescript`, de modo que el backend —el único con código Java— no pasa CodeQL, aunque su propio `AGENTS.md` lo incluye en la lista de checks que deben estar verdes. Ningún repositorio analiza el lenguaje `actions`, así que los workflows del proyecto (con la regla de fijado a SHA y varios `run:` que interpolan contexto de GitHub) no tienen un escaneo dedicado de inyección de scripts ni de permisos. En paralelo, `github/codeql-action` convive a dos versiones dentro de cada frontend (`init`/`analyze` en 4.39.x y `upload-sarif` congelado en 4.39.5 en `security.yml`), y el bump de OSV Scanner a 2.8.0 abre PRs solo en los submódulos mientras la fuente de verdad (`OSV_VERSION` en `.security-tools.env` del monorepo) sigue en 2.7.1: en cuanto esas PRs se fusionan, `scripts/sca-audit.sh` falla en `main`.

## What Changes

- **CodeQL en backend**: nuevo `.github/workflows/codeql.yml` con matriz `java-kotlin` (JDK 21 + `./mvnw -B -DskipTests package`) y `actions`, disparado en `push`/`pull_request` a `main` y con el mismo `cron` semanal que los frontends.
- **Lenguaje `actions` en los cuatro repos**: se añade a la matriz de los `codeql.yml` de angular, react y vue3 (`build-mode: none`) y queda incluido en el workflow nuevo de backend.
- **Una sola versión de `github/codeql-action` por repositorio**: `upload-sarif` de `security.yml` en los tres frontends pasa al SHA de `v4.39.7`, el mismo que usan `init`/`analyze`.
- **Cierre coordinado del bump OSV Scanner 2.7.1 → 2.8.0**: fusionar las cuatro PRs Dependabot (backend #239, angular #364, react #350, vue3 #366) junto con un PR del monorepo que suba `OSV_VERSION` en `.security-tools.env` y actualice los punteros de submódulos, más la retirada de los literales `v2.7.1` en `scripts/security-check.sh` y en las tablas de `docs/security/cve-lite-*.md` de los tres frontends.
- **Guardas anti-drift**: `scripts/sca-audit.sh` comprueba además que cada repositorio tiene `codeql.yml` con los lenguajes esperados y que todas las referencias `github/codeql-action/*` de un mismo repo comparten SHA/versión.
- **Documentación**: sección SAST/CodeQL en `docs/security/` de los cuatro proyectos (lenguajes, modo de build, triaje) y actualización de `docs/security/sca-tooling.md` donde se cite OSV Scanner.
- Fuera de alcance: endurecer el set de consultas a `security-extended`/`security-and-quality` (se evaluará con la línea base estabilizada), runners autogestionados, código de aplicación y lógica de tests.

## Capabilities

### New Capabilities

- `security/sast-scanning`: cobertura CodeQL homogénea en los cuatro repositorios — lenguajes analizados, disparadores y schedule, fijado a SHA con versión única de la action, requisitos de compilación para Java y triaje documentado de los hallazgos.

### Modified Capabilities

- `security/sca-tooling`: la versión de OSV Scanner deja de poder divergir entre submódulos y monorepo; `OSV_VERSION` de `.security-tools.env` es la fuente única que el gate local y los workflows de los cuatro repositorios MUST respetar en la misma iteración.
- `ci/github-actions`: la equivalencia de acciones de seguridad ya no se limita a los tres frontends — las acciones compartidas de SAST/SCA (`codeql-action`, `osv-scanner-action`, `trivy-action`, `anchore/*`) MUST quedar a la misma versión fijada en los cuatro repositorios, sin dos versiones de una misma action dentro del mismo repo.

## Impact

- **Repositorios tocados**: backend (workflow nuevo), angular/react/vue3 (`codeql.yml`, `security.yml`, `scripts/security-check.sh`, `docs/security/`), monorepo (`.security-tools.env`, `scripts/sca-audit.sh`, punteros de submódulos, `openspec/`).
- **Checks nuevos en cada PR**: `Analyze (java-kotlin)` y `Analyze (actions)` en backend; `Analyze (actions)` en los tres frontends. Por la política del proyecto pasan a ser obligatorios antes de fusionar, incluido el triaje de sus hallazgos.
- **Coste de CI**: CodeQL para Java requiere compilar; el job de backend añade un build Maven sin tests a cada PR, además del escaneo semanal de `actions` en los cuatro repos.
- **Dependencias de ejecución**: las PRs abiertas de los grupos `actions-minors` y `actions-majors` (Sonar) deben fusionarse antes o dentro de este change; fusionarlas sin tocar `.security-tools.env` deja `scripts/sca-audit.sh` en rojo en `main`.
- **Riesgo de ruido**: los hallazgos de `actions` pueden solaparse con reglas ya cubiertas por SonarCloud; el triaje se registra con motivo y alcance, sin desactivar patrones de forma global.
