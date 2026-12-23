# Design

## Context

Estado verificado en las ramas actuales (2026-12-23):

| Herramienta | backend | angular / react / vue3 | monorepo |
|---|---|---|---|
| CodeQL | sin `codeql.yml` | `codeql.yml` con matriz `javascript-typescript` / `build-mode: none`, `cron: '24 23 * * 3'` | — |
| `github/codeql-action` | — | `init`+`analyze` 4.39.6 (PRs abiertos → 4.39.7) · `upload-sarif` **4.39.5** (`security.yml:388`, vue3 `:386`) | — |
| OSV Scanner | `sca.yml:171` `# v2.7.1` (PR #239 → 2.8.0) | `security.yml:158` `# v2.7.1` (PRs #364/#350/#366 → 2.8.0) | `.security-tools.env`: `OSV_VERSION=2.7.1` |
| Pista local OSV | sin literal de versión | `scripts/security-check.sh` descarga `.../v2.7.1/osv-scanner_linux_amd64` | — |
| Trivy | `trivy-action` v0.36.0, `version: v0.77.0` | idéntico | `.security-tools.env` + `trivy.dockerfile` 0.77.0@digest |
| Syft / Grype | 1.57.2 / 0.122.1 | 1.57.2 / 0.122.1 | `sca-audit.sh` los valida |

Restricciones del proyecto: acciones de terceros siempre fijadas a SHA de 40 caracteres (`openspec/specs/ci/github-actions`); ningún merge con checks en rojo o pendiente, incluidos los no requeridos (`AGENTS.md` de los cinco repos); `.security-tools.env` del monorepo es la fuente única de Trivy/OSV/CVE Lite y debe coincidir con los cuatro repos; PRs de Dependabot no reciben secretos, de ahí las guardas `if: env.X != ''`.

## Goals / Non-Goals

**Goals:**

- Los cuatro repositorios ejecutan CodeQL con cobertura del lenguaje propio de cada uno (Java en backend) y del lenguaje `actions`.
- Una sola versión de `github/codeql-action` por repositorio, fijada a SHA.
- El bump OSV 2.7.1 → 2.8.0 queda cerrado sin dejar `sca-audit.sh` en rojo ni literales viejos en scripts y docs.
- La deriva se detecta de forma automática, no por revisión manual.

**Non-Goals:**

- Cambiar el set de consultas de CodeQL (se queda `default` en esta iteración).
- Añadir actionlint/zizmor o reescribir los workflows de Sonar/Snyk/Aikido.
- Modificar código de aplicación, gates de Grype/Trivy o la política de branches.

## Decisions

### D1. Advanced setup versionado, no *default setup*
`github` reporta para backend `code-scanning/default-setup: not-configured`, así que se podría activar CodeQL desde Settings sin ficheros. Se descarta: el *default setup* no permite fijar SHA (política anti-supply-chain del repo), no deja igualar el `cron` entre repos ni fijar la matriz, y sus checks desaparecen del diff revisable. Se usa `.github/workflows/codeql.yml` en los cuatro repos, replicando el patrón ya aprobado en los frontends.

### D2. Backend: `build-mode: manual` con JDK 21
CodeQL para `java-kotlin` necesita clases compiladas. Los runners de GitHub no traen JDK 21 por defecto, y `autobuild` hereda el JDK del entorno → riesgo de fallo por `--release 21` o de extracción incompleta. Decisión: `actions/setup-java@d1374f8ac74474200d16ef8ecee22c7ae7a51880 # v6.3.0` (temurin 21) **antes** de `init`, y `build-mode: manual` con `./mvnw -B -DskipTests package`, que es el comando que ya usa `maven.yml`. Alternativa considerada: `autobuild`, descartada por opaca; se documenta como fallback si `manual` diera problemas de extracción.

### D3. Lenguaje `actions` en la matriz de los cuatro
Entrada `- language: actions` con `build-mode: none` y categoría `/language:actions`. Cubre inyección de scripts por interpolación de `github.event.*` en `run:`, acciones sin fijar y permisos amplios — hoy solo detectados colateralmente por SonarCloud (las 3 alertas históricas de backend son de esa herramienta, no de CodeQL). Alternativa: linters de YAML (`actionlint`, `zizmor`) — descartada para no añadir un motor más; se valorará aparte si el triaje de CodeQL `actions` resulta insuficiente para estilo.

### D4. Versión objetivo `v4.39.7` = SHA `536ab0cf61cdc964bbc218ac93b5274e7c297b2c`
Verificado contra la API de GitHub: la etiqueta `v4.39.7` de `github/codeql-action` se despega a ese commit, que es el mismo que usan `init`/`analyze` en las PRs `actions-minors` abiertas. Por tanto `upload-sarif` (`915412ff… # v4.39.5`) pasa a ese SHA en los tres `security.yml`, y `init`/`analyze` ya estarán en 4.39.7 tras fusionar #364/#350/#366. Orden: primero el bloque OSV, después el alineado SARIF en la misma PR que añade `actions`.

### D5. Suite de consultas `default`
Paridad con los frontends y con el *default query suite* que ya usaría el default setup. Endurecer a `security-extended`/`security-and-quality` queda para un change posterior, una vez conocida la carga de triaje de la línea base.

### D6. OSV 2.8.0 como bloque atómico
`scripts/sca-audit.sh` (líneas ~114-118) exige `osv-scanner-action.*# v${OSV_VERSION}` en cada submódulo, leyendo el valor del `.security-tools.env` del monorepo. Fusionar los cuatro PRs Dependabot sin subir `OSV_VERSION` deja `main` en rojo; y como `update-submodules.yml` commitea punteros de forma autónoma, la ventana de deriva es real. Plan: preparar el PR del monorepo (`.security-tools.env` + punteros) **antes** de fusionar el bloque y mergearlo inmediatamente después. La alternativa —cerrar los PRs de Dependabot y bump manual— se rechaza porque pierde el rastro automatizado y vuelve a generarse la semana siguiente.

### D7. OSV passa a tener fuente de verdad también por proyecto
Los tres frontends añaden `OSV_VERSION=2.8.0` a su `.security-tools.env` (que hoy solo declara `CVE_LITE_VERSION`) y `scripts/security-check.sh` construye la URL de instalación con esa variable en lugar del literal. `scripts/sca-audit.sh` comprueba que el valor del submódulo coincide con el del monorepo, igual que hace ya con `CVE_LITE_VERSION` en `scripts/cve-lite-audit.sh`. Alternativa: dejar el literal y acordarse en cada bump — es exactamente la deriva que se quiere eliminar.

### D8. Guardas en `scripts/sca-audit.sh` + test offline
Se añade `check_sast_alignment()` que valida por módulo: existencia de `codeql.yml`, lenguajes esperados (`java-kotlin`+`actions` en backend; `javascript-typescript`+`actions` en frontends) y que un único SHA cubre todas las referencias `github/codeql-action/*` del repo. Se extiende la comprobación de OSV para exigir también el `OSV_VERSION` del proyecto. Los testigos siguen el patrón de `scripts/tests/cve-lite-scripts.test.sh` (fixtures en `mktemp -d`, sin red): nuevo `scripts/tests/sca-audit-sast.test.sh`. Alternativa: script independiente `sast-audit.sh` — descartado para no duplicar el bucle de módulos ni su salida resumen.

### D9. Estructura de ramas y PRs
Una rama por repositorio, sin tocar `main` directamente:
- `backend`: `ci/codeql-sast` (workflow nuevo).
- `angular`/`react`/`vue3`: `ci/codeql-actions-alignment` (matriz `actions` + `upload-sarif` + `OSV_VERSION` en `.security-tools.env` + `security-check.sh` + docs).
- `monorepo`: `chore/align-codeql-sca-coverage` (este change, `.security-tools.env`, `sca-audit.sh`, test, punteros de submódulo).
Cada PR se revisa con todos los checks verdes, incluidos los nuevos `Analyze (actions)` y `Analyze (java-kotlin)`.

## Risks / Trade-offs

- [Primera corrida de CodeQL Java puede destapar varios hallazgos y alargar el triaje] → suite `default`, triaje en PRs siguientes por severidad, y dismissals con motivo registrados en `docs/security/`; el gate de merge exige checks verdes, no cero alertas.
- [El job Java añade un build Maven a cada PR de backend] → `-DskipTests` y caché de `~/.m2` reutilizando el patrón de `maven.yml`; si el coste molesta, se limita `pull_request` a los ficheros relevantes en una iteración posterior.
- [`actions` puede solaparse con lo que ya reporta SonarCloud (duplicidad de alertas)] → se asume como redundancia deseable entre herramientas; el triaje se hace en CodeQL y se enlaza la alerta equivalente de Sonar.
- [Dependabot volverá a separar el bump de OSV entre monorepo y submódulos] → la guarda D7/D8 falla en local y en CI, así que la deriva se detecta el mismo día.
- [Cambiar `OSV_VERSION` por proyecto introduce un nuevo punto de desalineación con el monorepo] → validado por `sca-audit.sh` y por su test offline.
- [Los punteros de submódulo pueden quedar apuntando a commits previos al merge del bloque] → `update-submodules.yml` los corregirá; el PR del monorepo se refresca justo antes de fusionar.

## Migration Plan

1. Fusionar el grupo `actions-majors` de Sonar (angular #365, react #351, vue3 #367): no interfiere con CodeQL y libera ruido.
2. Abrir el PR del monorepo con `OSV_VERSION=2.8.0` y, a continuación, fusionar el bloque OSV (backend #239, angular #364, react #350, vue3 #366) y después el PR del monorepo con punteros actualizados.
3. Ejecutar `./scripts/sca-audit.sh` y confirmar 4/4 alineados con OSV 2.8.0.
4. PR backend: nuevo `codeql.yml` (D2/D3); verificar `Analyze (java-kotlin)` y `Analyze (actions)` y volcar el inventario de alertas iniciales.
5. PRs de los tres frontends: matriz `actions` + `upload-sarif` a 4.39.7 + `OSV_VERSION` propio + scripts/docs (D3/D4/D7).
6. PR monorepo final: guardas de `sca-audit.sh`, test offline, spec/docs y punteros.
7. Rollback: revertir los PRs implicados. Quitar `codeql.yml` elimina los checks sin afectar a builds ni releases; el revert de `.security-tools.env` a 2.7.1 es suficiente si se revierten también los pines de workflow.
