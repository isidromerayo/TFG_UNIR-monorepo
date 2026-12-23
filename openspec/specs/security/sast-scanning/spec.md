# security/sast-scanning Specification

## Purpose

Define qué analiza CodeQL en cada repositorio del proyecto y con qué garantías, de modo que el SAST sea comparable entre backend y frontends y no dependa de que alguien recuerde activarlo.

## Requirements

### Requirement: CodeQL activo en los cuatro repositorios
Cada uno de los cuatro repositorios (backend, angular, react, vue3) MUST ejecutar CodeQL mediante un workflow propio disparado en `push` y `pull_request` sobre `main` y además de forma programada semanalmente con el mismo horario, sin que ningún repositorio se quede sin análisis SAST.

#### Scenario: Repositorio sin workflow CodeQL
- **WHEN** se listan los workflows de uno de los cuatro repositorios y no existe `codeql.yml`
- **THEN** la auditoría de alineación falla y señala ese repositorio como fuera de cobertura SAST

#### Scenario: Schedule común
- **WHEN** se comparan los disparadores `schedule` de los cuatro `codeql.yml`
- **THEN** los cuatro declaran la misma expresión cron semanal

### Requirement: Cobertura de Java en el backend
El repositorio backend MUST analizar `java-kotlin` con CodeQL, compilando el proyecto con el JDK del proyecto y sin ejecutar la batería de tests durante el análisis, para que el seguimiento de flujos de datos fuente-sumidero sea posible.

#### Scenario: Análisis del código Java
- **WHEN** se ejecuta el workflow CodeQL del backend en un PR
- **THEN** el job correspondiente prepara JDK 21, compila sin tests y produce el análisis de `java-kotlin` con su categoría de resultados

#### Scenario: Fallo de compilación del análisis
- **WHEN** la compilación usada por CodeQL falla
- **THEN** el job `Analyze` del backend queda en rojo y el PR no puede fusionarse según la política de checks verdes

### Requirement: Análisis del lenguaje `actions`
Los cuatro repositorios MUST incluir el lenguaje `actions` en su matriz de CodeQL, de forma que los ficheros de `.github/workflows` se analicen buscando interpolación de datos no confiables en `run:` y referencias de acciones no fijadas.

#### Scenario: Workflow con interpolación no segura
- **WHEN** un fichero de workflow interpola contexto de GitHub directamente dentro de un bloque `run:`
- **THEN** CodeQL lo reporta como alerta de code scanning en el repositorio correspondiente

#### Scenario: Análisis sin build
- **WHEN** CodeQL procesa la entrada `actions` de la matriz
- **THEN** no requiere compilación ni instalación de dependencias del proyecto

### Requirement: Fijado y versión única de CodeQL
Todas las referencias a `github/codeql-action` de un mismo repositorio (`init`, `analyze` y la subida de SARIF) MUST usar el SHA de 40 caracteres de una única versión etiquetada, con su comentario `# vX.Y.Z`.

#### Scenario: Dos versiones de la misma action en un repo
- **WHEN** un repositorio fija `upload-sarif` a una versión distinta de la de `init`/`analyze`
- **THEN** la auditoría de alineación falla indicando el par de versiones en conflicto

### Requirement: Evidencia en code scanning
Los resultados de CodeQL MUST publicarse en la pestaña *Code scanning* de cada repositorio, con una categoría por lenguaje analizado, y cada PR MUST mostrar los checks `Analyze (<lenguaje>)` correspondientes a su matriz.

#### Scenario: PR con análisis completo
- **WHEN** se abre un PR en un repositorio cuya matriz incluye dos lenguajes
- **THEN** el PR muestra dos checks `Analyze` y las alertas detectadas quedan asociadas a la revisión

### Requirement: Triaje documentado de los hallazgos
Todo hallazgo de CodeQL MUST resolverse corrigiendo el código o registrando el dismissal con motivo y alcance en la documentación de seguridad del proyecto; no se desactivan reglas ni lenguajes completos para ocultar hallazgos.

#### Scenario: Falso positivo aceptado
- **WHEN** un hallazgo se cierra como falso positivo
- **THEN** queda un dismissal con motivo en GitHub y una entrada en `docs/security/` que explique el alcance de la decisión

#### Scenario: Hallazgo real
- **WHEN** un hallazgo de `actions` o de Java es explotable en el contexto del proyecto
- **THEN** se corrige en la misma rama o se abre una incidencia de seguridad antes de fusionar
