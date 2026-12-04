# Design

## Context

Estado actual verificado (2026-12-04):

- **Angular** ya migró a Node `24.22.3` en sus 5 workflows, `AGENTS.md`, `README.md` y `CONTRIBUTING.md`; su Dockerfile usa `node:24-alpine` con digest.
- **React** y **Vue3** siguen con `node-version: '22.x'` en 5 workflows cada uno y documentación que declara Node 22, aunque sus Dockerfiles ya construyen con `node:24-alpine`.
- **Monorepo**: `ci-simple.yml` fija `'22'` en 4 jobs; no tiene `package.json` raíz ni `packageManager`. Sus jobs instalan dependencias dentro de los submódulos (`submodules: recursive`), por lo que solo son representativos cuando los punteros están sincronizados.
- Ningún repositorio tiene `.nvmrc`, `.node-version`, `engines` ni configuración de Volta/mise.
- `codeql.yml` y `sca.yml` no fijan Node, así que no forman parte del change.
- `@types/node` va por delante del runtime (React `26.6.6`, Vue3 `^25.6.0`), pero son bumps de dependencia verificados en su momento, no un defecto de Node 24: se trata como seguimiento y queda fuera de este change.
- Local: `nvm` con `24.22.3` como default y `pnpm@10.17.1`; `24.23.0` aún no está instalado.

La motivación está en `proposal.md`; los requisitos en `specs/toolchain/node-runtime/spec.md` y `specs/ci/github-actions/spec.md`.

## Goals / Non-Goals

**Goals:**

- Un único pin exacto de Node (`24.23.0`) en local, CI y documentación de los cuatro repositorios.
- Declaración reproducible: `.nvmrc` por repositorio y `engines.node` en los tres frontends.
- Cero ruido de dependencias: ni `package.json > dependencies`, ni `pnpm-lock.yaml`, ni `overrides`/`allowBuilds` se tocan.
- Un procedimiento repetible para el próximo parche LTS.

**Non-Goals:**

- No cambiar la versión de pnpm (`10.17.1`) ni ninguna dependencia de aplicación o de desarrollo.
- No alinear `@types/node` con la línea 24 (ver *Follow-up*).
- No tocar la estructura de los workflows, sus triggers, las acciones pinneadas ni el gate de seguridad.
- No cambiar las imágenes base: ya son `node:24-alpine` con digest y Dependabot las mantiene.
- No adoptar Node 26 ni limpiar el entorno local asociado (instalado, apuntado por los alias `node`/`stable` y sin pnpm ni corepack).
- No activar `engine-strict` en este change.
- No añadir un `package.json` raíz al monorepo.

## Decisions

1. **Pin exacto `24.23.0` frente a `24.x`.** `actions/setup-node` acepta versiones exactas y el proyecto ya usaba pin exacto en Angular (`24.22.3`). Un rango flotante haría que el CI cambiara de parche sin PR y rompería la reproducibilidad. Alternativa descartada: `24.x` (menos control) y `lts/krypton` (resolución implícita difícil de auditar).
2. **`.nvmrc` con la versión exacta.** Permite `nvm use` sin argumentos y alinea local con CI. Alternativa descartada: `.node-version` (no lo lee nvm de forma nativa).
3. **`engines.node: ">=24.23.0 <25"`.** Documenta el rango soportado y permite parches futuros de la línea 24 sin reescribir manifiestos. No se activa `engine-strict` para no romper instalaciones con un parche anterior; el `.nvmrc` y el CI son la fuerza real de la política.
4. **Actualizar también Angular a `24.23.0`.** Dejar Angular en `24.22.3` reintroduciría la divergencia que este change elimina. El salto es un parche dentro de la misma LTS y Angular CLI admite `^24.15.0`.
5. **`@types/node` queda fuera del change.** Bajar React de `26.6.6` y Vue3 de `^25.6.0` a `^24.x` es un cambio de dependencia con impacto en `pnpm-lock.yaml` y en el type-check, y contradice bumps deliberados ya verificados (Vue3 subió a `25.0.3` en la Fase 2 de `UPGRADE_LOG.md` con type-check, tests y coverage en verde; React entró con `acec5c0`). Además Node 24 no lo exige: `@types/node` más nuevo que el runtime no rompe en runtime, solo puede permitir tipos de APIs ausentes. Mezclarlo aquí ampliaría el blast radius de una migración que por lo demás es solo de configuración. Alternativa considerada y descartada: incluirlo como tarea con verificación de `type-check`/`build` y revisión del diff del lockfile.
6. **Las dependencias son inmutables por contrato, no por buena intención.** El spec añade el requisito *La migración de runtime no altera las dependencias*, verificado con `pnpm install --frozen-lockfile`, `git diff pnpm-lock.yaml` y comparación de `overrides`/`allowBuilds`: así la ausencia de churn de lockfile es un criterio de aceptación y no una supuesto del proposal.
7. **Orden de PRs: Vue3 → React → Angular → Monorepo.** Vue3 y React cambian de mayor; Angular solo de parche; el monorepo va el último porque sus jobs se ejecutan sobre los submódulos. Al ser repos independientes, las tres primeras PRs pueden ir en paralelo.
8. **Sin cambios en Dockerfiles.** La etiqueta `node:24-alpine` con digest ya satisface el runtime; refrescarlo queda en manos de Dependabot y no forma parte del criterio de aceptación.

