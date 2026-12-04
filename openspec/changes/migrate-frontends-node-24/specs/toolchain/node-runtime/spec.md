# Spec Delta

## Purpose

Define la versión de Node soportada por los proyectos frontend y su declaración reproducible en local, CI y documentación, de forma que todos los repositorios compartan un único runtime.

## ADDED Requirements

### Requirement: Versión única de Node soportada
Los repositorios frontend (angular, react, vue3) y el monorepo MUST desarrollar, testear y construir con Node 24.23.0 (LTS Krypton) y MUST NOT requerir Node 22.

#### Scenario: Runtime de CI
- **WHEN** cualquier job de frontend de angular, react, vue3 o del monorepo configura Node
- **THEN** usa exactamente `24.23.0` y no `22.x`

#### Scenario: Runtime local
- **WHEN** una persona entra en la raíz de cualquiera de los cuatro repositorios y ejecuta `nvm use`
- **THEN** nvm selecciona Node `24.23.0`

### Requirement: Declaración reproducible de la versión
Cada repositorio frontend MUST incluir un `.nvmrc` con `24.23.0` y declarar `engines.node` con el rango `>=24.23.0 <25` en su `package.json`; la raíz del monorepo MUST incluir su propio `.nvmrc` con `24.23.0`.

#### Scenario: Fichero .nvmrc presente
- **WHEN** se busca `.nvmrc` en la raíz de angular, react, vue3 y del monorepo
- **THEN** los cuatro existen y contienen `24.23.0`

#### Scenario: Engines declarado
- **WHEN** se lee el campo `engines` de los `package.json` de angular, react y vue3
- **THEN** los tres declaran `node: ">=24.23.0 <25"`

### Requirement: Documentación alineada con el runtime
La documentación de cada repositorio (README, AGENTS, CONTRIBUTING y `AGENTS.md` raíz) MUST indicar Node 24.23.0 como versión soportada y MUST NOT presentar Node 22 como requisito vigente.

#### Scenario: Sin referencias obsoletas
- **WHEN** se buscan menciones a `Node 22` o `22.x` en la documentación vigente de los frontends y del monorepo
- **THEN** no queda ninguna referencia que indique Node 22 como versión de desarrollo o de CI

### Requirement: Tipos de Node alineados al runtime
Todo frontend que declare `@types/node` MUST fijarlo a la línea `^24.x`, coherente con el runtime soportado.

#### Scenario: Tipos en react y vue3
- **WHEN** se revisan las devDependencies de react y vue3
- **THEN** `@types/node` está en `^24.x` y no en `25.x` ni `26.x`

### Requirement: Actualización coordinada de la versión
Cuando se adopte un nuevo parche LTS de Node, la versión MUST actualizarse de forma coordinada en `.nvmrc`, `engines`, workflows y documentación de los cuatro repositorios en el mismo ciclo de cambio.

#### Scenario: Bump de parche LTS
- **WHEN** se adopta una nueva versión LTS
- **THEN** `.nvmrc`, `engines`, `node-version` de CI y documentación quedan en la misma versión en todos los repositorios
