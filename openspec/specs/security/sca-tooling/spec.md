# security/sca-tooling Specification

## Purpose

Generar SBOM reproducibles con Syft y detectar vulnerabilidades con Grype en repositorios e imágenes publicadas, con gates y excepciones auditables.

## Requirements

### Requirement: SBOM CycloneDX por repositorio
Cada repositorio MUST generar con Syft un SBOM en formato CycloneDX JSON que incluya las dependencias directas y transitivas resueltas desde sus manifiestos y lockfiles, y MUST publicarlo como artefacto de CI y como asset del GitHub Release correspondiente.

#### Scenario: SBOM de un frontend
- **WHEN** se ejecuta el workflow `sca` en angular, react o vue3
- **THEN** el SBOM generado contiene los paquetes declarados en `pnpm-lock.yaml` con su nombre y versión

#### Scenario: SBOM del backend
- **WHEN** se ejecuta el workflow `sca` en el repositorio backend
- **THEN** el SBOM contiene las dependencias Maven transitivas resueltas desde `pom.xml`

#### Scenario: SBOM adjunto al release
- **WHEN** se publica un GitHub Release
- **THEN** el SBOM CycloneDX de ese repositorio figura como asset del release

### Requirement: Escaneo de las imágenes publicadas
Syft MUST generar un SBOM para cada una de las cinco imágenes Docker publicadas (backend, angular, react, vue3 y postgres-tfg) y Grype MUST escanear esa imagen o su SBOM, tanto antes del push como en una ejecución programada sobre las etiquetas ya publicadas.

#### Scenario: Gate antes del push
- **WHEN** un `release.yml` construye una imagen y aún no la ha publicado
- **THEN** Grype escanea esa imagen y el push se aborta si hay vulnerabilidades `CRITICAL` o `HIGH` con parche disponible

#### Scenario: Vigilancia de imágenes ya publicadas
- **WHEN** se ejecuta el escaneo programado diario
- **THEN** Grype escanea las etiquetas ya publicadas y reporta las vulnerabilidades aparecidas después del release

### Requirement: Gate de vulnerabilidades
Grype MUST hacer fallar el job cuando detecte una vulnerabilidad `CRITICAL` o `HIGH` con versión parcheada disponible en cualquiera de los objetivos escaneados. Las vulnerabilidades sin parche MUST NOT hacer fallar el job y MUST quedar registradas como excepción.

#### Scenario: Vulnerabilidad con parche
- **WHEN** Grype detecta una vulnerabilidad `HIGH` con `fixedVersion` disponible
- **THEN** el job termina con error y el informe identifica el paquete y la versión a la que actualizar

#### Scenario: Vulnerabilidad sin parche
- **WHEN** Grype detecta una vulnerabilidad `CRITICAL` o `HIGH` sin versión parcheada
- **THEN** el job no falla, la vulnerabilidad aparece como aviso en el resumen del step y queda sujeta al registro de excepciones

### Requirement: Excepciones auditables
Toda excepción a un hallazgo de Grype MUST declararse en un fichero de configuración versionado del proyecto y MUST registrarse en `docs/security/accepted-advisories.md` con su motivo y alcance. La revisión MUST fallar en cuanto exista una versión parcheada publicada.

#### Scenario: Excepción todavía vigente
- **WHEN** una vulnerabilidad registrada sigue sin parche upstream
- **THEN** el escaneo la ignora y la revisión de advisories aceptados termina con éxito

#### Scenario: Parche publicado para una excepción
- **WHEN** OSV o Grype publican una versión parcheada de un paquete registrado como excepción
- **THEN** la revisión de advisories aceptados falla y obliga a actualizar la dependencia y retirar la excepción

### Requirement: Herramientas fijadas y reproducibles
Las acciones `anchore/sbom-action` y `anchore/scan-action` MUST fijarse a un SHA de commit completo de 40 caracteres con su comentario de versión. La versión de las CLI Syft y Grype usada en local MUST coincidir con la de CI, y la base de datos de Grype MUST actualizarse en cada ejecución.

