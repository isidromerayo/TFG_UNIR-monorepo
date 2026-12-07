# Tasks

## 1. Limpieza de código muerto (NgModule)

- [x] 1.1 Borrar `src/app/app.module.ts` y verificar que no quedan referencias (`grep -rn "AppModule" angular/src` vacío salvo definiciones propias ya eliminadas); `pnpm run build` en verde
- [x] 1.2 Convertir `src/app/app-routing.module.ts` en `src/app/app.routes.ts` (sólo el array `routes`, sin la clase `AppRoutingModule`) y actualizar el import en `src/main.ts`; verificar `pnpm run build` y `pnpm run test-headless` (213 tests, 0 fallos)

## 2. Lazy loading de las 12 rutas

- [x] 2.1 Sustituir `component:` por `loadComponent:` (import dinámico) en las 12 rutas de `app.routes.ts`, preservando paths, `canActivate` en `mis-datos`/`mis-cursos`, redirect `'' → /home` y wildcard `**`; verificar `pnpm run build` (AOT valida los imports dinámicos) y `pnpm run test-headless`
- [x] 2.2 Verificar que el chunk inicial de producción no contiene los componentes enrutados: revisar la salida de `pnpm run build` (chunks por componente en `dist/` y `main.js` reducido sin violar el budget `initial: 1mb`)
- [x] 2.3 Añadir dos casos E2E en `cypress/e2e/spec.cy.ts` siguiendo el patrón `cy.intercept` existente: sin sesión, `cy.visit('/mis-cursos')` acaba en la vista de acceso (`/acceso`); y `cy.visit('/ruta-inexistente')` muestra la vista "no encontrado". Verificar que pasan con el dev server (`pnpm start` + `pnpm run cypress:run`)
- [x] 2.4 Ejecutar el E2E completo en verde: el caso `/curso/1` existente valida de paso el lazy load de una ruta de detalle, y `cy.visit('/')` el redirect raíz

## 3. Documentación y verificación final

- [x] 3.1 Actualizar `AGENTS.md` de angular (sección "Architecture notes"): quitar la nota de `app.module.ts` como código muerto, referirse a `app.routes.ts`, y corregir en la misma edición la descripción del bootstrap (hoy dice `provideHttpClient(withInterceptorsFromDi())` cuando `main.ts` usa `withInterceptors([authInterceptor, sesionInterceptor])` + `provideZoneChangeDetection`). Verificar con grep que ningún doc vivo referencia `app.module.ts`/`app-routing.module.ts` (los planes históricos en `docs/plans/` NO se reescriben)
- [x] 3.2 Ejecutar el checklist pre-commit completo y dejarlo en verde: `pnpm run lint` (sin errores nuevos), `pnpm run test-headless-cc` (branches ≥ 80%), `pnpm run verify` y `pnpm audit --prod` (0 vulnerabilidades)
- [x] 3.3 Cerrar el hallazgo post-verify del gate de SonarCloud "Coverage on New Code" (0%): añadir `src/app/app.routes.spec.ts` que fija el contrato de navegación (13 paths, guard en rutas privadas, redirect raíz) y ejecuta los 12 loaders `loadComponent`; verificar `pnpm run test-headless-cc` (217 tests, `app.routes.ts` 13/13 líneas en lcov). Alternativa de exclusiones en Sonar descartada por política del repo

## Workflow follow-up

- Crear el registro del plan en `angular/docs/plans/2026-12-07-angular-dead-code-lazy-routes.md` (política del proyecto: planes no triviales documentados).
- Validar el cambio con `openspec validate` antes de implementar.
- PR en `TFG_UNIR-angular` desde branch `refactor/dead-code-lazy-routes` (squash merge, Conventional Commits con el skill `codely-git-conventional_commit`); fusión sólo con TODOS los checks en verde.
- Tras el merge, pull de `main` y confirmar CI verde; el monorepo actualiza el puntero del submódulo (`update-submodules.yml`).
- Archivar el cambio OpenSpec (`openspec archive`) cuando la implementación esté completa y verificada.
