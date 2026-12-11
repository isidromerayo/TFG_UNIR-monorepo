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

### D1. Unidad de trabajo: 1 PR por proyecto con los commits de fase dentro de la rama
*(Decisión actualizada el 2026-12-10; la política original del plan era 1 PR por fase × proyecto.)*

Entrega: una rama `fix/ui-remediacion-wig-<proyecto>` por proyecto desde `main`, cuya historia conserva los commits por fase (F1–F6, Conventional Commits), más el PR docs del monorepo (F0/informes). Las fases siguieron ejecutándose encadenadas y con su evidencia por gate (pruebas, greps, a11y local), que era la función real de la división; la fusión, sin embargo, es un único PR por repo con squash (política del AGENTS.md), revisable commit a commit. Justificación del cambio: con todo el trabajo ya implementado y verificado junto, los gates intermedios solo añadirían tandas de CI repetidas; el riesgo de revert granular es bajo (sin migraciones ni API; el peor caso es visual y el plan ya lo admitía). Ramas intermedias `fix/ui-fN-*` se conservan localmente como referencia, no se pushan.

### D2. Menú móvil (M1/3.1): el componente es el único dueño del toggle; las clases vendor se conservan
Cada header sustituye los dos `<i>` clicables por dos `<button type="button" class="mobile-nav-toggle mobile-nav-show|hide">` (uno por icono, con el swap `d-none` ligado al estado del componente), cada uno con `aria-controls="navbar"`, `aria-expanded` reflejando el estado y `aria-label` Abrir/Cerrar menú. El handler del componente hace `preventDefault() + stopImmediatePropagation()`, alterna `body.mobile-nav-active` y guarda el booleano en el estado del propio componente (signal/`useState`/`ref`).

Verificado en la implementación (corrige la premisa de la primera versión de esta decisión): el `main.js` vendido binda los toggles dentro de un handler de `DOMContentLoaded` (`main.js:8,53-66`). En Angular y React el header todavía **no está montado** cuando corre ese handler (bootstrap/hidratación son posteriores), así que el vendor nunca binda el toggle — si el componente no lo gestionara, el menú móvil simplemente no existiría. En Vue el montaje ocurre durante la evaluación del bundle, antes de `DOMContentLoaded`, así que allí el vendor sí binda: el `stopImmediatePropagation` propio (listener anterior, mismo target) neutraliza el duplicado y garantiza un único dueño. Los otros handlers vendidos (`#navbar a` con hash y `.navbar .dropdown > a`, `main.js:72-99`) siguen intactos: los enlaces de este enrutado no llevan hash y los de menú de categoría tampoco, y los `<i class="mobile-nav-show/hide">` siguen presentes (ahora sobre los botones), por lo que `mobileNavShow`/`mobileNavHide` del vendor nunca son `null`. El cierre del panel al cambiar de ruta se gestiona en el componente (`NavigationEnd` en Angular, `asPath`/`fullPath` en React/Vue). Alternativas descartadas: edición de `main.js` (D7) y depender del vendor como dueño (roto en Angular/React, doble-toggle en Vue).

### D3. Verificación del skip-link sin suite e2e en Angular
Requisito "Skip-link y landmark main": se verifica con test de componente que asserta que el enlace "Saltar al contenido" es el primer nodo enfocable del documento renderizado + presencia de `#main` (`app.component.html`, `LayoutComponent.tsx`, `App.vue`), y comprobación manual documentada con captura del tabulador en el PR. pa11y/axe WCAG2AA no cubre skip-link: **no** se usa como verificador (ya advertido en el plan). Alternativa descartada: montar Playwright/Cypress e2e solo para esto — nuevo harness por un caso.

### D4. GSSP de React: helper único de fetch seguro
Un pequeño `utils/serverFetch.ts` (`fetchJsonOrNull(res)` o `res.ok ? json : null`) usado por los GSSP de `index`, `categoria/[id]` y `valoracion/[id]`, devolviendo `{ notFound: true }` ante 404 y props de error distinguible ante fallo de red. Nota verificada: `curso/[id].tsx` **no usa GSSP** — fetchea en cliente desde `useEffect` (ya comprueba `res.ok` en `:22-26`); su hueco (auntado en `What Changes`) se resuelve con un estado de error distinguible del 404 + enlace de retorno, sin `serverFetch`. Alternativa: copiar el `if (!res.ok)` en cada GSSP — repetición de la que el informe se queja.

### D5. Hydration del header (F1.8/F1.10)
`isLogin` pasa a estado inicial `false` + `useEffect` que lo sincroniza desde `getToken()`; el header se renderiza siempre y solo el bloque dinámico del menú usa el indicador de carga (patrón idéntico resuelve el layout-shift del "...Data Loading....."). Flash aceptado "Acceso→Privado" tras mount: preferible al mismatch de hidratación.

### D6. Helpers `Intl` por proyecto, testeables y sin duplicar
Angular: pipes standalone `formatoMoneda`/`formatoFecha`. React: `utils/format.ts`. Vue: `src/utils/format.ts`. Instancia `Intl.NumberFormat('es-ES',{style:'currency',currency:'EUR'})` memoizada a nivel de módulo. Los tests de F4 cubren 0, decimales y null/undefined. Alternativa considerada: librería de date-fns/dayjs — dependencia nueva sin necesidad (un locale fijo).

### D7. CSS: overrides propios documentados, nunca tocar vendor
Los fixes M13/F5 viven en `angular/src/styles.css`, `react/styles/globals.css`, `vue3/src/assets/{base,main}.css` con comentario por bloque indicando qué regla vendida compensa. Única excepción: dedupe/borrado de reglas muertas duplicadas en `globals.css` (React). Los `transition: all` del vendido que no se puedan compensar se declaran deuda en la descripción del PR de F5 (no se "arreglan" silenciando el grep).

### D8. TDD y gate de cobertura
Cada fix P0/P1 escribe primero su prueba (la tabla de "prueba verificable" del plan F1 y columna de verificación de F2–F5 son los criterios de aceptación de cada tarea). Los tests de F2/F3 que assertan copy se actualizan dentro de F4, no se dejan rotos entre fases.

## Risks / Trade-offs

- [El `main.js` vendido y el listener del componente comparten el click del toggle (D2)] → el orden está garantizado por binding: el vendor se bindea al cargar el script y el componente después, así que `aria-expanded` se lee con el estado ya alternado; la tarea F2.1 arranca verificando ese orden por proyecto (Angular/React script tag, Vue bundle).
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
