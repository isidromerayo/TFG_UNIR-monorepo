# Tasks

> Los frontends son repositorios git independientes (`TFG_UNIR-vue3`, `TFG_UNIR-react`, `TFG_UNIR-angular`); los submódulos del monorepo (`vue3/`, `react/`, `angular/`) apuntan a esos mismos repos. Cada grupo de frontend produce su propia PR. El change no toca versiones de dependencias: si alguna tarea obliga a modificar `pnpm-lock.yaml`, se detiene y se revisa.

## 1. Entorno local

- [x] 1.1 Instalar `pnpm@10.34.9` bajo Node 24.23.0; verificar con `nvm exec 24.23.0 pnpm -v` que devuelve `10.34.9`

## 2. Vue3

- [x] 2.1 Crear rama `chore/pnpm-10-34` y cambiar `packageManager` a `pnpm@10.34.9`; verificar `pnpm -v` y que `git diff` no toca dependencias
- [x] 2.2 Cambiar `version: 10.17.1` a `10.34.9` en `pnpm/action-setup` de `node.js.yml`, `tests.yml`, `security.yml`, `a11y.yml` y `release.yml`; verificar que no queda `10.17.1` y que los 5 YAML parsean
- [x] 2.3 Actualizar `README.md` y `AGENTS.md` de `10.17.1` a `10.34.9`; verificar con `grep` que no queda la versión antigua vigente
- [x] 2.4 Ejecutar `pnpm install --frozen-lockfile && pnpm lint && pnpm type-check && pnpm test-headless && pnpm cypress:component && pnpm build` con la nueva versión; verificar que todo termina en verde y que `git diff pnpm-lock.yaml pnpm-workspace.yaml` está vacío
- [x] 2.5 Abrir la PR de Vue3; verificar que el CI usa `10.34.9` y completa en verde

## 3. React

- [x] 3.1 Crear rama `chore/pnpm-10-34` y cambiar `packageManager` a `pnpm@10.34.9`; verificar `pnpm -v` y que no se toca `@types/node` ni otras dependencias
- [x] 3.2 Cambiar `version: 10.17.1` a `10.34.9` en `pnpm/action-setup` de los 5 workflows; verificar que no queda `10.17.1` y que los YAML parsean
- [x] 3.3 Actualizar `README.md` y `AGENTS.md` de `10.17.1` a `10.34.9`; verificar con `grep` que no queda la versión antigua vigente
- [x] 3.4 Ejecutar `pnpm install --frozen-lockfile && pnpm lint && pnpm test-headless && pnpm cypress:component && pnpm build` con la nueva versión; verificar verde y `git diff pnpm-lock.yaml pnpm-workspace.yaml` vacío
- [x] 3.5 Abrir la PR de React; verificar que el CI usa `10.34.9` y completa en verde

## 4. Angular

- [x] 4.1 Crear rama `chore/pnpm-10-34` y cambiar `packageManager` a `pnpm@10.34.9`; verificar `pnpm -v`, `pnpm install --frozen-lockfile` y `git diff --exit-code pnpm-lock.yaml`
- [x] 4.2 Cambiar `version: 10.17.1` a `10.34.9` en `pnpm/action-setup` de los 5 workflows; verificar que no queda `10.17.1` y que los YAML parsean
- [x] 4.3 Actualizar la documentación que cite `10.17.1`; verificar con `grep` que no queda la versión antigua vigente
- [x] 4.4 Ejecutar `pnpm run test-headless && pnpm run build && pnpm audit --prod` con la nueva versión; verificar que todo termina en verde
- [x] 4.5 Abrir la PR de Angular; verificar que el CI usa `10.34.9` y completa en verde

## 5. Monorepo

- [x] 5.1 Cambiar los cuatro `version: 10.17.1` de `ci-simple.yml` a `10.34.9`; verificar que no queda `10.17.1` y que el YAML parsea
- [x] 5.2 Actualizar `AGENTS.md` y `README.md` del monorepo, y la guía raíz de trabajo (no versionada) de `10.17.1` a `10.34.9`; verificar con `grep`
- [x] 5.3 Comprobar que la rama del monorepo solo contiene `ci-simple.yml` y documentación; verificar con `git diff --name-only main...HEAD` que no arrastra `scripts/sca-audit.sh` ni punteros de submódulo
- [x] 5.4 Abrir la PR del monorepo; verificar que `CI Simple - All Projects` usa `10.34.9` y completa en verde

## 6. Integración

- [x] 6.1 Tras fusionar las PRs de los frontends, verificar que `update-submodules.yml` deja los punteros en el HEAD fusionado; si no, commitear los gitlinks a mano y confirmar con `git submodule status`
- [x] 6.2 Ejecutar `./scripts/test-all.sh` con los punteros sincronizados y Node 24.23.0; verificar backend y los tres frontends en verde
- [x] 6.3 Ejecutar `pnpm a11y` en al menos un frontend con el backend en :8080; verificar las 8 URLs de referencia
- [x] 6.4 Buscar referencias residuales a `10.17.1` en workflows y documentación vigente de los cuatro repos; verificar que no queda ninguna
- [x] 6.5 Ejecutar `openspec validate bump-pnpm-toolchain --strict`; verificar que el change es válido

## Workflow follow-up

- Archivar el change después de que las revisiones y el CI estén en verde.
- Verificar el resultado archivado y que `toolchain/pnpm` y `ci/github-actions` reflejan `10.34.9`.
- Abrir el change de seguimiento para evaluar pnpm 11/12 indicado en `design.md`.
