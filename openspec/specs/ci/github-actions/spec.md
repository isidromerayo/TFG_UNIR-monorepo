# ci/github-actions Specification

## Purpose

Define los requisitos de mantenimiento y seguridad del pipeline de CI/CD de GitHub Actions del monorepo: uso de versiones soportadas de acciones, fijado inmutable de contenedores y actualización automática continua.

## Requirements

### Requirement: Acciones de workflow en mayores soportadas
Toda referencia `uses:` a una acción de terceros en los workflows de cualquiera de los repositorios del proyecto MUST fijarse a un SHA de commit completo de 40 caracteres con un comentario `# vX.Y.Z` en la misma línea, y MUST corresponder a la versión mayor más reciente soportada de esa acción. MUST NOT usarse tags flotantes (p. ej. `@v4`) ni referencias a ramas. Cuando una acción no publique releases etiquetados, MUST documentarse la referencia usada con una anotación de origen (p. ej. `# master @ YYYY-MM-DD`).

#### Scenario: Auditoría de versiones de acciones
- **WHEN** se listan todas las referencias `uses:` de los workflows de los cinco repositorios
- **THEN** cada referencia es un SHA de 40 caracteres hexadecimales acompañado de un comentario de versión (`# vX.Y.Z`, o la anotación de origen para acciones sin releases etiquetados) y no queda ninguna referencia a tag flotante ni a rama

#### Scenario: Versión soportada al día
- **WHEN** se resuelve cada SHA a su etiqueta de versión
- **THEN** corresponde a la mayor más reciente publicada (p. ej. `actions/checkout` v7, `actions/setup-java` v6, `actions/setup-node` v7, `actions/upload-artifact` v7, `actions/download-artifact` v8, `pnpm/action-setup` v6, `actions/github-script` v9) en los cinco repositorios

#### Scenario: Runtime de las acciones actualizadas
- **WHEN** un workflow se ejecuta en runners gestionados por GitHub (`ubuntu-latest`)
- **THEN** los pasos de acciones se ejecutan sin advertencias de deprecación de runtime de Node ni errores de versión mínima de runner

### Requirement: Imágenes de contenedor fijadas de forma inmutable
Cualquier imagen de contenedor invocada por un workflow activo MUST fijarse a una versión concreta junto con su digest criptográfico (`imagen:<versión>@sha256:<digest>`) y MUST NOT usar la etiqueta `latest` ni otras etiquetas mutables. La referencia fijada MUST residir en un manifiesto que Dependabot pueda parsear (p. ej. un Dockerfile en `/.github/workflows`), de modo que pueda renovarse automáticamente.

#### Scenario: Escaneo Trivy con imagen fijada
- **WHEN** el job `security-analysis` de `ci-simple.yml` ejecuta el escaneo con Trivy
- **THEN** construye la imagen local desde `.github/workflows/trivy.dockerfile` (cuyo `FROM` lleva versión y digest SHA-256), la invoca para los mismos escaneos `fs` (backend, JAR, angular, react, vue3) y produce los mismos informes (TXT/HTML) que antes

#### Scenario: Ausencia de etiquetas mutables
- **WHEN** se buscan referencias a imágenes `:latest` (u otras etiquetas mutables) en los ficheros de `.github/workflows`
- **THEN** no existe ninguna coincidencia

### Requirement: Dependabot mantiene las dependencias del pipeline
Todo repositorio del proyecto que contenga workflows de GitHub Actions MUST declarar en su `.github/dependabot.yml` el ecosistema `github-actions`; el monorepo MUST cubrir además el ecosistema `docker` para los manifiestos de imagen fijados. Las actualizaciones MUST agruparse para limitar el número de PRs.

#### Scenario: Cobertura por repositorio
- **WHEN** se revisan los `dependabot.yml` de los cinco repositorios
- **THEN** cada uno declara `github-actions` con `directory: "/"` y el monorepo declara además `docker`

#### Scenario: Nueva versión mayor de una acción
- **WHEN** se publica una nueva versión de una acción usada por los workflows
- **THEN** Dependabot abre un PR agrupado que actualiza a la vez el SHA y el comentario `# vX.Y.Z`

#### Scenario: Actualización del digest de Trivy
- **WHEN** se publica una nueva versión de `aquasec/trivy` o cambia su digest
- **THEN** Dependabot abre un PR que actualiza la versión y el digest fijados en `.github/workflows/trivy.dockerfile`

### Requirement: Los bumps preservan el comportamiento de las pipelines
Las actualizaciones de versiones MUST mantener inalterados los jobs, pasos, artefactos y semántica de disparo de los workflows existentes; el pipeline MUST seguir funcionando tras los cambios.

