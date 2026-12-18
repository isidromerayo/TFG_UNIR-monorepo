# toolchain/node-runtime Specification

## Purpose

Define la versión de Node soportada por los proyectos frontend y su declaración reproducible en local, CI y documentación, de forma que todos los repositorios compartan un único runtime.

## Requirements

### Requirement: Versión única de Node soportada
Los repositorios frontend (angular, react, vue3) y el monorepo MUST desarrollar, testear y construir con Node 24.24.0 (LTS Krypton) y MUST NOT requerir Node 22.

#### Scenario: Runtime de CI
- **WHEN** cualquier job de frontend de angular, react, vue3 o del monorepo configura Node
- **THEN** usa exactamente `24.24.0` y no `22.x`

#### Scenario: Runtime local
- **WHEN** una persona entra en la raíz de cualquiera de los cuatro repositorios y ejecuta `nvm use`
- **THEN** nvm selecciona Node `24.24.0`

### Requirement: Declaración reproducible de la versión
Cada repositorio frontend MUST incluir un `.nvmrc` con `24.24.0` y declarar `engines.node` con el rango `>=24.23.0 <25` en su `package.json`; la raíz del monorepo MUST incluir su propio `.nvmrc` con `24.24.0`.

#### Scenario: Fichero .nvmrc presente
- **WHEN** se busca `.nvmrc` en la raíz de angular, react, vue3 y del monorepo
- **THEN** los cuatro existen y contienen `24.24.0`

#### Scenario: Engines declarado
- **WHEN** se lee el campo `engines` de los `package.json` de angular, react y vue3
- **THEN** los tres declaran `node: ">=24.23.0 <25"` (el rango sigue admitiendo el parche actual y posteriores de la misma major)

### Requirement: La migración de runtime no altera las dependencias
El cambio de runtime MUST limitarse a la declaración de la versión: MUST NOT modificar dependencias ni `pnpm-lock.yaml`, y MUST mantener intactos los `overrides` y `allowBuilds` que cada repositorio usa para su hardening de seguridad.

#### Scenario: Lockfile intacto
- **WHEN** se ejecuta `pnpm install --frozen-lockfile` tras los cambios en un frontend
- **THEN** la instalación tiene éxito y `git diff pnpm-lock.yaml` no muestra cambios

#### Scenario: Overrides preservados
- **WHEN** se comparan `pnpm-workspace.yaml` y el bloque `pnpm` del `package.json` antes y después del change
- **THEN** `overrides`, `allowBuilds` y `packageManager` (`pnpm@10.17.1`) quedan sin cambios

### Requirement: Documentación alineada con el runtime
La documentación de cada repositorio (README, AGENTS, CONTRIBUTING y guía raíz) MUST indicar Node 24.24.0 como versión soportada y MUST NOT presentar Node 22 como requisito vigente.

#### Scenario: Sin referencias obsoletas
- **WHEN** se buscan menciones a `Node 22` o `22.x` en la documentación vigente de los frontends y del monorepo
- **THEN** no queda ninguna referencia que indique Node 22 como versión de desarrollo o de CI

### Requirement: Actualización coordinada de la versión
Cuando se adopte un nuevo parche LTS de Node, la versión MUST actualizarse de forma coordinada en `.nvmrc`, `engines`, workflows y documentación de los cuatro repositorios en el mismo ciclo de cambio.

#### Scenario: Bump de parche LTS
- **WHEN** se adopta una nueva versión LTS
- **THEN** `.nvmrc`, `engines`, `node-version` de CI y documentación quedan en la misma versión en todos los repositorios