## Risks / Trade-offs

- **[Binarios y módulos nativos instalados bajo Node 22]** → `pnpm install --frozen-lockfile` + suite completa en 24.23.0 antes de fusionar; la ABI es estable dentro de la línea 24.
- **[`engines` no bloquea la instalación]** → `.nvmrc` + CI + documentación; evaluar `engine-strict` en un change posterior.
- **[Contributors con Node 22 en local]** → `nvm use` toma `.nvmrc`; el mensaje de `pnpm`/Angular CLI indica la versión requerida.
- **[`pnpm a11y` no se ejecuta en el change]** → los workflows `a11y.yml` son semanales/informativos y AGENTS.md indica que es la única prueba real del árbol pa11y (puppeteer 25). Mitigación: tras la PR de cada frontend, una corrida manual de `pnpm a11y` con backend en :8080 antes de dar la migración por cerrada.
- **[CI del monorepo verde sobre submódulos desactualizados]** → la verificación integral se hace después de sincronizar punteros (grupo 6).
- **[Deriva de documentación]** → búsqueda de `22.x`/`Node 22` en documentación vigente como criterio de aceptación.
- **[Dependabot regenera lockfiles y pierde los overrides]** → este change no toca el lockfile; si un PR de Dependabot se cruza, se cierra y se aplican los bumps a mano según la convención del proyecto.

## Migration Plan

1. **Local**: `nvm install 24.23.0`, `nvm alias default 24.23.0` y `pnpm@10.17.1` instalado en esa versión.
2. **PR Vue3**: `.nvmrc`, `engines.node`, `node-version` en los 5 workflows y documentación.
3. **PR React**: mismos cambios.
4. **PR Angular**: `24.22.3` → `24.23.0` en los 5 workflows, `.nvmrc`, `engines.node` y documentación que cite la versión.
5. **PR Monorepo**: `ci-simple.yml` a `24.23.0`, `.nvmrc` raíz y documentación de la guía.
6. **Verificación** en cada repo antes de fusionar: instalación con lockfile inmutable, lint, tests, build y Cypress; verificación integral del monorepo tras sincronizar punteros.

**Rollback**: revertir la PR del repositorio afectado; el change no introduce estado migrado ni cambios de datos. Si un frontend falla solo en 24.23.0, se mantiene su pin anterior mientras se investiga, sin bloquear a los demás.

## Follow-up

- Alinear `@types/node` a `^24.x` en React y Vue3 en un change de dependencias propio, con verificación de `pnpm type-check`, `pnpm build` y diff del lockfile.
- Decidir si activar `engine-strict=true` para que una versión incorrecta de Node falle en lugar de avisar.

## Open Questions

- Ninguna que afecte a los specs, al enfoque o al desglose de tareas.
