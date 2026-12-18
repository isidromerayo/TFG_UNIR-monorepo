# Tasks — bump-node-24-24-0

## 1. Monorepo: runtime y CI

- [x] 1.1 Sustituir `node-version: '24.23.0'` → `'24.24.0'` en `.github/workflows/ci-simple.yml` (4 jobs). Verificar: `grep -c "'24.24.0'" .github/workflows/ci-simple.yml` = 4 y `grep -rn "24.23.0" .github/workflows/` = 0.
- [x] 1.2 Actualizar `.nvmrc` raíz a `24.24.0`. Verificar: `cat .nvmrc` = `24.24.0`.
- [x] 1.3 Confirmar que `openspec/changes/bump-node-24-24-0/` compila la delta: `openspec validate --change bump-node-24-24-0` sin errores.

## 2. Monorepo: documentación vigente

- [x] 2.1 Actualizar `AGENTS.md` (línea de Runtime Frontend) y cualquier doc vigente que fije la versión. Verificar: `grep -rn "24\.23\.0" --include="*.md" . | grep -vE "openspec/changes|docs/plans/|plans/" | grep -v ">=24.23.0"` sin menciones de versión fija.
- [x] 2.2 Confirmar que los documentos históricos no se tocan: `git diff --stat` solo incluye los ficheros de 1.1, 1.2 y 2.1.

## 3. Verificación integrada

- [x] 3.1 PR del monorepo con branch + Conventional Commit y todos los checks verdes. Verificar: checks de la PR en verde (incl. `ci-simple.yml` ejecutando 24.24.0).
- [x] 3.2 Tras fusionar los cuatro PR: CI de `main` verde en angular, react, vue3 y monorepo. Verificar: `gh run list --branch main --limit 5` sin fallos en cada repo.
- [x] 3.3 Coherencia total: `grep -rn "24\.23\.0"` en workflows y `.nvmrc` de los cuatro repos da 0. Verificar con grep sobre los clones locales tras `git pull`.

## Workflow follow-up

- Sincronizar la spec principal (`openspec archive bump-node-24-24-0`) cuando el change esté implementado y verificado.
- Actualizar los punteros de submódulos del monorepo (angular/react/vue3) con el flujo habitual (`scripts/update-all.sh` o PR de submódulos), PR aparte.
