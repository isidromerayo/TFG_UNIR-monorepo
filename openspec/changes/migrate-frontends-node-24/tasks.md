# Tasks

> Los frontends son repositorios git independientes (`TFG_UNIR-vue3`, `TFG_UNIR-react`, `TFG_UNIR-angular`); los submódulos del monorepo (`vue3/`, `react/`, `angular/`) apuntan a esos mismos repos. Cada grupo de frontend produce su propia PR.

## 1. Entorno local

- [ ] 1.1 Instalar Node 24.23.0 con nvm y fijarlo como default; verificar con `nvm exec 24.23.0 node -v` que devuelve `v24.23.0`
- [ ] 1.2 Instalar `pnpm@10.17.1` bajo Node 24.23.0; verificar con `nvm exec 24.23.0 pnpm -v` que devuelve `10.17.1`

## 2. Vue3

- [ ] 2.1 Crear rama `chore/node-24-lts` y añadir `.nvmrc` con `24.23.0`; verificar que `nvm use` en la raíz del repo selecciona `v24.23.0`
- [ ] 2.2 Añadir `engines.node: ">=24.23.0 <25"` al `package.json` y alinear `@types/node` a `^24.x`; verificar con `pnpm install --frozen-lockfile` y `pnpm ls @types/node`
- [ ] 2.3 Fijar `node-version: '24.23.0'` en `node.js.yml`, `tests.yml`, `security.yml`, `a11y.yml` y `release.yml`; verificar que no queda `22.x` (`grep -r "22.x" .github/workflows`) y que los 5 YAML parsean
- [ ] 2.4 Actualizar `README.md` y `AGENTS.md` de Node 22.x a 24.23.0; verificar que `grep -rn "22.x\|Node 22" README.md AGENTS.md` no devuelve referencias vigentes
- [ ] 2.5 Ejecutar `pnpm lint && pnpm type-check && pnpm test-headless && pnpm cypress:component && pnpm build` con Node 24.23.0; verificar que todo termina en verde
- [ ] 2.6 Abrir la PR de Vue3; verificar que el CI usa `24.23.0` y completa en verde

## 3. React

- [ ] 3.1 Crear rama `chore/node-24-lts` y añadir `.nvmrc` con `24.23.0`; verificar que `nvm use` selecciona `v24.23.0`
- [ ] 3.2 Añadir `engines.node: ">=24.23.0 <25"` y pasar `@types/node` de `26.6.6` a `^24.x`; verificar con `pnpm install --frozen-lockfile` y `pnpm ls @types/node`
- [ ] 3.3 Fijar `node-version: '24.23.0'` en `node.js.yml`, `tests.yml`, `security.yml`, `a11y.yml` y `release.yml`; verificar que no queda `22.x` y que los 5 YAML parsean
- [ ] 3.4 Actualizar `README.md` y `AGENTS.md` de Node 22.x a 24.23.0; verificar que `grep -rn "22.x\|Node 22" README.md AGENTS.md` no devuelve referencias vigentes
- [ ] 3.5 Ejecutar `pnpm lint && pnpm test-headless && pnpm cypress:component && pnpm build` con Node 24.23.0; verificar que todo termina en verde
- [ ] 3.6 Abrir la PR de React; verificar que el CI usa `24.23.0` y completa en verde

## 4. Angular

- [ ] 4.1 Crear rama `chore/node-24-lts`, añadir `.nvmrc` con `24.23.0` y `engines.node: ">=24.23.0 <25"`; verificar `nvm use` y `pnpm install --frozen-lockfile`
- [ ] 4.2 Cambiar `node-version: '24.22.3'` a `'24.23.0'` en `node.js.yml`, `tests.yml`, `security.yml`, `a11y.yml` y `release.yml`; verificar que no queda `24.22.3` ni `22.x` y que los YAML parsean
- [ ] 4.3 Actualizar `docs/accessibility.md` (ejemplo `22.22.3`) a `24.23.0` y revisar que README/CONTRIBUTING/AGENTS ya citan la línea 24; verificar con `grep`
- [ ] 4.4 Ejecutar `pnpm run test-headless && pnpm run build && pnpm audit` con Node 24.23.0; verificar que todo termina en verde
- [ ] 4.5 Abrir la PR de Angular; verificar que el CI usa `24.23.0` y completa en verde

## 5. Monorepo

- [ ] 5.1 Añadir `.nvmrc` con `24.23.0` en la raíz del monorepo; verificar que `nvm use` selecciona `v24.23.0`
- [ ] 5.2 Cambiar los cuatro `node-version: '22'` de `ci-simple.yml` a `'24.23.0'`; verificar que no queda `'22'` y que el YAML parsea
- [ ] 5.3 Actualizar `AGENTS.md` y `README.md` del monorepo, y la guía raíz de trabajo (no versionada), a Node 24.23.0; verificar con `grep` que no queda Node 22 vigente
- [ ] 5.4 Ejecutar `./scripts/test-all.sh` y `./scripts/security-audit.sh` con Node 24.23.0; verificar que resuelven pnpm `10.17.1` y terminan en verde
- [ ] 5.5 Abrir la PR del monorepo; verificar que `CI Simple - All Projects` usa `24.23.0` y completa en verde

## 6. Integración y cierre

- [ ] 6.1 Tras fusionar las cuatro PRs, actualizar los punteros de submódulo del monorepo; verificar que `git submodule status` coincide con el HEAD de `angular`, `react` y `vue3`
- [ ] 6.2 Ejecutar los workflows de CI de Angular, React, Vue3 y `CI Simple - All Projects` sobre `main`; verificar que todos completan en verde con Node 24.23.0
- [ ] 6.3 Buscar referencias residuales a Node 22 en workflows y documentación vigente de los cuatro repos; verificar que no queda ninguna
- [ ] 6.4 Ejecutar `openspec validate migrate-frontends-node-24 --strict`; verificar que el change es válido

## Workflow follow-up

- Archivar el change después de que las revisiones y el CI estén en verde.
- Verificar el resultado archivado y que las specs principales reflejan Node 24.23.0.
