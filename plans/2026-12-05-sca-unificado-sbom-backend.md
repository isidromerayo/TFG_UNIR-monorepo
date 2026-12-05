# Plan: Pipeline SCA unificado sobre el SBOM de Syft (backend)

**Creado:** 2026-12-05 · **Estado:** ✅ Ejecutado y verificado (2026-12-05) · **Ámbito:** `backend/.github/workflows` + `backend/scripts/security-check.sh`

> **Resultado:** backend [#218](https://github.com/isidromerayo/TFG_UNIR-backend/pull/218) fusionado (squash `2f398c1`). Checks del PR en verde (12/12) y runs post-merge en `main` verdes (`SCA (SBOM: Syft + Grype + OSV + Trivy)`, `Java CI with Maven`, `SonarQube`, `Notify Monorepo`).
> - Validación local con las versiones fijadas: SBOM de 113 componentes; OSV (`-L`), Trivy (`sbom`) y Grype limpios; `security-check.sh` exit 0 (incluye recheck de advisories).
> - Hallazgo durante la ejecución: `trivy fs --scanners secret` sin `--offline-scan` resuelve el `pom.xml` contra Central y da `429`/`FATAL`; se añadió `TRIVY_OFFLINE_SCAN` al paso de secretos y al script (detección de secretos verificada con un PAT sintético).
> - Regresión del gate duro (PR desechable #219 con Tomcat 11.0.24): `SBOM` verde y **Grype, OSV y Trivy en rojo** con hallazgos reales (OSV: 4 GHSAs; Trivy: CVE-2026-65182/65637). PR cerrado y rama borrada.
> - Nombres de checks finales: `SBOM (JAR)`, `Grype (SBOM)`, `OSV Scanner (SBOM)`, `Trivy (SBOM + secrets + config)`.
> - Un commit ajeno (`8626cb1`, plan de hardening) que se coló en la rama desde otra sesión se retiró con un commit normal, sin force-push.

> **Revisión:** GLM-5.3 Flash (2026-12-05) — correcciones incorporadas: cobertura de *secrets* de Trivy, pérdida de scopes `test`/`provided` declarada, formato de nombres OSV-SBOM, flag `-L`, guarda de `release` y `checkout` en jobs de solo artefacto.

## Contexto

El PR [backend#216](https://github.com/isidromerayo/TFG_UNIR-backend/pull/216) (`fix(security): pin pgjdbc 42.7.15 y registrar jaxb-core`) falló el check **OSV Scanner (pom.xml)** con `API query failed: Maven registry ... query status: 429` al resolver `spring-boot-starter-parent:4.1.3` desde `repo.maven.apache.org`. El re-run pasó limpio a la primera: fallo transitorio, no hallazgo de seguridad.

Causa estructural: `osv-scanner --lockfile=pom.xml` resuelve la cadena de padres/BOMs contra Maven Central **en cada corrida, ignorando `~/.m2`**. La petición de soportar la caché local ([osv-scanner#2918](https://github.com/google/osv-scanner/issues/2918)) se cerró como *not planned* (autocierre por inactividad; la propuesta de un contribuidor no llegó a implementarse) y Sonatype endureció los límites de Maven Central en mayo de 2026: con IPs compartidas de runners de GitHub, los 429 serán recurrentes.

Estado actual del SCA del backend:

| Herramienta | Workflow | Entrada | Depende de Maven Central |
|---|---|---|---|
| Syft → Grype | `sca.yml` (`SBOM + Grype (JAR)`) | SBOM CycloneDX del JAR | ✅ resuelto en #213 (`mvn package` + syft) |
| Trivy | `security-trivy.yml` (`Trivy filesystem scan`) | `fs .` (pom.xml) | ⚠️ mitigado con `dependency:go-offline` + `TRIVY_OFFLINE_SCAN` (#213) |
| OSV Scanner | `security-osv.yml` (`OSV Scanner (pom.xml)`) | `--lockfile=pom.xml` | ❌ sin mitigación → 429 recurrentes |
| OWASP dependency-check | `owasp-dependency-check-maven.yml` | NVD API | fuera de alcance (su fuente no es Central) |

## Objetivo

Un único artefacto (SBOM CycloneDX del JAR generado por syft) consumido por los tres scanners: Grype, osv-scanner y Trivy. Elimina toda resolución remota de Maven en los jobs de escaneo y unifica el inventario. El número de builds se mantiene en **1** (hoy solo `sca.yml` construye el JAR); una unificación "un SBOM por scanner" lo habría multiplicado a 3.

## Arquitectura propuesta (`backend/.github/workflows/sca.yml` único)

```
sbom ──┬── grype   (gate only-fixed + informe sin parche; como hoy)
       ├── osv     (osv-scanner -L sbom; gate duro)
       └── trivy   (trivy sbom; gate CRITICAL/HIGH + trivy fs secrets + trivy config)
published-images (cron 04:00, matriz spring-backend-tfg/postgres-tfg)  → sin cambios
release-sbom (event release)                                            → sin cambios
```

- **Job `sbom`**: checkout → `actions/setup-java` JDK 21 `cache: maven` → `./mvnw -B -q package -DskipTests` → `anchore/sbom-action@dfcb83b…` (`syft-version: v${{ env.SYFT_VERSION }}` desde `.sca-tools.env`) → `upload-artifact` `backend-sbom.cdx.json`.
- **Jobs `grype` / `osv` / `trivy`** con `needs: sbom`: `checkout` (necesario para `.grype.yaml`, `docs/security/accepted-advisories.md` y el script de recheck) + descarga del artefacto (`actions/download-artifact` fijada a SHA), gate propio, resumen jq en `$GITHUB_STEP_SUMMARY`, informe como artefacto y `check-accepted-advisories.sh`.
- Los cuatro jobs de escaneo llevan `if: github.event_name != 'release'` (igual que el `repository` actual) para no duplicar el trabajo de `release-sbom`.
- **Se eliminan** `security-osv.yml` y `security-trivy.yml`; sus cron diarios (02:00) pasan al workflow unificado.

### Detalle por herramienta

- **Grype** (`anchore/scan-action@11983a5…`, `v7.4.3`): sin cambios funcionales; sigue consumiendo `sbom:` y `.grype.yaml` (`only-fixed` como gate, informe completo de no-parcheados).
- **OSV**: `-L backend-sbom.cdx.json --format=json --output-file=osv-report.json` (`-L` en lugar de `--sbom`, que está deprecado en v2.7.1; se retira también `--output`, deprecado). Solo habla con `api.osv.dev` (matching). En modo SBOM la estructura JSON se mantiene (`.results[].packages[].package.{name,version}`) y `.package.name` pasa a ser `<group>:<artifact>` (p. ej. `org.apache.tomcat.embed:tomcat-embed-core`): el jq del resumen funciona sin cambios estructurales, solo cambian los literales mostrados.
- **Trivy** (`aquasecurity/trivy-action@ed142fd…`, binario `v0.77.0`): `scan-type: sbom` con el gate actual (`severity: CRITICAL,HIGH`, `ignore-unfixed: true`, `exit-code: 1`, `TRIVY_OFFLINE_SCAN: 'true'`). Desaparece el parche `dependency:go-offline` de #213 (no hay resolución de pom que mitigar).
  - **Paridad de *secrets***: hoy `trivy fs` corre con los scanners por defecto de Trivy, que son **`vuln` + `secret`** (misconfig está **desactivado por defecto**). El modo `sbom` solo cubre vulnerabilidades, así que hay que conservar el escaneo de secretos con un paso `trivy fs --scanners secret .` (sin DB de vulnerabilidades ni acceso a Maven). Informativo salvo que se decida elevarlo a gate.
  - **Cobertura nueva de misconfig**: `trivy config .` (Dockerfile, etc.), que hoy **no** se ejecuta. Decisión: **informativo** (sin `exit-code: 1`) en la primera iteración para no introducir rojos fuera del alcance del cambio.

### Paridad local (`backend/scripts/security-check.sh`)

- Build una sola vez (`./mvnw -B package -DskipTests`), syft → `sbom.cdx.json`, y los tres consumen ese archivo:
  - `osv-scanner scan source -L sbom.cdx.json`
  - `grype sbom:sbom.cdx.json --config .grype.yaml --only-fixed --fail-on high`
  - `trivy sbom --offline-scan --scanners vuln --severity CRITICAL,HIGH --ignore-unfixed sbom.cdx.json`
  - `trivy fs --scanners secret .` (informativo; hoy el script local lanza `--scanners vuln` y no escanea secretos, a diferencia de CI)
- La comprobación de versión local vs `.sca-tools.env` (SYFT 1.57.2 / GRYPE 0.122.1) se mantiene.

## Documentación

- `backend/AGENTS.md`: tabla de workflows y sección SCA (nuevo pipeline, nombres de checks, cron).
- `AGENTS.md` raíz del monorepo: donde se describen los workflows SCA por proyecto, reflejar el pipeline unificado y la eliminación de los workflows independientes.
- `.sca-tools.env` y `.grype.yaml` sin cambios.

## Verificación del PR

1. `workflow_dispatch` con caché Maven vacía y caliente: ningún log de los 3 jobs de escaneo toca `repo.maven.apache.org`.
2. **Regresión del gate duro**: rama desechable con `postgresql.version` → 42.7.14; osv, grype y trivy deben detectar CVE-2026-134841/134842 (con parche publicado → los tres fallan). Eliminar la rama después.
3. Comparar informe OSV lockfile-vs-SBOM en `main`: triar hallazgos nuevos que el pom no destapaba (el SBOM del JAR lista transitivas reales empaquetadas) y **confirmar que la desaparición de dependencias `test`/`provided` es la esperada** (ver trade-offs).
4. **Paridad de *secrets***: rama desechable con un token falso en un fichero versionable; el paso `trivy fs --scanners secret .` debe listarlo (y el resto de gates seguir verdes).
5. Confirmar que `published-images` (cron) y `release-sbom` siguen intactos, y que un evento `release` no dispara los jobs de escaneo.

## Trade-offs

- Si `mvn package` falla, los tres checks caen a la vez — aceptable: el build ya estaría rojo.
- Cambian los nombres de los checks (no hay ruleset que los requiera; PRs antiguos conservan los anteriores).
- El primer dispatch puede destapar hallazgos nuevos (superficie mayor del SBOM) y requerir triaje/registro como advisory aceptado.
- **Pérdida de cobertura `test`/`provided` (aceptada)**: el SBOM sale del JAR empaquetado y solo contiene dependencias *runtime*. Hoy OSV (`pom.xml`) y Trivy (`fs`) sí cubren JUnit, Mockito, H2, etc.; Grype ya no lo hacía. La unificación extiende ese hueco a los tres gates. Se **mantiene Syft** como fuente (decisión 2026-12-05): es el patrón ya establecido en `sca.yml` y `security-check.sh`, y `cyclonedx-maven-plugin:makeAggregateBom` (la alternativa que sí incluye todos los scopes, resolviendo offline desde `~/.m2`) añadiría una dependencia de build y podría incluir artefactos que no se despliegan, generando falsos positivos en el gate. Riesgo residual: un CVE con parche en una dependencia test-scope deja de bloquear CI en los PRs; solo lo detecta el barrido semanal de OWASP dependency-check (domingos 03:00, que sí analiza el árbol Maven completo), no el gate de PR.

## Ramas y PRs previstos

- Backend: `ci/sca-unified-sbom` → PR con Conventional Commits (`ci(security): unify SCA scans on the syft SBOM`), sin tocar `main` directo.
- Monorepo: actualización de `AGENTS.md` raíz en su propio PR (o dentro del mismo si no hay conflicto de submódulos).
