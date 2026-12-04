# toolchain/pnpm Specification

## Purpose

Define la versión de pnpm soportada por los proyectos frontend y su declaración reproducible en local, CI y documentación, de forma que todos los repositorios usen el mismo gestor de paquetes.

## Requirements

### Requirement: Versión única de pnpm soportada
Los repositorios frontend (angular, react, vue3) y el CI del monorepo MUST instalar dependencias con pnpm `10.34.9` y MUST NOT usar pnpm `10.17.1`.

#### Scenario: Runtime local de pnpm
- **WHEN** una persona ejecuta `pnpm -v` con Node 24.23.0 en cualquiera de los cuatro repositorios
- **THEN** la salida es `10.34.9`

#### Scenario: Runtime de CI de pnpm
- **WHEN** cualquier job de frontend de angular, react, vue3 o del monorepo configura `pnpm/action-setup`
- **THEN** declara `version: 10.34.9` y no `10.17.1`

### Requirement: Declaración reproducible de la versión de pnpm
El campo `packageManager` de los `package.json` de angular, react y vue3 MUST fijar `pnpm@10.34.9` exacto, y cada paso `pnpm/action-setup` MUST declarar la misma versión.

#### Scenario: packageManager exacto
- **WHEN** se lee el campo `packageManager` de los tres `package.json`
- **THEN** los tres declaran `pnpm@10.34.9`

#### Scenario: Coincidencia entre manifiesto y CI
- **WHEN** se comparan las versiones de `packageManager` y de `pnpm/action-setup` de un frontend
- **THEN** ambas son `10.34.9`

### Requirement: El bump de pnpm no altera las dependencias
El cambio MUST limitarse a la versión de pnpm: MUST NOT modificar versiones de dependencias ni `pnpm-lock.yaml`, y MUST preservar `overrides`, `onlyBuiltDependencies` y `allowBuilds`.

#### Scenario: Lockfile intacto
- **WHEN** se ejecuta `pnpm install --frozen-lockfile` tras los cambios en un frontend
- **THEN** la instalación tiene éxito y `git diff pnpm-lock.yaml` no muestra cambios

#### Scenario: Overrides preservados
- **WHEN** se comparan `pnpm-workspace.yaml` y el bloque `pnpm` del `package.json` antes y después del change
- **THEN** `overrides`, `onlyBuiltDependencies` y `allowBuilds` quedan sin cambios

### Requirement: Documentación alineada con pnpm
La documentación de cada repositorio (README, AGENTS, CONTRIBUTING y guía raíz) MUST indicar pnpm `10.34.9` como versión soportada y MUST NOT presentar `10.17.1` como requisito vigente.

#### Scenario: Sin referencias obsoletas
- **WHEN** se buscan menciones a `10.17.1` en la documentación vigente de los frontends y del monorepo
- **THEN** no queda ninguna referencia que indique esa versión para desarrollo o CI

### Requirement: Actualización coordinada de pnpm
Cuando se adopte un nuevo parche de pnpm dentro de la línea 10, la versión MUST actualizarse de forma coordinada en `packageManager`, workflows y documentación de los cuatro repositorios en el mismo ciclo de cambio.

#### Scenario: Bump de parche de pnpm
- **WHEN** se adopta una nueva versión de pnpm en la línea 10
- **THEN** `packageManager`, `version:` de `pnpm/action-setup` y documentación quedan en la misma versión en todos los repositorios
