# Change: Adoptar Node 24.24.0 como runtime coordinado

## Why

La imagen publicada de `frontend-react-tfg` (release v0.3.3, 2026-12-18) ya corre sobre `node:24-alpine` con Node **24.24.0** (fix de los 4 CVEs HIGH CVE-2026-143941/143942/143943/143948 de la 24.23.0). El CI de los cuatro repositorios sigue fijando **24.23.0**, de modo que el runtime de build/test difiere del runtime de despliegue y la spec vigente (`toolchain/node-runtime`) obliga a una versión con CVEs parcheados. Se adopta el nuevo parche LTS Krypton de forma coordinada, como exige el requisito de actualización coordinada.

## What Changes

- Subir la versión de Node de **24.23.0** a **24.24.0** (mismo LTS Krypton, parche de seguridad) en:
  - `node-version` de todos los jobs que configuran Node en los workflows de angular, react, vue3 y del monorepo (`ci-simple.yml`).
  - `.nvmrc` de los cuatro repositorios.
  - Documentación vigente (README, AGENTS, guías) que fija la versión exacta.
- **No se modifica** `engines.node`: el rango declarado `>=24.23.0 <25` ya admite 24.24.0; la spec cambia para reflejar la nueva versión base y el `.nvmrc` exacto.
- **No se modifican** dependencias ni `pnpm-lock.yaml` (requisito vigente "La migración de runtime no altera las dependencias").

## Capabilities

### Modified Capabilities

- `toolchain/node-runtime` — cambia la versión exacta que los requisitos fijan (24.23.0 → 24.24.0) en los cuatro escenarios: CI, local, `.nvmrc`/`.nvmrc` raíz y documentación. Los requisitos de no alterar dependencias y de actualización coordinada se mantienen textualmente.

## Impact

- Workflows: `.github/workflows/*.yml` de los tres frontends (~9 líneas por repo) y `.github/workflows/ci-simple.yml` del monorepo (4 líneas).
- Ficheros: `.nvmrc` ×4, `AGENTS.md`/`README.md`/`docs/accessibility.md` que citan 24.23.0.
- Submódulos: los punteros del monorepo quedarán atrasados respecto a los cambios de CI de los frontends; la actualización de punteros se hará con el flujo habitual (`scripts/update-all.sh` o PR de submódulos) y queda fuera de este change.
- Sin cambios de dependencias, lockfiles ni overrides.
