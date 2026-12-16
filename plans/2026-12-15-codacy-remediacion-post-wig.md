# Plan: Remediación de hallazgos Codacy post-Web Interface Guidelines (frontends)

**Creado:** 2026-12-15 · **Estado:** ✅ Ejecutado y verificado (2026-12-16) · **Ámbito:** `angular/`, `react/`, `vue3/` + configuración Codacy

> **Resultado (2026-12-16):**
> - **React**: PR [#335](https://github.com/isidromerayo/TFG_UNIR-react/pull/335) fusionada (squash `c1d0b6c`). Codacy PR: 0 issues, complejidad +4 (métrica), duplicación **−12**. Reanálisis de `main`: desaparecen los 3 MethodLength (`HeaderComponent` 70→18, `CursoPage` 52→35, `Registro` 53→26 NLOC; todos los métodos ≤ 50). Gates locales: lint, 30 suites/203 tests Jest con umbrales, 16 Cypress component, build.
> - **Vue3**: PR [#351](https://github.com/isidromerayo/TFG_UNIR-vue3/pull/351) fusionada (squash `cc103ba`). Codacy PR: 0 issues (1 resuelto), duplicación **−13**. Reanálisis de `main`: desaparecen `createRouter` (84→5 NLOC) y el test de `BusquedaComponent` (52→<50). Gates locales: lint, type-check, 24 ficheros/148 tests Vitest, cobertura 93.75/88.4/86.02/93.63, 3 Cypress component, build.
> - **§4 lockfile**: la Cloud CLI (`ignore-rules`) confirma que Codacy lee los ignores de `.codacy.yaml` (`exclude_paths`), no de la UI: se añadió `pnpm-lock.yaml` con PRs mínimas React [#336](https://github.com/isidromerayo/TFG_UNIR-react/pull/336), Vue3 [#352](https://github.com/isidromerayo/TFG_UNIR-vue3/pull/352) y Angular [#346](https://github.com/isidromerayo/TFG_UNIR-angular/pull/346), las tres fusionadas. `main` reanalizado en los 3 repos: **0 issues Medium de Complexity** (el del lockfile desaparece).
> - **Angular**: sin cambios de código, como estaba planificado (8 issues Medium BestPractice pre-existentes documentados, fuera de alcance).

## Contexto

Las tres PRs de remediación de Web Interface Guidelines ya están fusionadas en `main`:

- Angular [#343](https://github.com/isidromerayo/TFG_UNIR-angular/pull/343) → `e649960` (11-dic)
- React [#332](https://github.com/isidromerayo/TFG_UNIR-react/pull/332) → `3fd584a` (12-dic)
- Vue3 [#347](https://github.com/isidromerayo/TFG_UNIR-vue3/pull/347) → `9ac7db2` (12-dic)

Contrato: [`openspec/specs/frontend/ui-guidelines/spec.md`](../openspec/specs/frontend/ui-guidelines/spec.md) (NO se modifica; los refactors deben preservar todos sus escenarios).

Ningún job de PR falló: los checks de Codacy eran informativos y las métricas de PR (complejidad
`+138` en Angular, `+91` en Vue3; duplicaciones en tests) no bloquean. Lo que sí quedó como
**issues abiertos en `main`** (patrón MethodLength, límite 50 LOC):

| Repo | Issue (Medium) | Fichero | ¿Origen PR WIG? |
|------|----------------|---------|-----------------|
| React | `HeaderComponent` 70 LOC | `react/components/HeaderComponent.tsx:14` | Sí |
| React | `CursoPage` 52 LOC | `react/pages/curso/[id].tsx:12` | Sí |
| React | `Registro` 53 LOC | `react/pages/registro.tsx:25` | Sí |
| React | Minor `rule-empty-line-before` | `react/styles/globals.css:91` | Sí |
| Vue3 | `createRouter` 84 LOC | `vue3/src/router/index.ts:18` | No (pre-existente) |
| Vue3 | test anónimo 52 LOC | `vue3/tests/unit/componentes/BusquedaComponent.spec.ts:159` | No (pre-existente: el test es de jul-2025; la PR tocó el componente `.vue`, no el spec) |
| Los 3 | `pnpm-lock.yaml` 7.6k–8.4k LOC | — | Ruido de config |

Duplicaciones (métrica de PR, clones entre ficheros de test):

- **React**: `+14` en `__tests__/component/HeaderComponent.spec.tsx`, `+7` en
  `__tests__/pages/valoracion.spec.tsx`, `+3` en `HeaderSubmenus.spec.tsx`, `+2` en
  `cypress/component/HeaderComponent.cy.tsx` → boilerplate `jest.mock` de `next/router`,
  `next/link`, `next/image`, `utils/logger`, `utils/api`, `services`, `sweetalert2` repetido
  entre ficheros.
- **Vue3**: `+8` en specs (`MisCursosComponent.spec` +4, `MisDatosComponent.spec` +2,
  `Categoria`/`Categorias` +1 c/u) → repetición del `mount(..., { global: { stubs: { 'router-link',
  RouterLink } } })` y de la siembra de `localStorage` (`TOKEN`/`USER`).
- **Angular**: duplicación **−3** (no hay nada que arreglar; los +138 de complejidad son métrica
  sin patrón violado).

Alcance acordado: **Fase A (issues reales) + Fase B (duplicaciones en código, no silenciarlas) +
exclusión de `pnpm-lock.yaml`**; `createRouter` entra en la PR de Vue3; Angular sin cambios de código.

## PR 1 — React (`isidromerayo/TFG_UNIR-react`)

Rama: `refactor/codacy-complexity-duplication` desde `main`.

### 1.1 Bajar `HeaderComponent` de 70 LOC (preservar escenarios F2.1/D5 del spec)

Extraer dos hooks:

- `useMenuCategorias()`: todo el bloque `useEffect(fetchData)` — `api.get('categorias', …)`,
  validación `response.data?._embedded?.categorias`, `logger.warn/error`, `setLoading`.
  Devuelve `{ categorias, loading }`.
- `useMenuMovil(asPath)`: estado `navAbierto` + `subabierto`, `toggleNav` (body class
  `mobile-nav-active`, `stopImmediatePropagation`), `toggleSubmenu` (`matchMedia max-width:1279px`,
  `preventDefault`), cierre al cambiar de ruta. Devuelve estado + handlers.

`HeaderComponent` queda como composición del markup (< 50 LOC). Importante: el primer render NO
puede leer `localStorage` (hydration mismatch, requirement del spec); mantener `isLogin`
sincronizado post-mount como está. Los ficheros nuevos de hooks deben caer dentro del
`collectCoverageFrom` de `jest.config.js` (hoy cubre `components/`, `utils/`, `services/`,
`store/`… pero NO un futuro `hooks/`): ubicarlos en `utils/` o añadir el glob, o el código
productivo saldría de la medición y los `coverageThreshold` (global y por-fichero de
`components/**`) dejarían de ser comparables.

### 1.2 Bajar `Registro` de 53 LOC

Extraer el guard F3.6 (`beforeunload` con `isDirty`) a un hook reutilizable, p. ej.
`useCambiosPendientes(isDirty)`; el resto del formulario intacto.

### 1.3 Bajar `CursoPage` de 52 LOC

Particionar el JSX en subcomponentes de presentación (`components/curso/…`, p. ej. ficha del curso
y bloque de valoraciones). NO tocar `getServerSideProps` ni `utils/serverFetch.ts` (integridad SSR,
otro requirement del spec).

### 1.4 Stylelint

Añadir la línea en blanco que falta antes de `.error-form` en `styles/globals.css:91`.

### 1.5 Deduplicar tests

- Centralizar los `jest.mock` compartidos con un helper explícito, **no** con `__mocks__/` raíz:
  una carpeta `__mocks__/` adyacente a `node_modules` se aplica automáticamente a TODAS las suites
  (efectos colaterales en specs de páginas que no declaraban el mock), y para módulos propios
  (`utils/api`, `services`, `utils/logger`) exigiría `__mocks__` adyacente al módulo y seguiría
  requiriendo `jest.mock(ruta)` en cada spec.
- Opción elegida: `__tests__/support/mocks.ts` exportando las factory functions (`mockNextRouter`,
  `mockNextLink`, `mockNextImage`, `mockLogger`, `mockApi`, `mockServices`, `mockSwal`) y en cada
  spec `jest.mock('next/router', () => require('../support/mocks').mockNextRouter())` — una línea
  por módulo en lugar del bloque duplicado de ~60 LOC; eliminar ese bloque de
  `HeaderComponent.spec.tsx`, `HeaderSubmenus.spec.tsx` y `valoracion.spec.tsx`.
- Mantener `jest.clearAllMocks()` en el `beforeEach` de cada describe (los mocks pasan a ser
  módulos compartidos y no se resetean solos entre suites).
- Cypress (`+2` en `cypress/component/HeaderComponent.cy.tsx`): extraer los stubs repetidos a
  `cypress/support/component-stubs.ts`.

### 1.6 Gate + PR

`pnpm lint && pnpm test-headless && pnpm cypress:component && pnpm build`. Commits:
`refactor(ui): …` + `test: …`. PR squash.

## PR 2 — Vue3 (`isidromerayo/TFG_UNIR-vue3`)

Rama: `refactor/codacy-duplicacion-complejidad` desde `main`.

### 2.1 `createRouter` (84 LOC → < 50)

Extraer el array de rutas (13 `path:` en `index.ts`) a `src/router/routes.ts`; `index.ts` queda
con `createVueRouter({ history, routes })` y guards. Sin cambio de comportamiento de navegación:
`tests/unit/router/router.spec.ts` (ya en `main`) es el test que debe seguir en verde tal cual.

### 2.2 Test de 52 LOC en `BusquedaComponent.spec.ts` (pre-existente, como `createRouter`)

Particionar el `it('maneja correctamente cuando no hay resultados…')` (creado en jul-2025; la PR WIG
no tocó este spec) en 2–3 `it` con aserciones atómicas (mismo cubrimiento). Entra por decisión de
alcance: limpiar `main` de MethodLength, no solo lo introducido por WIG.

### 2.3 Deduplicar specs (+8)

Crear `tests/unit/support/`:

- `montar(Componente, { props, slots })` → aplica el `global.stubs` estándar (`'router-link'` y
  `RouterLink` con template `<a><slot /></a>`).
- `conSesion(usuario)` → `localStorage.setItem(TOKEN, …)` + `setItem(USER, JSON.stringify(…))`.

Sustituir los bloques clonados en `MisCursosComponent.spec.ts`, `MisDatosComponent.spec.ts`,
`CategoriaComponent.spec.ts`, `CategoriasComponent.spec.ts` (y demás que usen el patrón).

### 2.4 Gate + PR

`pnpm lint && pnpm type-check && pnpm test-headless && pnpm cypress:component && pnpm build`.
Commits: `refactor(router): …` + `test: …`. PR squash.

## Angular (`isidromerayo/TFG_UNIR-angular`)

**Sin cambios de código en este plan.** 0 issues de Complexity/Duplication en `main` (duplicación
−3; los +138 de complejidad son métrica informativa sin patrón violado). Ojo: `main` de Angular
**sí tiene 8 issues Medium BestPractice pre-existentes** (no de la PR WIG), fuera de este alcance
salvo decisión tuya: 4 `declaration-no-important` (3 en `src/styles.css:25,33,144` — capa propia,
previos a la PR; 1 en `src/assets/css/main.css:279` — vendor) y 4 "Multiple headings with the same
content" en docs (`SECURITY_AUDIT_ANALYSIS.md` x4, `.agents/skills/wcag/SKILL.md`). Solo la
limpieza de config (§4). Descartado por acuerdo: trocear `header.component.ts` (+18) por
consistencia.

## §4 — Configuración Codacy (3 repos)

- Excluir `pnpm-lock.yaml` del análisis. **Mecanismo real**: los 3 frontends tienen `.codacy.yaml`
  y la Cloud CLI (`ignore-rules`) avisa de que con fichero de configuración presente los ignores
  salen de `exclude_paths` (no de la UI). Se añadió `- pnpm-lock.yaml` a `exclude_paths` junto a
  `.github/workflows/**` en PRs mínimas por repo. Elimina el issue Medium perpetuo de los tres.
- **No** silenciar duplicación/complejidad en test paths: se arreglan en código (Fase B).
  Reconsiderar solo si tras la remediación quedan clones estructurales inevitables.
- Herramienta: `PATH=$HOME/.nvm/versions/node/v24.23.0/bin` +
  `pnpm dlx @codacy/codacy-cloud-cli` (credenciales en `~/.codacy/credentials`).

## §5 — Verificación end-to-end

1. Antes de cada PR: `codacy pull-request gh isidromerayo <repo> <n> --reanalyze-and-wait` →
   0 issues nuevos de complejidad, delta de duplicación ≤ 0.
2. Tras fusión: `codacy repository gh isidromerayo <repo> --reanalyze-and-wait` → los issues
   MethodLength de `main` desaparecen (React: 3; Vue3: 2).
3. Ningún escenario del spec regresó: las suites que escribieron las PRs WIG (aria-expanded,
   skip-link, empty/loading/error, hydration) no se modifican en sus aserciones, solo en su
   plumbing de mocks.
4. Los reworks de tests no deben bajar la cobertura. No hay check Sonar en los tres frontends
   (los workflows son pipeline/tests/codeql/security/sca/a11y): el gate de cobertura es el de la
   propia suite — React `coverageThreshold` de Jest (global 45/59/63/63 + por-fichero en
   `components/**`), Angular `test-headless-cc` (branches ≥80%) y Vue3 `thresholds` de Vitest —
   y se comprueba en local con el gate de cada proyecto.
5. Nota de atribución: `pages/registro.tsx` (React) creció 134→154 líneas en la PR WIG (+31/−11,
   guard F3.6) y cruzó el umbral en el análisis de `main`; el issue de `registro` no apareció en
   la anotación de la PR pero el origen es la PR. Todo lo demás de la tabla está verificado.

## Orden de ejecución

React (mayor impacto: 4 issues) → Vue3 (2 issues + clones) → config `pnpm-lock` (3 repos: cambio
en la UI de Codacy, **no lleva PR ni commit**; verificar con reanálisis y, si la UI no permite
excluir el fichero, valorar `.codacyignore`/exclusión del patrón como alternativa). Angular: solo
config.

## Riesgos

- Centralizar mocks puede cambiar la semántica de reset entre suites → mantener `clearAllMocks` y
  ejecutar las suites completas, no solo las afectadas.
- El refactor de `HeaderComponent` toca el punto más delicado del spec (hidratación + teclado) →
  no reescribir tests de contrato; si alguno falla, es una regresión del refactor, se corrige el
  refactor.
- La exclusión de `pnpm-lock.yaml` puede no aplicarse hasta el siguiente análisis (la config de
  Codacy no es instantánea) → verificar en la re-análisis de `main`.
