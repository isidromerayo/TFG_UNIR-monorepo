# Design

## Context

Estado actual verificado (2026-12-04):

- Los tres frontends fijan `packageManager: pnpm@10.17.1` y los cuatro repos declaran `version: 10.17.1` en cada paso `pnpm/action-setup@v6.1.1` (5 workflows por frontend y 4 jobs de frontend en `ci-simple.yml`).
- La línea 10 tiene publicado `10.34.9`; la última versión global es `12.26.0`.
- Los tres lockfiles están en `lockfileVersion: '9.0'` y usan `overrides`/`allowBuilds` para hardening de seguridad.
- Node 24.23.0 ya es el runtime único (change `migrate-frontends-node-24`, archivado el 2026-12-04).
- El monorepo no tiene `package.json` raíz; sus jobs declaran la versión de pnpm explícitamente.

La motivación está en `proposal.md`; los requisitos en `specs/toolchain/pnpm/spec.md` y `specs/ci/github-actions/spec.md`.

## Goals / Non-Goals

**Goals:**

- Un único pin exacto de pnpm (`10.34.9`) en local, CI y documentación de los cuatro repositorios.
- Cero ruido de dependencias: ni versiones, ni `pnpm-lock.yaml`, ni `overrides`/`allowBuilds` cambian.
- Un procedimiento repetible para el próximo parche de pnpm dentro de la línea 10.

**Non-Goals:**

- No saltar a pnpm 11 ni 12 (major con posibles cambios de lockfile y de aprobación de build scripts).
- No cambiar la versión de Node (`24.23.0`), JDK 21 ni ninguna dependencia.
- No tocar la estructura de los workflows, sus triggers ni las acciones pinneadas.
- No activar `engine-strict` ni añadir `package.json` raíz al monorepo.

## Decisions

1. **Objetivo `10.34.9`, no 11/12.** Es el último parche de la misma línea mayor, mantiene `lockfileVersion` 9 y no exige migrar configuración. Un salto major (11/12) puede cambiar la aprobación de build scripts y el formato del lockfile; merece su propio change con matriz completa.
2. **Mantener `version:` explícito en `pnpm/action-setup`.** El monorepo no tiene `packageManager`, y un pin explícito es auditable y fácil de comparar con `package.json`. Alternativa descartada: dejar que la acción lea `packageManager` (menos explícito y no cubre el monorepo).
3. **`packageManager` con versión exacta.** Corepack la resuelve sin configuración adicional y garantiza paridad con el CI. Alternativa descartada: rango `10.x` (el CI cambiaría de parche sin PR).
4. **El lockfile es inmutable por contrato.** La verificación es `pnpm install --frozen-lockfile` más `git diff pnpm-lock.yaml` vacío y comparación de `overrides`/`allowBuilds`. Si pnpm reescribe metadatos del lockfile, la tarea se detiene y se revisa.
5. **Orden de PRs: Vue3 → React → Angular → Monorepo.** Mismo orden que la migración de Node; el monorepo va al final porque sus jobs usan los submódulos.
6. **Documentación en la misma PR.** Cada repo actualiza sus referencias a `10.17.1` junto con el pin, para no dejar documentación obsoleta.

## Risks / Trade-offs

- **[Metadatos del lockfile reescritos por un minor de pnpm]** → `--frozen-lockfile` + diff vacío como criterio de aceptación; si cambia, se revisa antes de fusionar.
- **[Scripts de build nativos]** → `onlyBuiltDependencies`/`allowBuilds` se mantienen; la suite completa y Cypress validan que los binarios se instalan.
- **[Contributors con 10.17.1 global]** → corepack toma `packageManager`; quien use pnpm global debe actualizarlo.
- **[Deuda de un major pendiente]** → seguimiento explícito para evaluar pnpm 11/12, sin bloquear este parche.

## Migration Plan

1. **Local**: instalar `pnpm@10.34.9` bajo Node 24.23.0 y verificar `pnpm -v`.
2. **PR Vue3**: `packageManager`, 5 workflows, documentación y suite completa.
3. **PR React**: mismos cambios y suite completa.
4. **PR Angular**: mismos cambios, tests y build.
5. **PR Monorepo**: 4 jobs de `ci-simple.yml`, documentación y CI.
6. **Verificación** por repo antes de fusionar e integral tras sincronizar punteros.

**Rollback**: revertir la PR del repositorio afectado; no hay estado migrado ni cambios de datos.

## Follow-up

- Evaluar el salto a pnpm 11/12 en un change propio, con revisión de lockfile y de la aprobación de build scripts.
- Mantener el seguimiento de `@types/node` (`^24.x`) del change de Node 24.

## Open Questions

- Ninguna que afecte a los specs, al enfoque o al desglose de tareas.
