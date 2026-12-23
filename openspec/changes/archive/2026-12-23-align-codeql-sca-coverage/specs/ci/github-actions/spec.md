# Spec Delta

## ADDED Requirements

### Requirement: Versiones compartidas de las acciones de seguridad en los cuatro repositorios
Las acciones de seguridad usadas por más de un repositorio (`github/codeql-action`, `google/osv-scanner-action`, `aquasecurity/trivy-action`, `anchore/sbom-action` y `anchore/scan-action`) MUST fijarse al mismo SHA y versión etiquetada en backend, angular, react y vue3, incluyendo todas sus subacciones dentro de un mismo repositorio.

#### Scenario: Acción compartida a dos versiones entre repositorios
- **WHEN** se listan las referencias de una acción compartida en los cuatro repositorios y aparece más de una versión
- **THEN** la auditoría de alineación falla y lista el repositorio y el fichero que se quedó atrás

#### Scenario: Subacciones de una misma acción
- **WHEN** un repositorio usa `init`/`analyze` de `github/codeql-action` en `codeql.yml` y `upload-sarif` en `security.yml`
- **THEN** las tres referencias apuntan al mismo SHA con el mismo comentario de versión

#### Scenario: Renovación de una acción compartida
- **WHEN** Dependabot abre PR de bump para una acción compartida en los repositorios que la usan
- **THEN** los PRs se fusionan en la misma iteración y ningún repositorio queda con la versión anterior tras el cierre del bloque
