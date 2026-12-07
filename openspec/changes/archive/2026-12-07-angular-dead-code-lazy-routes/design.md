# Design

## Context

Ver motivación en `proposal.md` (Why). Estado actual: `main.ts` arranca con `bootstrapApplication(AppComponent)` + `provideRouter(routes)`, importando **sólo** el array `routes` de `app-routing.module.ts`; `AppModule` y la clase `AppRoutingModule` no tienen referencias vivas (verificado por grep). Las 12 rutas son eager y **los 12 componentes enrutados son ya standalone** (verificado), lo que hace `loadComponent` un cambio confinado al fichero de rutas.

Restricciones del entorno: el gate pre-commit es `pnpm run verify` (tests, build AOT, typecheck de Cypress, `audit --prod`); la cobertura no admite nuevas exclusiones en `codeCoverageExclude`; ESLint 9 type-aware lintea todo el repo; el entorno local con pnpm 12 rompe `build`/`lint` (usar pnpm 10). El budget de bundle en `angular.json` es `initial: 1 MB` (warning y error).

## Goals / Non-Goals

**Goals:**

- Un único fichero de rutas (`app.routes.ts`) sin clases NgModule muertas.
- Las 12 rutas cargando su componente con `loadComponent`; chunk inicial mínimo.
- Cero cambio de comportamiento observable en la navegación.
- Cada escenario del delta de spec con una verificación ejecutable real (unit o E2E).

**Non-Goals:**

- `loadChildren` con ficheros de feature por dominio (reestructuración fuera de alcance).
- Estrategias de preload (`PreloadAllModules`).
- Modernizar el estilo legacy de los componentes enrutados (signals, control flow nativo, `inject()`).
- Lazy loading en react/vue3.
- Reescribir planes históricos en `docs/plans/` que mencionan `app.module.ts` (son registro, no docs vivos).

## Decisions

1. **`app.routes.ts` plano con el array `routes`** (frente a mantener un NgModule de rutas): `main.ts` ya consume `routes` vía `provideRouter`; la clase `AppRoutingModule` es el patrón pre-standalone y no aporta nada. El renombrado alinea el nombre del fichero con su contenido real (ya no es un module).
2. **`loadComponent` por ruta** (frente a `loadChildren` por feature): la app tiene 12 componentes sin estructura de features; `loadComponent` es mecánico (un solo fichero, un chunk por componente). `loadChildren` exigiría crear ficheros de feature y reorganizar imports — más riesgo sin beneficio en una app de este tamaño. La propiedad del escenario "chunk inicial sin componentes de rutas" se verifica **manualmente y de forma aceptada** tras cada build (grep sobre `dist/`: los textos de las vistas, p. ej. "Encuentra tu curso", no deben aparecer en `main-*.js`); no hay gate automatizado de chunks en CI por ahora — candidato futuro si se quiere cierre de brecha en el verify.
3. **Guard como referencia de clase eager** (`canActivate: [AutenticacionGuard]`): el guard es minúsculo y compartido por dos rutas; hacerlo lazy añade complejidad sin reducir el bundle de forma medible.
4. **Sin preloading strategy**: se prioriza el chunk inicial mínimo y que la propiedad "lazy" quede observable (objeto del TFG). `PreloadAllModules` (calentar la caché tras el primer paint) queda documentado como evolución posible, no como parte de este cambio.
5. **Wildcard y redirect coherentes**: `**` usa `loadComponent` como el resto de las rutas; `''` es `redirectTo` puro (sin componente, nada que cargar).
6. **Dos casos E2E nuevos en `cypress/e2e/spec.cy.ts`** para los escenarios de routing completo que hoy no cubre nadie: el E2E existente sólo visita `/` (redirect raíz implícito) y `/curso/1` (que además valida el lazy load de una ruta de detalle). La redirección del guard a `/acceso` sí tiene unit test (`autenticacion.guard.spec.ts`: sin token → `navigate(['/acceso'])`), pero el flujo end-to-end guard+router+y vista y el wildcard 404 no están cubiertos por ningún test. Se siguen el patrón existente (`cy.intercept` sin backend) y se cubren los dos escenarios del spec. Alternativa descartada: dejar la verificación en manual — haría el delta de spec no verificable.

## Risks / Trade-offs

- [Import dinámico con path erróneo → no falla hasta el build] → `pnpm run build` (AOT) resuelve todos los `import()` y es gate del checklist pre-commit.
- [Los E2E podrían asumir que todo va en el chunk inicial] → Cypress navega sobre el dev server, que sirve los chunks diferidos igual; los casos nuevos lo demuestran.
- [Cobertura Karma] → los specs importan los componentes directamente, no la tabla de rutas; `pnpm run test-headless-cc` debe seguir ≥ 80% branches (hoy 100%). Ninguna config de cobertura (`codeCoverageExclude`, `.nycrc.json`, `sonar-project.properties`) referencia los ficheros tocados (verificado).
- [Budget de bundle] → el cambio **reduce** el chunk inicial; el budget `initial: 1 MB` no puede romperse por esta vía.
- [Entorno local pnpm 12 rompe `build`/`lint` (TS2688)] → verificar con pnpm 10 o aplicar el fix documentado en `AGENTS.md` antes de ejecutar el checklist.
- [Asimetría en la comparativa del TFG (sólo angular pasa a lazy)] → decisión consciente (opción A, confirmada por el usuario), anotada en el proposal; react/vue3 pueden adoptarlo después en cambios propios si se desea paridad.

## Migration Plan

Un PR en `TFG_UNIR-angular` (branch `refactor/dead-code-lazy-routes`) que incluye: borrado de `app.module.ts`, conversión a `app.routes.ts`, lazy loading de las 12 rutas, los dos casos E2E y actualización de docs — todo junto para que `main` nunca tenga una mezcla a medias. Squash merge sólo con todos los checks en verde; después el monorepo actualiza el puntero del submódulo (`update-submodules.yml`). Rollback: revert del squash commit (sin datos ni APIs implicados).

## Open Questions

(none)
