# Design

## Context

Los tres frontends son la misma app triplicada desde la plantilla BootstrapMade: comparten `main.css` vendido y patrones de markup casi idénticos (ver informe §1, espejos M1–M15). Cada proyecto tiene su harness de test (Angular: Karma; React: Jest + Cypress component; Vue: Vitest + Cypress component) y gates comunes en CI (build, lint, Codacy ESLint9, Sonar con cobertura ≥ 80% branches, CodeQL, seguridad). El plan `docs/plans/2026-12-07-wig-remediacion-frontends.md` aporta la lista de fixes y verificadores mecánicos; este design fija las decisiones que el plan dejaba abiertas y el cómo se ejecuta. Ver `proposal.md` para el motivacional.

## Goals / Non-Goals

**Goals:**
- Cumplir los requisitos de `specs/frontend/ui-guidelines/spec.md` en los 3 proyectos con la misma decisión por hallazgo espejo (una solución, tres implementaciones equivalentes).
- Demostrar cada fix con un verificador mecánico (test o grep) archivado en el PR; el baseline F0 hace medible el delta.
- Cero regresiones: suites completas verdes, `pnpm a11y` por debajo del baseline, checks de CI todos en verde antes de cada merge.

**Non-Goals:**
- No se introduce framework de i18n/l10n (solo copy y `Intl` en `es-ES` fijo).
- No se edita CSS/JS vendor (`assets/**/main.css`, `main.js` de la plantilla, bootstrap, sweetalert2, boxicons): todo cambio va en la capa propia; lo no corregible sin tocar vendor queda registrado como deuda conocida.
- No hay cambios de backend, API, modelo de datos ni dependencias nuevas.
- No se rediseña la UI: se corrige la existente manteniendo el aspecto de la plantilla.

## Decisions

### D1. Unidad de trabajo: fase × proyecto, ramas encadenadas
1 rama + 1 PR por proyecto y fase (`fix/ui-f1-angular`, `fix/ui-f1-react`, …), squash + Conventional Commits. La rama de la fase N+1 se corta de `main` del proyecto **después** de fusionar la fase N (los tests de F3/F4 assertan DOM corregido en F1/F2). Los 3 proyectos avanzan en paralelo dentro de cada fase. Alternativa considerada: 1 PR por hallazgo (≈130 PRs) — descartada por sobrecosto de CI y revisión; 1 PR gigante por proyecto — descartado por imposible de revertir granularmente.

### D2. Menú móvil (M1/2.1): estado en el componente, vendor intacto
Cada header renderiza `<button type="button" class="mobile-nav-toggle" aria-label="Abrir menú" aria-expanded aria-controls="nav-menu">` y gestiona la apertura en el componente (Angular `@HostListener`/signal, React `useState`, Vue `ref`), alternando las mismas clases que el CSS vendido usa para mostrar/ocultar el panel (p. ej. `body.mobile-nav-active`, a verificar por proyecto en la tarea correspondiente). El listener de `main.js` sobre `.mobile-nav-toggle` queda redundante pero inofensivo (mismo efecto idempotente sobre la clase); si se observa doble-toggle, se mueve el `aria-controls` a un wrapper propio sin la clase vendor. Alternativa descartada: dejar el toggle en `main.js` y "adaptar" el `<i>` — mantiene el estado fuera del componente, hace el menu no testeable en unit y reproduce el bug en cualquier refactor del bundle.

### D3. Verificación del skip-link sin suite e2e en Angular
Requisito "Skip-link y landmark main": se verifica con test de componente que asserta que el enlace "Saltar al contenido" es el primer nodo enfocable del documento renderizado + presencia de `#main` (`app.component.html`, `LayoutComponent.tsx`, `App.vue`), y comprobación manual documentada con captura del tabulador en el PR. pa11y/axe WCAG2AA no cubre skip-link: **no** se usa como verificador (ya advertido en el plan). Alternativa descartada: montar Playwright/Cypress e2e solo para esto — nuevo harness por un caso.

