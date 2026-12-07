# Proposal

## Why

El arranque de la app es **standalone desde `main.ts`** (`bootstrapApplication` + `provideRouter(routes)`), pero el repo arrastra dos clases NgModule muertas: `AppModule` (`app.module.ts`, nadie lo importa) y `AppRoutingModule` (sólo el array `routes` exportado está vivo; la clase la importa únicamente el `AppModule` muerto). Ese código muerto ya ha causado confusión — el propio `AGENTS.md` de angular necesita una advertencia ("no añadas declarations ahí") para compensarlo. Además, las 12 rutas son **eager**: todos los componentes viajan en el chunk inicial aunque el usuario sólo visite una página. Es el momento porque el bootstrap standalone ya es el único camino vivo y Angular 22 soporta `loadComponent` como patrón estándar.

## What Changes

- **Borrado de `app.module.ts`**: clase `AppModule` muerta (declarations vacías, imports/providers que duplican los providers de `main.ts`).
- **`app-routing.module.ts` → `app.routes.ts`**: se elimina la clase `AppRoutingModule` (muerta) y queda sólo el array `routes`; `main.ts` actualiza su import.
- **Lazy loading de las 12 rutas**: cada componente enrutado pasa de `component:` a `loadComponent:` (import dinámico). El contrato de navegación no cambia: mismos paths, mismo `canActivate: [AutenticacionGuard]` en `mis-datos`/`mis-cursos`, mismo redirect `'' → /home` y mismo wildcard `** → NoEncontrado`. Los 12 componentes ya son standalone (verificado), así que no se toca ninguno.
- **Dos casos E2E nuevos** (guard sin sesión → `/acceso` y wildcard → "no encontrado"): el E2E existente sólo cubre `/` y `/curso/1`; sin ellos, los escenarios del delta de spec quedarían sin prueba ejecutable de routing completo.
- **Actualización de documentación**: `AGENTS.md` de angular (sección "Architecture notes" describe `app.module.ts` como código muerto, nombra `app-routing.module.ts` y su descripción del bootstrap está desactualizada).

Fuera de alcance: lazy loading en react/vue3 (cada frontend mantiene su estrategia; la asimetría en la comparativa del TFG se acepta de forma deliberada), cambios en guards/interceptores/servicios, refactor de estilo legacy (signals, control flow) en los componentes enrutados, y reescritura de planes históricos en `docs/plans/`.

## Capabilities

### New Capabilities

- `angular/routing`: tabla de rutas de la app Angular — paths, guards, redirects y carga diferida de componentes por ruta. Pertenecerán aquí los requisitos de navegación cuando la app evolucione (nuevas rutas, guards adicionales, estrategias de preload).

### Modified Capabilities

(none)

## Impact

- **Repo afectado (1)**: `TFG_UNIR-angular` (submódulo `angular/`). Cambio en PR propio (squash merge); el monorepo actualiza después el puntero del submódulo.
- **Ficheros**: `src/app/app.module.ts` (borrado), `src/app/app-routing.module.ts` (renombrado a `src/app/app.routes.ts` sin la clase NgModule), `src/main.ts` (import), `cypress/e2e/spec.cy.ts` (dos casos nuevos), `AGENTS.md` (architecture notes).
- **Riesgos**: bajos. Ningún test unitario importa las dos clases muertas (verificado); ninguna config (`angular.json`, `tsconfig.app.json`, karma, `.nycrc.json`, `sonar-project.properties`) referencia los ficheros renombrados/borrados (verificado). Los imports de los 12 componentes pasan a ser dinámicos: cualquier typo se detecta en `pnpm run build` (AOT), no en runtime.
- **Presupuestos de bundle**: `angular.json` fija `initial` en 1 MB (warning y error); el lazy loading **reduce** el chunk inicial, no hay riesgo de violar el budget.
- **Comparativa del TFG**: angular pasa a lazy loading mientras react/vue3 permanecen eager — decisión consciente del usuario (opción A), no una omisión.
- **Sin impacto** en backend, APIs, datos ni en los workflows de CI (no cambian gates; `pnpm run verify` sigue siendo el checklist pre-merge).
