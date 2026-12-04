# Proposal

## Why

Los tres frontends y el CI del monorepo fijan `pnpm@10.17.1`, mientras que la línea 10 ya publicó `10.34.9`. Quedarse en un parche antiguo deja fuera correcciones de errores y de seguridad del gestor de paquetes. Con la migración a Node 24 terminada, es el momento de actualizar pnpm sin mezclarlo con el runtime.

## What Changes

- Subir `pnpm` de `10.17.1` a `10.34.9` (misma línea mayor 10, `lockfileVersion` 9) en los tres frontends y en el CI del monorepo.
- Actualizar `packageManager` en los `package.json` de angular, react y vue3.
- Actualizar `version:` de `pnpm/action-setup` en los cinco workflows de cada frontend y en los cuatro jobs de frontend de `ci-simple.yml`.
- Actualizar la documentación que cita `10.17.1` (README, AGENTS y guía raíz de trabajo).
- **No breaking** para el código de aplicación: no se tocan versiones de dependencias ni los `overrides`/`allowBuilds`; corepack resuelve la versión desde `packageManager`.

## Capabilities

### New Capabilities

- `toolchain/pnpm`: contrato de versión de pnpm del proyecto: versión soportada (`10.34.9`), declaración en `packageManager` y en `pnpm/action-setup`, paridad local/CI y política de actualización dentro de la línea mayor.

### Modified Capabilities

- `ci/github-actions`: los requisitos que fijan la versión de pnpm pasan de `10.17.1` a `10.34.9`, manteniendo Node 24.23.0 y JDK 21.

## Impact

- **Repos afectados (4)**: `TFG_UNIR-angular`, `TFG_UNIR-react`, `TFG_UNIR-vue3` y `TFG_UNIR-monorepo`. Son repos git independientes: cada uno recibe su PR y el monorepo sincroniza los punteros al final.
- **Ficheros**: `package.json` de los tres frontends, `.github/workflows/{node.js,tests,security,a11y,release}.yml` (versión de `pnpm/action-setup`), `.github/workflows/ci-simple.yml` del monorepo y documentación que cite la versión.
- **Entorno local**: requiere `pnpm@10.34.9` bajo Node 24.23.0.
- **Sin impacto** en código de aplicación, APIs, datos ni versiones de dependencias: el change no añade, sube ni baja paquetes y no debe regenerar `pnpm-lock.yaml`.
- **Fuera de alcance**: el salto a pnpm 11 o 12 (major con posibles cambios de formato de lockfile y de aprobación de build scripts). Queda como seguimiento en `design.md`.
