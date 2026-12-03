# Proposal

## Why

El SCA actual cubre bien las dependencias declaradas (`pnpm audit`, OSV Scanner, Trivy `fs` y
OWASP Dependency-Check) pero deja fuera **lo que realmente se publica**: las cinco imágenes Docker
(backend, angular, react, vue3 y `postgres-tfg`) no se escanean, no existe ningún SBOM y no se
revisan licencias. Un release puede publicar una imagen con CVEs de su sistema base sin que ninguna
herramienta lo detecte.

Syft y Grype (Anchore OSS) cubren exactamente esa superficie: Syft cataloga `pnpm-lock.yaml`, `pom.xml`
e imágenes, y Grype escanea tanto imágenes como SBOM. Incorporarlas cierra el hueco sin depender de
un servicio externo ni de credenciales.

## What Changes

- **Syft** genera un SBOM CycloneDX por repositorio y por imagen; se publica como artefacto de CI y
  como asset del GitHub Release.
- **Grype** escanea el SBOM y las imágenes construidas; gate duro en `CRITICAL,HIGH` fijables
  (`--only-fixed`), coherente con el gate actual de Trivy `fs` del backend.
- Nuevo workflow `sca.yml` en backend, angular, react y vue3, con las acciones oficiales
  `anchore/sbom-action` y `anchore/scan-action` fijadas a SHA de 40 caracteres.
- Escaneo de imagen en dos momentos: **antes del push** en `release.yml` (lo que se publica) y
  **cron diario** sobre las etiquetas ya publicadas (CVE nuevo en imagen vieja).
- Imágenes base fijadas a versión + digest en los cinco Dockerfiles y ecosistema `docker` añadido a
  los `dependabot.yml`, para que los hallazgos de Grype sobre el SO base sean remediables.
- Instalación y uso local documentados (`get.anchore.io/syft` y `get.anchore.io/grype`) y expuestos
  en los `scripts/security-check.sh` de cada proyecto.

**No incluye** (fuera de alcance): retirar Trivy, sustituir `pnpm audit`/OSV, firmar o atestar los
SBOM, ni publicar en Dependency-Track.

## Capabilities

### New Capabilities

- `security/sca-tooling`: generación de SBOM con Syft, escaneo de vulnerabilidades con Grype,
  cobertura de las imágenes publicadas, política de gates y registro de excepciones.

### Modified Capabilities

- `ci/github-actions`: el conjunto de workflows equivalentes entre los tres frontends pasa a incluir
  `sca`, de modo que la homogeneidad de CI cubra también el nuevo escaneo.

## Impact

- **Repos afectados**: `backend`, `angular`, `react`, `vue3` (workflow, Dependabot, Dockerfile) y
  `TFG_UNIR-monorepo` (script agregado y documentación).
- **Artefactos publicados**: las cinco imágenes Docker y un SBOM CycloneDX por release.
- **CI**: nuevos jobs con consumo adicional de minutos; el cron diario reutiliza la base de datos de
  Grype descargada en cada ejecución.
- **Sin cambios de runtime**: no se modifica código de aplicación, API ni esquema de datos.
- **Documentación**: `AGENTS.md`, `SECURITY_STATUS.md` y `docs/security/` de cada proyecto.