#### Scenario: Ejecución verde tras los bumps
- **WHEN** se abre un PR con los cambios y se ejecutan `CI Simple - All Projects` y `Update Submodules`
- **THEN** ambos workflows completan con éxito, los informes de Trivy y las auditorías de pnpm se suben como artefactos, y `Update Submodules` sigue pudiendo commitear y pushear actualizaciones de submódulos

#### Scenario: Sin cambios de versión de pnpm
- **WHEN** los jobs de frontend ejecutan la instalación con `pnpm/action-setup` actualizado
- **THEN** se usa pnpm `10.34.9`, en coherencia con el campo `packageManager` de los `package.json` de cada frontend (la acción corre en la raíz del monorepo, que carece de `packageManager`, por lo que la versión se declara explícitamente en el workflow), y `pnpm install --frozen-lockfile` tiene éxito

### Requirement: Homogeneidad de runtime entre repositorios
Los workflows de todos los repositorios MUST usar runtimes consistentes: la compilación y el análisis del backend, incluido el job correspondiente del monorepo, MUST usar JDK 21; los frontends MUST usar Node 24.23.0 (LTS Krypton); y pnpm MUST ser `10.34.9`, declarado explícitamente o resuelto desde el campo `packageManager`.

#### Scenario: JDK del backend en el monorepo
- **WHEN** el workflow `ci-simple.yml` del monorepo prepara la compilación del backend
- **THEN** `actions/setup-java` configura `java-version: '21'`, igual que los workflows del repositorio backend

#### Scenario: Versión de Node en los frontends
- **WHEN** los jobs de angular, react y vue3 preparan Node con `actions/setup-node`
- **THEN** todos fijan `node-version: '24.23.0'` y no queda ninguna referencia a `22.x`

#### Scenario: Versión de pnpm en los frontends
- **WHEN** los jobs de angular, react y vue3 instalan dependencias
- **THEN** se usa pnpm `10.34.9` y `pnpm install --frozen-lockfile` tiene éxito

### Requirement: Equivalencia de CI entre los tres frontends
Los repositorios angular, react y vue3 MUST mantener workflows equivalentes en estructura y semántica, no solo el mismo conjunto de acciones: sus `node.js.yml` MUST exponer los mismos jobs (`lint` y `build`), sus `security.yml` MUST ser idénticos con un gate duro de vulnerabilidades de producción, su job de análisis estático MUST residir en `tests.yml` protegido por el secreto de Sonar, y sus `dependabot.yml` MUST compartir el mismo esquema de programación, etiquetas y mensajes de commit. Las diferencias se limitan a los comandos específicos de cada framework (`lint`/`build`/`test`/`type-check`) y a los grupos de dependencias por framework.

#### Scenario: Comparación de acciones entre frontends
- **WHEN** se comparan las referencias `uses:` de angular, react y vue3
- **THEN** toda acción presente en uno de los tres aparece en los otros dos con la misma versión, sin acciones desactualizadas o ausentes en un frontend respecto a los otros

#### Scenario: Workflow SCA presente en los tres frontends
- **WHEN** se listan los workflows de angular, react y vue3
- **THEN** los tres incluyen un workflow `sca` con las mismas acciones de Syft y Grype y las mismas versiones fijadas

#### Scenario: Mismos jobs en la CI principal
- **WHEN** se comparan los jobs de `node.js.yml` en angular, react y vue3
- **THEN** los tres declaran exactamente los jobs `lint` y `build`, y ninguno duplica pasos de test, Cypress o auditoría que ya residan en `tests.yml` o `security.yml`

#### Scenario: Job de análisis estático protegido por secreto
- **WHEN** se ejecuta el job de SonarQube en un pull request abierto por Dependabot (sin acceso a secretos)
- **THEN** el job vive en `tests.yml`, está guardado con `if: env.SONAR_TOKEN != ''` en los tres frontends y queda en estado `skipped` en lugar de `failure`

#### Scenario: Gate de seguridad de producción idéntico
- **WHEN** se comparan los `security.yml` de angular, react y vue3
- **THEN** los tres son idénticos, ejecutan `pnpm audit --prod` como gate duro (guiándose por el exit code para respetar `pnpm.auditConfig.ignoreCves`), toleran únicamente el paquete aceptado documentado en `SECURITY_AUDIT_ANALYSIS.md` y fallan ante cualquier otra vulnerabilidad de producción

#### Scenario: Esquema de Dependabot homogéneo
- **WHEN** se revisan los `dependabot.yml` de angular, react y vue3
- **THEN** los tres declaran para `npm` y `github-actions` una programación `weekly` (lunes 09:00 Europe/Madrid), límites equivalentes, `labels` y `commit-message`, y grupos `actions-minors`/`actions-majors` para las acciones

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
