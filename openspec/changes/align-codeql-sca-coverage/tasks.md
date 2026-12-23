# Tasks

## 1. Cerrar el bloque OSV Scanner 2.8.0

- [ ] 1.1 Abrir rama en el monorepo desde `main` y subir `OSV_VERSION=2.8.0` en `.security-tools.env`, y verificar con `grep '^OSV_VERSION' .security-tools.env` que el valor es 2.8.0
- [ ] 1.2 Fusionar el grupo `actions-majors` de Sonar (angular #365, react #351, vue3 #367) tras `gh pr checks <n> --repo isidromerayo/<repo>` sin fallos ni pendientes
- [ ] 1.3 Añadir a las cuatro PRs `actions-minors` (backend #239, angular #364, react #350, vue3 #366) la actualización de la URL de instalación de `scripts/security-check.sh` a v2.8.0, y verificar que `grep -rn "v2.7.1" <repo>/scripts/security-check.sh` no devuelve nada
- [ ] 1.4 Fusionar las cuatro PRs `actions-minors` y verificar con `gh pr view <n> --json state` que las cuatro figuran `MERGED`
- [ ] 1.5 Fusionar el PR del monorepo con `OSV_VERSION` y los punteros de submódulo actualizados, y verificar que `./scripts/sca-audit.sh` imprime `Trivy 0.77.0 y OSV 2.8.0 fijados en dockerfile y workflows` para los cuatro módulos

## 2. CodeQL en el backend

- [ ] 2.1 Crear `backend/.github/workflows/codeql.yml` con matriz `java-kotlin` (`build-mode: manual`, `actions/setup-java@d1374f8ac74474200d16ef8ecee22c7ae7a51880 # v6.3.0` JDK 21 + `./mvnw -B -DskipTests package`) y `actions` (`build-mode: none`), `init`/`analyze` en `536ab0cf61cdc964bbc218ac93b5274e7c297b2c # v4.39.7`, permisos `security-events: write` y el mismo `cron` que los frontends, y verificar que `grep -nE "uses: [^@]+@[0-9a-f]{40} #" backend/.github/workflows/codeql.yml` cubre todas las referencias
- [ ] 2.2 Abrir PR en backend y verificar que los checks `Analyze (java-kotlin)` y `Analyze (actions)` aparecen y terminan en verde
- [ ] 2.3 Volcar el inventario inicial de alertas de CodeQL (`gh api repos/isidromerayo/TFG_UNIR-backend/code-scanning/alerts`) con su herramienta y severidad, y verificar que queda registrado en la descripción de la PR
- [ ] 2.4 Corregir los hallazgos reales de `java-kotlin`/`actions` y documentar los dismissals con motivo en `backend/docs/security/sast-codeql.md`, y verificar que cada alerta cerrada tiene entrada o corrección asociada
- [ ] 2.5 Actualizar `backend/docs/security/sca-tooling.md` y `backend/AGENTS.md` con la cobertura CodeQL y la versión de OSV, y verificar que `grep -rn "2.7.1" backend/docs backend/AGENTS.md` no deja referencias vigentes

## 3. Lenguaje `actions` y SARIF alineado en los tres frontends

- [ ] 3.1 Añadir `- language: actions` con `build-mode: none` a la matriz de `codeql.yml` en angular, react y vue3, y verificar que cada PR muestra el check `Analyze (actions)` en verde
- [ ] 3.2 Fijar `github/codeql-action/upload-sarif` en `security.yml` de los tres frontends a `536ab0cf61cdc964bbc218ac93b5274e7c297b2c # v4.39.7`, y verificar que las tres referencias `codeql-action` del repo comparten SHA
- [ ] 3.3 Declarar `OSV_VERSION=2.8.0` en el `.security-tools.env` de cada frontend y hacer que `scripts/security-check.sh` construya la URL de instalación con esa variable, y verificar con `bash -n scripts/security-check.sh` y `grep OSV_VERSION .security-tools.env`
- [ ] 3.4 Actualizar las tablas de `docs/security/cve-lite-baseline.md` y `cve-lite-cli.md` que citan OSV Scanner 2.7.1, y verificar que `grep -rn "OSV Scanner 2.7.1" <repo>/docs` no devuelve nada
- [ ] 3.5 Triajear los hallazgos de `Analyze (actions)` de cada frontend (corregir o dismissal con motivo) y registrar la decisión en `docs/security/sast-codeql.md` del proyecto, y verificar que no quedan alertas `open` sin justificación

## 4. Guardas anti-drift en el monorepo

- [ ] 4.1 Añadir `check_sast_alignment()` a `scripts/sca-audit.sh` que exija `codeql.yml` con los lenguajes esperados por módulo y un único SHA de `github/codeql-action` por repo, y verificar que `./scripts/sca-audit.sh` falla cuando se simula un pin distinto y pasa con los repos reales
- [ ] 4.2 Extender la comprobación de OSV en `scripts/sca-audit.sh` para exigir que `OSV_VERSION` del submódulo coincida con el del monorepo, y verificar que el script señalaba el módulo con literales desactualizados
- [ ] 4.3 Crear `scripts/tests/sca-audit-sast.test.sh` con fixtures offline al estilo de `scripts/tests/cve-lite-scripts.test.sh` (sin red, `mktemp -d`), y verificar que ejecutado directamente devuelve `failed: 0`
- [ ] 4.4 Documentar las guardas en `docs/` del monorepo y en `AGENTS.md` (qué comprueba `sca-audit.sh` tras este change), y verificar que las rutas y comandos citados existen tal cual

## 5. Verificación de integración

- [ ] 5.1 Ejecutar `./scripts/sca-audit.sh`, `./scripts/cve-lite-audit.sh` y `./scripts/check-accepted-advisories.sh` desde el monorepo y verificar que los tres terminan con código 0
- [ ] 5.2 Comprobar el inventario final cruzado: los cuatro repos con `codeql.yml`, lenguajes esperados, OSV 2.8.0 fijado y una sola versión de `github/codeql-action` por repo, y verificar que ningún repositorio aparece en el listado de deriva del script
- [ ] 5.3 Confirmar que todas las PRs implicadas (backend, angular, react, vue3, monorepo) tienen todos sus checks verdes, incluidos `Analyze (actions)` y `Analyze (java-kotlin)`, y verificar con `gh pr checks <n>` antes de fusionar

## Workflow follow-up

- Fusionar el PR de este change en el monorepo con los punteros de submódulo al día.
- Sincronizar los specs (`security/sast-scanning` nuevo; `security/sca-tooling` y `ci/github-actions` modificados) durante el archivado del change.
- Abrir un change posterior para evaluar `security-extended`/`security-and-quality` sobre la línea base ya conocida.