#### Scenario: Auditoría de las acciones SCA
- **WHEN** se revisan las referencias `uses:` de los workflows `sca`
- **THEN** `anchore/sbom-action` y `anchore/scan-action` aparecen fijadas a un SHA de 40 caracteres con comentario `# vX.Y.Z` y no a un tag flotante

#### Scenario: Reproducción local
- **WHEN** se ejecuta el script de seguridad local de un proyecto
- **THEN** usa las mismas versiones de Syft y Grype que CI y produce un veredicto equivalente sobre el mismo commit

### Requirement: Cobertura homogénea de SCA
Los repositorios backend, angular, react y vue3 MUST ejecutar Syft y Grype, y los tres frontends MUST usar el mismo workflow `sca` con las mismas acciones y versiones alineadas.

#### Scenario: Comparación entre frontends
- **WHEN** se comparan los workflows `sca` de angular, react y vue3
- **THEN** los tres declaran los mismos pasos, acciones y versiones, y el backend ejecuta el equivalente para Maven e imagen

### Requirement: Imágenes base remediables
Las imágenes base de los cinco Dockerfiles MUST fijarse a versión y digest, y cada repositorio que publique imágenes MUST declarar el ecosistema `docker` en su `.github/dependabot.yml`.

#### Scenario: Actualización automática de una imagen base
- **WHEN** se publica una nueva versión o digest de una imagen base usada por un Dockerfile
- **THEN** Dependabot abre un PR que actualiza la referencia fijada

#### Scenario: Ausencia de etiquetas mutables en Dockerfiles
- **WHEN** se revisan las directivas `FROM` de los cinco Dockerfiles
- **THEN** todas llevan versión y digest, y ninguna usa `latest` ni otra etiqueta mutable

### Requirement: Fuente única de la versión de OSV Scanner
La versión de OSV Scanner MUST declararse una sola vez en `OSV_VERSION` del `.security-tools.env` del monorepo, y los workflows de los cuatro repositorios, las pistas de instalación de sus scripts locales y su documentación de seguridad MUST reflejar esa misma versión en la misma iteración en que cambia.

#### Scenario: Bump sin actualizar la fuente de verdad
- **WHEN** los workflows de los repositorios fijan `osv-scanner-action` a una versión distinta de `OSV_VERSION`
- **THEN** `scripts/sca-audit.sh` falla indicando el pin del workflow y la versión declarada en `.security-tools.env`

#### Scenario: Bump coordinado
- **WHEN** se publica una nueva versión de OSV Scanner y se actualizan a la vez `OSV_VERSION`, los pines de los cuatro repositorios, las pistas de `scripts/security-check.sh` y las tablas de `docs/security/`
- **THEN** `scripts/sca-audit.sh` reporta alineación para los cuatro módulos y la corrida local usa la misma versión que CI

#### Scenario: Versión obsoleta en material de apoyo
- **WHEN** un script o documento del proyecto sigue citando una versión de OSV Scanner distinta de `OSV_VERSION`
- **THEN** la revisión de la iteración lo señala como deriva pendiente y se corrige antes de cerrar el bump

### Requirement: Los bumps de Dependabot no dejan el gate en rojo
Un bump de una herramienta de seguridad gestionada por Dependabot MUST fusionarse junto con el cambio del monorepo que actualice su fuente de verdad y los punteros de submódulo correspondientes.

#### Scenario: PRs de submódulo fusionadas primero
- **WHEN** se fusionan las PRs Dependabot de los repositorios sin el PR del monorepo
- **THEN** la siguiente corrida de `scripts/sca-audit.sh` en `main` falla y el cambio se considera incompleto

#### Scenario: Bloque completo fusionado
- **WHEN** se fusionan las PRs de los repositorios y el PR del monorepo con `OSV_VERSION` y punteros actualizados
- **THEN** `main` queda con el gate de SCA en verde y las cuatro revisiones de módulo informativas
