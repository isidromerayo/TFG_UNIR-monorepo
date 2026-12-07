# Plan: Limpieza de NgModule muertos y lazy routes en Angular

**Fecha:** 2026-12-07
**Herramienta/modelo:** OpenCode (GLM-5.3)
**Estado:** Planificado (artefactos OpenSpec completos en `openspec/changes/angular-dead-code-lazy-routes/`; implementación pendiente de `/opsx-apply`)

---

## Decisiones ya tomadas (cerradas con el usuario)

| Decisión | Elección |
|---|---|
| Alcance del lazy loading | Opción A: las **12 rutas** con `loadComponent` (no sólo las privadas) |
| Fichero de rutas | `app-routing.module.ts` → `app.routes.ts` (sólo el array `routes`, sin clase NgModule) |
| Código muerto | Borrar `app.module.ts`; la clase `AppRoutingModule` también desaparece (sólo la importaba el módulo muerto) |
| Preload | Sin estrategia de preload — chunk inicial mínimo, propiedad "lazy" observable |
| Guards | `AutenticacionGuard` sigue eager (referencia de clase en `canActivate`) |
| Paridad del TFG | Asimetría aceptada: react/vue3 siguen eager; decisión consciente del usuario |

## Estado actual (verificado en el código, 2026-12-07)

- `main.ts` arranca standalone (`bootstrapApplication` + `provideRouter(routes)`); importa **sólo** el array `routes`.
- `AppModule` y la clase `AppRoutingModule` no tienen referencias vivas (grep sobre src/, configs, karma, cypress y coverage).
- Los **12 componentes enrutados ya son standalone** → `loadComponent` no toca ninguno.
- Budget de bundle `initial: 1 MB` en `angular.json`: el lazy loading lo reduce, no puede romperse.
- El E2E existente (`spec.cy.ts`) sólo cubre `/` (redirect raíz implícito) y `/curso/1`; ni guard ni 404 tienen prueba de routing completo → el plan añade **2 casos E2E nuevos** (hallazgo de la revisión; corregido en los artefactos).

## Fases (PR único en TFG_UNIR-angular, branch `refactor/dead-code-lazy-routes`)

### Fase 1 — Limpieza de código muerto
1. Borrar `src/app/app.module.ts` (verificar: grep sin referencias + `pnpm run build` en verde)
2. `app.routes.ts` sin clase NgModule + import actualizado en `main.ts` (verificar: build + 181 tests unitarios)

### Fase 2 — Lazy loading de las 12 rutas
1. `component:` → `loadComponent:` en `app.routes.ts`, preservando paths, `canActivate` de `mis-datos`/`mis-cursos`, redirect `'' → /home` y wildcard `**` (verificar: build AOT valida los imports dinámicos + tests)
2. Chunk inicial sin vistas: inspección de `dist/` (chunks por componente; budget intacto)
3. Dos casos E2E nuevos con el patrón `cy.intercept` existente: sin sesión `/mis-cursos` → `/acceso`; ruta inexistente → "no encontrado" (verificar: `pnpm start` + `pnpm run cypress:run` completo en verde)

### Fase 3 — Docs y verificación final
1. `AGENTS.md` de angular: architecture notes sin `app.module.ts`, referencias a `app.routes.ts` y corrección del bootstrap descrito (hoy desactualizado: `withInterceptorsFromDi` vs interceptores reales)
2. Checklist pre-commit: `pnpm run lint` (sin errores nuevos), `pnpm run test-headless-cc` (branches ≥ 80%), `pnpm run verify`, `pnpm audit --prod` (0 vulnerabilidades)

## Criterios de aceptación

Especificados como escenarios en `openspec/changes/angular-dead-code-lazy-routes/specs/angular/routing/spec.md` (carga diferida por ruta; contrato de navegación preservado). Tras el merge: pull de `main`, CI verde y actualización del puntero del submódulo (`update-submodules.yml`).

## Rollback

Revert del squash commit del PR (sin datos, APIs ni migraciones implicadas).
