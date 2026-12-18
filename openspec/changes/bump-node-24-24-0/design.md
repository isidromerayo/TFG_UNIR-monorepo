# Design — Adoptar Node 24.24.0

## Context

See proposal.md — Why. Estado actual: workflows, `.nvmrc` y docs de angular/react/vue3 y del monorepo fijan `24.23.0`; la imagen publicada de react ya corre sobre `node:24-alpine` (digest `sha256:deb5d667…`, Node 24.24.0) desde v0.3.3. Los cambios de CI de los frontends ya están en PR (#355 angular, #343 react, #357 vue3) con el mismo contenido que este change requiere.

## Goals / Non-Goals

- **Goals**: que los cuatro repositorios declaren y ejecuten el mismo runtime (24.24.0) en CI y local, y que la documentación vigente lo refleje.
- **Non-Goals**:
  - Cambiar `engines.node` (el rango `>=24.23.0 <25` sigue siendo correcto).
  - Actualizar punteros de submódulos del monorepo (flujo habitual, PR aparte).
  - Cambiar dependencias, lockfiles, `overrides` o `allowBuilds`.
  - Retocar documentos históricos (`docs/plans/`, registros ejecutados): la spec solo cubre documentación vigente.

## Decisions

1. **Bump de parche, no de major** — 24.24.0 es el siguiente parche del mismo LTS Krypton; riesgo mínimo y ya validado por la imagen publicada. Alternativa descartada: saltar a 26.x (otro ciclo LTS, fuera de alcance).
2. **`engines` no se toca** — un rango `>=24.23.0 <25` cumple la spec (la delta lo explicita así). Fijar `>=24.24.0 <25` rompería builds locales con Node 24.23.0 sin beneficio. Alternativa descartada: reescribir el rango (innecesaria y con más riesgo).
3. **Un PR por repositorio** — los cuatro repos son independientes (3 frontends ya en PR; monorepo en este change). Alternativa descartada: un PR único en el monorepo (no puede tocar los otros repos por reglas de rama).
4. **Sustitución literal `24.23.0` → `24.24.0`** en workflows, `.nvmrc` y docs vigentes — el string es inequívoco y evita borrones.

## Risks / Trade-offs

- [Runner de GitHub sin Node 24.24.0 en caché] → `actions/setup-node@v7` lo descarga del release oficial (existe desde 2026-12-07); primer run algo más lento.
- [Docs históricas siguen citando 24.23.0] → son registros ejecutados (plans/); la spec solo exige documentación vigente; el grep de verificación excluye `docs/plans/`, `plans/` y `docs/archive/`.
- [Submódulos desalineados temporalmente] → el monorepo se autoverifica con `ci-simple.yml`; la actualización de punteros sigue su flujo habitual.

## Migration Plan

1. Fusionar los PR de los frontends (workflows + `.nvmrc` + docs).
2. En el monorepo: `ci-simple.yml` (4 líneas), `.nvmrc`, `AGENTS.md`, README/docs vigentes.
3. Verificación: `openspec validate`, grep de `24.23.0` en documentación vigente (debe dar 0 fuera de histórico), CI de main en los cuatro repos.
4. Rollback: revertir los commits de CI; no hay estado persistente afectado.

## Open Questions

- Ninguna.
