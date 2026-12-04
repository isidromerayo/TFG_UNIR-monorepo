# Design

## Context

Estado actual verificado (2026-12-04):

- **Angular** ya migró a Node `24.22.3` en sus 5 workflows, `AGENTS.md`, `README.md` y `CONTRIBUTING.md`; su Dockerfile usa `node:24-alpine` con digest.
- **React** y **Vue3** siguen con `node-version: '22.x'` en 5 workflows cada uno y documentación que declara Node 22, aunque sus Dockerfiles ya construyen con `node:24-alpine`.
- **Monorepo**: `ci-simple.yml` fija `'22'` en 4 jobs; no tiene `package.json` raíz ni `packageManager`.
- Ningún repositorio tiene `.nvmrc`, `.node-version`, `engines` ni configuración de Volta/mise.
- `@types/node` va por delante del runtime: React `26.6.6`, Vue3 `^25.6.0`.
- Local: `nvm` con `24.22.3` como default y `pnpm@10.17.1` instalado; `24.23.0` aún no está instalado.

La motivación y el alcance están en `proposal.md`; los requisitos en `specs/toolchain/node-runtime/spec.md` y `specs/ci/github-actions/spec.md`.

## Goals / Non-Goals

**Goals:**

- Un único pin exacto de Node (`24.23.0`) en local, CI y documentación de los cuatro repositorios.
- Declaración reproducible: `.nvmrc` por repositorio y `engines.node` en los tres frontends.
- Tipos (`@types/node`) coherentes con el runtime.
- Un procedimiento repetible para el próximo parche LTS.

**Non-Goals:**

- No cambiar la versión de pnpm (`10.17.1`), el `pnpm-lock.yaml` ni las dependencias de aplicación.
- No tocar la estructura de los workflows, sus triggers, acciones pinneadas ni el gate de seguridad.
- No cambiar las imágenes base: ya son `node:24-alpine` con digest y Dependabot las mantiene.
- No adoptar Node 26 ni activar `engine-strict` en este change.
- No añadir un `package.json` raíz al monorepo.

## Decisions

1. **Pin exacto `24.23.0` frente a `24.x`.** `actions/setup-node` acepta versiones exactas y el proyecto ya usaba pin exacto en Angular (`24.22.3`). Un rango flotante haría que CI cambiara de parche sin PR y rompería la reproducibilidad. Alternativa descartada: `24.x` (menos control) y `lts/krypton` (resolución implícita difícil de auditar).
2. **`.nvmrc` con la versión exacta.** Permite `nvm use` sin argumentos y alinea local con CI. Alternativa descartada: `.node-version` (solo lo leen algunas herramientas; `nvm` no lo soporta de forma nativa).
3. **`engines.node: ">=24.23.0 <25"`.** Documenta el rango soportado y permite parches futuros de la línea 24 sin reescribir manifiestos. No se activa `engine-strict` para no romper instalaciones de contributors con un parche anterior; el aviso lo da el propio `engines` y el `.nvmrc`.
4. **Actualizar también Angular a `24.23.0`.** Mantener Angular en `24.22.3` y el resto en `24.23.0` reintroduciría la divergencia que este change elimina. El salto de parche es dentro de la misma LTS y Angular CLI admite `^24.15.0`.
5. **`@types/node` a `^24.x`.** Alinear tipos con el runtime evita que el editor acepte APIs que Node 24 no tiene. Se aplica solo donde ya está declarado (React y Vue3).
6. **Orden de PRs: Vue3 → React → Angular → Monorepo.** Vue3 y React son los que cambian de mayor; Angular solo de parche; el monorepo depende de los tres y actualiza punteros al final. Al ser repos independientes, las tres primeras PRs pueden ir en paralelo.
7. **Sin cambios en Dockerfiles.** La etiqueta `node:24-alpine` con digest ya satisface el runtime; refrescar el digest queda para Dependabot y no forma parte del criterio de aceptación.

## Risks / Trade-offs

- **[Módulos nativos/binarios compilados con Node 22]** → `pnpm install --frozen-lockfile` + suite completa en 24.23.0 antes de fusionar; la ABI de Node 24 es estable dentro de la línea.
- **[`engines` no bloquea la instalación]** → `.nvmrc` + CI + documentación; evaluar `engine-strict` en un change posterior.
- **[Contributors con Node 22 en local]** → `nvm use` toma `.nvmrc`; el mensaje de error de `pnpm`/Angular CLI indica la versión requerida.
- **[Deriva de documentación]** → verificación por búsqueda de `22.x`/`Node 22` en la documentación vigente como criterio de aceptación.
- **[Punteros de submódulo desincronizados]** → el monorepo se actualiza en el último paso, tras fusionar las PRs de los tres frontends.
- **[Dependabot regenera lockfiles]** → el change no toca dependencias salvo `@types/node`; se aplican los bumps a mano si hiciera falta (convención ya documentada).

## Migration Plan

1. **Local**: `nvm install 24.23.0`, `nvm alias default 24.23.0`, `npm install -g pnpm@10.17.1` bajo esa versión.
2. **PR Vue3**: `.nvmrc`, `engines`, `node-version` en 5 workflows, docs y `@types/node`.
3. **PR React**: mismos cambios.
4. **PR Angular**: `24.22.3` → `24.23.0` en 5 workflows, `.nvmrc`, `engines` y docs si citan la versión.
5. **Verificación local** en cada repo: `pnpm install --frozen-lockfile`, lint, tests, build y Cypress; `pnpm a11y` opcional.
6. **PR Monorepo**: `ci-simple.yml` a `24.23.0`, `.nvmrc` raíz y `AGENTS.md` raíz.
7. **Cierre**: actualizar punteros de submódulo del monorepo y validar el CI completo.

**Rollback**: revertir la PR del repositorio afectado; el change no introduce estado migrado ni cambios de datos. Si un frontend falla solo en 24.23.0, se mantiene su pin anterior mientras se investiga, sin bloquear a los demás.

## Open Questions

- ¿Activar `engine-strict=true` en un change posterior para que una versión incorrecta de Node falle en vez de avisar? No afecta a los specs ni a las tareas de este change.
