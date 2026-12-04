# Proposal

## Why

Los tres frontends y el CI del monorepo siguen fijando **Node 22.x**, mientras que las imágenes Docker ya se construyen con `node:24-alpine` y Angular ya migró sus workflows a `24.22.3`. Esa divergencia (CI en 22, contenedores en 24, documentación en 22) hace que un CI verde no garantice el runtime con el que se publica la aplicación, y mantiene al proyecto en una versión cuyo soporte termina en abril de 2027. Ahora es el momento porque **Node 24.23.0 es el último parche LTS Krypton**, la herramienta local ya está preparada y Angular sirve como referencia de migración.

## What Changes

- Fijar **Node 24.23.0 (LTS Krypton)** como runtime único de los tres frontends y del CI del monorepo.
- **CI**: `node-version: '22.x'` → `'24.23.0'` en react y vue3 (5 workflows cada uno); `'24.22.3'` → `'24.23.0'` en angular; `'22'` → `'24.23.0'` en los cuatro jobs de `ci-simple.yml` del monorepo.
- Añadir **`.nvmrc`** con `24.23.0` en cada repositorio (angular, react, vue3 y raíz del monorepo) para que `nvm use` seleccione la versión correcta.
- Declarar **`engines.node`** (`>=24.23.0 <25`) en los `package.json` de los tres frontends.
- Actualizar **documentación** (README, AGENTS, CONTRIBUTING y guía raíz) de `22.x` a `24.23.0`.
- Asegurar que los **punteros de submódulo** del monorepo quedan en los HEAD fusionados de cada repo.
- **BREAKING**: se deja de soportar Node 22 para instalar, testear y construir los frontends; pnpm se mantiene en `10.17.1` y las imágenes base ya están en `node:24-alpine` con digest fijado, así que no cambian.

## Capabilities

### New Capabilities

- `toolchain/node-runtime`: contrato único de versión de Node del proyecto: versión soportada (24.23.0 LTS), `.nvmrc` por repositorio, `engines.node` en los manifiestos, paridad entre local y CI y política de actualización a futuras LTS.

### Modified Capabilities

- `ci/github-actions`: el requisito **Homogeneidad de runtime entre repositorios** pasa de exigir Node 22.x a exigir Node 24.23.0 en los tres frontends y en el CI del monorepo, manteniendo pnpm `10.17.1` y JDK 21 en el backend.

## Impact

- **Repos afectados (4)**: `TFG_UNIR-angular`, `TFG_UNIR-react`, `TFG_UNIR-vue3` y `TFG_UNIR-monorepo`. Son repos git independientes: cada uno recibe su PR y el monorepo sincroniza los punteros de submódulo al final.
- **Ficheros**: `.github/workflows/{node.js,tests,security,a11y,release}.yml` en los frontends, `.github/workflows/ci-simple.yml` en el monorepo, `package.json` de los tres frontends, nuevos `.nvmrc`, README/AGENTS/CONTRIBUTING y la guía raíz de trabajo.
- **Entorno local**: requiere `nvm install 24.23.0`, `nvm alias default 24.23.0` y `pnpm@10.17.1` instalado en esa versión.
- **Sin impacto** en código de aplicación, APIs, datos ni dependencias: el change no añade, sube ni baja paquetes, no regenera `pnpm-lock.yaml` y no altera los `overrides`/`allowBuilds` de `pnpm-workspace.yaml`. Tampoco cambia las imágenes `node:24-alpine` ya fijadas por digest.
- **Fuera de alcance**: alinear `@types/node` con la línea 24 (React `26.6.6`, Vue3 `^25.6.0`), que sí tocaría dependencias y lockfile. Queda registrado como seguimiento en `design.md`.