### D4. GSSP de React: helper único de fetch seguro
Un pequeño `utils/serverFetch.ts` (`fetchJsonOrNull(res)` o `res.ok ? json : null`) usado por `index`, `categoria/[id]`, `valoracion/[id]` y `curso/[id]`, devolviendo `{ notFound: true }` ante 404 y props de error distinguible ante fallo de red (cubre el hueco del plan en `curso/[id].tsx`, añadido en `What Changes`). Alternativa: copiar el `if (!res.ok)` en cada página — repetición de la que el informe se queja.

### D5. Hydration del header (F1.8/F1.10)
`isLogin` pasa a estado inicial `false` + `useEffect` que lo sincroniza desde `getToken()`; el header se renderiza siempre y solo el bloque dinámico del menú usa el indicador de carga (patrón idéntico resuelve el layout-shift del "...Data Loading....."). Flash aceptado "Acceso→Privado" tras mount: preferible al mismatch de hidratación.

### D6. Helpers `Intl` por proyecto, testeables y sin duplicar
Angular: pipes standalone `formatoMoneda`/`formatoFecha`. React: `utils/format.ts`. Vue: `src/utils/format.ts`. Instancia `Intl.NumberFormat('es-ES',{style:'currency',currency:'EUR'})` memoizada a nivel de módulo. Los tests de F4 cubren 0, decimales y null/undefined. Alternativa considerada: librería de date-fns/dayjs — dependencia nueva sin necesidad (un locale fijo).

### D7. CSS: overrides propios documentados, nunca tocar vendor
Los fixes M13/F5 viven en `angular/src/styles.css`, `react/styles/globals.css`, `vue3/src/assets/{base,main}.css` con comentario por bloque indicando qué regla vendida compensa. Única excepción: dedupe/borrado de reglas muertas duplicadas en `globals.css` (React). Los `transition: all` del vendido que no se puedan compensar se declaran deuda en la descripción del PR de F5 (no se "arreglan" silenciando el grep).

### D8. TDD y gate de cobertura
Cada fix P0/P1 escribe primero su prueba (la tabla de "prueba verificable" del plan F1 y columna de verificación de F2–F5 son los criterios de aceptación de cada tarea). Los tests de F2/F3 que assertan copy se actualizan dentro de F4, no se dejan rotos entre fases.

## Risks / Trade-offs

- [El `main.js` vendido puede interferir con el toggle propio (D2)] → la tarea de F2.1 por proyecto arranca con inspección del listener vendor; el fallback (wrapper sin clase vendor) está descrito en D2 y es una línea de markup.
- [pa11y en CI con BD vacía (PoC declarada en AGENTS.md)] → el gate de a11y es la corrida **local** con `backend/scripts/podman-pod.sh start` (datos locales), archivada como diff de informes en el PR; el workflow semanal es informativo.
- [Fix de hidratación (D5) provoca flash visible] → aceptado explícitamente; mitigado renderizando el menú privado solo post-mount.
- [15 PRs secuenciales generan espera entre fases] → el paralelismo entre proyectos acota el wall-clock; F4 y F5 pueden solaparse tras F3 si no tocan los mismos ficheros por proyecto.
- [Los greps de baseline pueden divergir entre proyectos (rutas distintas)] → los comandos exactos por proyecto están en F0 del plan y se copian en `tasks.md`; los conteos se registran al cerrar F0.
- [Regresión visual en F5 (overrides, reduced-motion)] → captura manual adjunta al PR; rollback trivial (revert del squash).

## Migration Plan

Orden por proyecto: F0 (docs, 1 PR) → F1 → F2 → F3 → F4 → F5. Tras cada merge: actualizar puntero de submódulo (`update-submodules.yml`), CI del monorepo en verde, y registrar el avance en `tasks.md` de este change. Rollback: revert del commit squash del PR afectado + restaurar puntero de submódulo; no hay migraciones de datos ni cambios de API (el único riesgo de revert es visual, acotado a F5).

## Open Questions

- Valores exactos de `<meta name="theme-color">` por tema (fondo real de header/footer): se deciden en F5.1 con la captura visual del PR.
- En Angular, si conviene `visually-hidden` o label visible en los campos de acceso (F2.5): decide la implementación de la tarea según cómo queda el diseño con `form-label` visible; ambas opciones cumplen el requisito de spec.
