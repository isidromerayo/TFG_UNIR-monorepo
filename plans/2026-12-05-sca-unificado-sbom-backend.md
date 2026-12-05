# Plan: Pipeline SCA unificado sobre el SBOM de Syft (backend)

**Creado:** 2026-12-05 · **Estado:** 📋 Pendiente de ejecución · **Ámbito:** `backend/.github/workflows` + `backend/scripts/security-check.sh`

## Contexto

El PR [backend#216](https://github.com/isidromerayo/TFG_UNIR-backend/pull/216) (`fix(security): pin pgjdbc 42.7.15 y registrar jaxb-core`) falló el check **OSV Scanner (pom.xml)** con `API query failed: Maven registry ... query status: 429` al resolver `spring-boot-starter-parent:4.1.3` desde `repo.maven.apache.org`. El re-run pasó limpio a la primera: fallo transitorio, no hallazgo de seguridad.

Causa estructural: `osv-scanner --lockfile=pom.xml` resuelve la cadena de padres/BOMs contra Maven Central **en cada corrida, ignorando `~/.m2`**. Upstream rechazó soportar la caché local ([osv-scanner#2918](https://github.com/google/osv-scanner/issues/2918), cerrado como *not planned*) y Sonatype endureció los límites de Maven Central en mayo de 2026: con IPs compartidas de runners de GitHub, los 429 serán recurrentes.

Estado actual del SCA del backend:

| Herramienta | Workflow | Entrada | Depende de Maven Central |
|---|---|---|---|
| Syft → Grype | `sca.yml` (`SBOM + Grype (JAR)`) | SBOM CycloneDX del JAR | ✅ resuelto en #213 (`mvn package` + syft) |
| Trivy | `security-trivy.yml` (`Trivy filesystem scan`) | `fs .` (pom.xml) | ⚠️ mitigado con `dependency:go-offline` + `TRIVY_OFFLINE_SCAN` (#213) |
| OSV Scanner | `security-osv.yml` (`OSV Scanner (pom.xml)`) | `--lockfile=pom.xml` | ❌ sin mitigación → 429 recurrentes |
| OWASP dependency-check | `owasp-dependency-check-maven.yml` | NVD API | fuera de alcance (su fuente no es Central) |

## Objetivo

Un único artefacto (SBOM CycloneDX del JAR generado por syft) consumido por los tres scanners: Grype, osv-scanner y Trivy. Elimina toda resolución remota de Maven en los jobs de escaneo, unifica el inventario y reduce builds (3 `mvn package` → 1).

## Arquitectura propuesta (`backend/.github/workflows/sca.yml` único)

```
sbom ──┬── grype   (gate only-fixed + informe sin parche; como hoy)
       ├── osv     (osv-scanner --sbom; gate duro)
       └── trivy   (trivy sbom; gate CRITICAL/HIGH + trivy config aparte)
published-images (cron 04:00, matriz spring-backend-tfg/postgres-tfg)  → sin cambios
release-sbom (event release)                                            → sin cambios
```

- **Job `sbom`**: checkout → `actions/setup-java` JDK 21 `cache: maven` → `./mvnw -B -q package -DskipTests` → `anchore/sbom-action@dfcb83b…` (`syft-version: v${{ env.SYFT_VERSION }}` desde `.sca-tools.env`) → `upload-artifact` `backend-sbom.cdx.json`.
- **Jobs `grype` / `osv` / `trivy`** con `needs: sbom`: descargan el artefacto (`actions/download-artifact` fijada a SHA), gate propio, resumen jq en `$GITHUB_STEP_SUMMARY`, informe como artefacto y `check-accepted-advisories.sh`.
- **Se eliminan** `security-osv.yml` y `security-trivy.yml`; sus cron diarios (02:00) pasan al workflow unificado.

### Detalle por herramienta

- **Grype** (`anchore/scan-action@11983a5…`, `v7.4.3`): sin cambios funcionales; sigue consumiendo `sbom:` y `.grype.yaml` (`only-fixed` como gate, informe completo de no-parcheados).
- **OSV**: `--sbom=backend-sbom.cdx.json --format=json --output-file=osv-report.json` (retira `--output`, deprecado). Solo habla con `api.osv.dev` (matching). Adaptar el jq del resumen a nombres en modo SBOM (`pkg:maven/<group>/<artifact>`).
- **Trivy** (`aquasecurity/trivy-action@ed142fd…`, binario `v0.77.0`): `scan-type: sbom` con el gate actual (`severity: CRITICAL,HIGH`, `ignore-unfixed: true`, `exit-code: 1`, `TRIVY_OFFLINE_SCAN: 'true'`). Desaparece el parche `dependency:go-offline` de #213 (no hay resolución de pom que mitigar).
  - **Cobertura de misconfig**: el `fs` actual también analiza misconfiguraciones (Dockerfile, etc.), inexistentes en modo `sbom`. Añadir un paso `trivy config .` (sin DB de vulns ni acceso a Maven).
  - **Decisión abierta**: ese `trivy config` ¿informativo (sin `exit-code: 1`) o gate duro? Propuesta: informativo en la primera iteración para no introducir rojos fuera del alcance del cambio.

### Paridad local (`backend/scripts/security-check.sh`)

- Build una sola vez (`./mvnw -B package -DskipTests`), syft → `sbom.cdx.json`, y los tres consumen ese archivo:
  - `osv-scanner scan source --sbom sbom.cdx.json`
  - `grype sbom:sbom.cdx.json --config .grype.yaml --only-fixed --fail-on high`
  - `trivy sbom --offline-scan --scanners vuln --severity CRITICAL,HIGH --ignore-unfixed sbom.cdx.json`
- La comprobación de versión local vs `.sca-tools.env` (SYFT 1.57.2 / GRYPE 0.122.1) se mantiene.

## Documentación

- `backend/AGENTS.md`: tabla de workflows y sección SCA (nuevo pipeline, nombres de checks, cron).
- `AGENTS.md` raíz del monorepo: donde se describen los workflows SCA por proyecto, reflejar el pipeline unificado y la eliminación de los workflows independientes.
- `.sca-tools.env` y `.grype.yaml` sin cambios.

## Verificación del PR

1. `workflow_dispatch` con caché Maven vacía y caliente: ningún log de los 3 jobs de escaneo toca `repo.maven.apache.org`.
2. **Regresión del gate duro**: rama desechable con `postgresql.version` → 42.7.14; osv, grype y trivy deben detectar CVE-2026-134841/134842 (con parche publicado → los tres fallan). Eliminar la rama después.
3. Comparar informe OSV lockfile-vs-SBOM en `main`: triar hallazgos nuevos que el pom no destapaba (el SBOM del JAR lista transitivas reales empaquetadas).
4. Confirmar que `published-images` (cron) y `release-sbom` siguen intactos.

## Trade-offs

- Si `mvn package` falla, los tres checks caen a la vez — aceptable: el build ya estaría rojo.
- Cambian los nombres de los checks (no hay ruleset que los requiera; PRs antiguos conservan los anteriores).
- El primer dispatch puede destapar hallazgos nuevos (superficie mayor del SBOM) y requerir triaje/registro como advisory aceptado.

## Ramas y PRs previstos

- Backend: `ci/sca-unified-sbom` → PR con Conventional Commits (`ci(security): unify SCA scans on the syft SBOM`), sin tocar `main` directo.
- Monorepo: actualización de `AGENTS.md` raíz en su propio PR (o dentro del mismo si no hay conflicto de submódulos).
