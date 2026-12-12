# Tasks

## 1. F0 — Baseline (PR docs-only `chore/ui-baseline`)

- [x] 1.1 Ejecutar `./scripts/a11y-audit.sh` (backend en :8080 via `backend/scripts/podman-pod.sh start`) y archivar los informes HTML de `reports/a11y/` en `docs/reviews/baseline-2026-12-07/`; verificación: 3 informes presentes con conteo total de issues registrado en este change
- [x] 1.2 Archivar los conteos de las suites de los 3 proyectos (test total/pasando por proyecto: `pnpm run test-headless`, `pnpm test-headless`, `pnpm test-headless`) en `docs/reviews/baseline-2026-12-07/suites.md`; verificación: fichero commiteado con fechas y comandos
- [x] 1.3 Ejecutar los greps de baseline del plan F0.2 (patrones a eliminar: `...`, `sr-only`, `mobile-nav-toggle`, `<h1` en header, `lang="en"`, `transition: all`/`outline: none` en capa propia; reglas ausentes: `Intl.`, `prefers-reduced-motion`/`overscroll-behavior`/`touch-action`/`color-scheme`/`theme-color`/`safe-area-inset`) y guardar salidas en `docs/reviews/baseline-2026-12-07/greps.md`; verificación: cada grep con su conteo inicial registrado y los conteos copiados en la sección "Criterio de salida" del plan
- [x] 1.4 Crear PR docs-only con el baseline (squash, Conventional Commits `chore(docs):`) y fusionar con todos los checks en verde; verificación: PR fusionado en el monorepo y puntero de docs actualizado → consolidado en PR #50 (`docs(wig): change OpenSpec, baseline F0 y re-auditoría…`), fusionado squash en main `e10293f` con checks en verde

## 2. F1 — P0: bugs funcionales, crashes y hydration

Prueba nueva **primero** en cada fix (TDD; ver `design.md` D8). Ramas `fix/ui-f1-{angular,react,vue3}`.

- [x] 2.1 **Vue** `CategoriaComponent.vue:20`: `length < 0` → `length === 0`; verificación: Vitest — lista vacía renderiza "Sin cursos en esta categoría", con cursos no la renderiza
- [x] 2.2 **Vue** `MisCursosComponent.vue`: implementar sección (lista de cursos del usuario, empty state "No tienes cursos", CTA a `/acceso` sin sesión; borrar código muerto `isLogin`/`usuario` si pasa a ser computado); verificación: Vitest — sin sesión → CTA; sesión sin cursos → empty state
- [x] 2.3 **Vue** `MisDatosComponent.vue:21`: guard de `JSON.parse(getUser())` + estado "sin sesión" con enlace `/acceso`; verificación: Vitest — `getUser()` null no lanza y muestra el enlace
- [x] 2.4 **Vue** `ValoracionComponent.vue:9`: guard `v-if="valoracion"` en bloque fecha/puntuación; verificación: Vitest — antes de resolver no hay "undefined" en el DOM
- [x] 2.5 **Vue** `CursoComponent.vue:44-46`: estado de error en fetch fallido (mensaje + retry/next step, fin de "Cargando…" permanente); verificación: Vitest — mock fetch reject muestra texto de error y no "Cargando"
- [x] 2.6 **Vue** `acceso:46`/`header:85`: `location.replace` → `router.replace`, y `router.push` flotante con `void`/`await` (S9383); verificación: Vitest con router mock — se llama `replace`, sin recarga; lint/Sonar sin S9383 en ficheros tocados
- [x] 2.7 **Angular** `slider.component.ts:20-22`: guard `if (!query.trim()) return` + `type="search"` en el input; verificación: spec — query vacío no navega
- [x] 2.8 **Angular** `mis-datos.component.html:5-7`: null-guard de `usuario` + estado "sin sesión" + pares etiqueta/valor en `<dl>`; verificación: spec — `getUser()` null no lanza y muestra empty state
- [x] 2.9 **Angular** hueco del plan: eliminar `<div class="row gy-4">` vacío en `slider.component.html:17-19` (markup muerto); verificación: grep del selector vacío → 0 y `pnpm run build` sin cambios de template roto
- [x] 2.10 **React** `HeaderComponent.tsx:70`: `getToken()` fuera del render (estado inicial neutro + `useEffect`, diseño D5); verificación: Jest — primer render coincide con markup SSR; Cypress component — "Privado" aparece tras hidratar
- [x] 2.11 **React** `HeaderComponent.tsx:79-80`: header siempre renderizado, loading solo en el bloque dinámico (D5; en F6 anunciado por `<output>`, papel status implícito — Sonar S6819); verificación: test — con `loading=true` el `<nav>` sigue en el DOM
- [x] 2.12 **React** errores de datos: crear `utils/serverFetch.ts` (D4) y validar `res.ok` en los GSSP de `categoria/[id].tsx:71-75` y `valoracion/[id].tsx:57-63` (404 → `notFound`, fallo de red → props de error); **hueco del plan** `curso/[id].tsx` — fetch cliente en `useEffect:22-26`, sin GSSP y con `res.ok` ya presente: distinguir fallo de red de 404 en un estado de error + enlace de retorno; verificación: Jest con fetch mock — 404 → `notFound`/"no encontrado", error de red → mensaje de error con enlace, sin crash
- [x] 2.13 **React** promesas flotantes en `acceso.tsx:40`, `registro.tsx:55`, `carrito.tsx:41,50`, `HeaderComponent.tsx:76`: `await`/`void` (S9383); verificación: lint/Sonar sin S9383 en ficheros tocados
- [x] 2.14 Gate F1 (evidencia local completada; fusión consolidada en 9.1–9.3): transversales en verde por proyecto (lint, tests, build), `pnpm a11y` local sin nuevas issues vs baseline; la apertura/fusión de PRs pasa al grupo 9 (1 PR por proyecto): [histórico: 2.14 Gate F1: abrir y fusionar los 3 PRs `fix/ui-f1-*` con transversales e…]

## 3. F2 — P1: accesibilidad estructural

Fix espejo en los 3 proyectos salvo indicación. Ramas `fix/ui-f2-*`; se cortan de `main` tras fusionar F1 (D1).

- [x] 3.1 Hamburguesa → dos `<button class="mobile-nav-toggle mobile-nav-show|hide">` (D2: el componente es el único dueño del toggle — el vendor no binda en Angular/React porque el header aún no está montado en DOMContentLoaded; `stopImmediatePropagation` neutraliza el duplicado en Vue; sin editar `main.js`; cierre del panel al cambiar de ruta); verificación: test de componente ×3 — es BUTTON, `aria-expanded` alterna en click; tab+Enter abre el menú
- [x] 3.2 Jerarquía de encabezados: logo `<h1>`→`<span>`, quitar `<h1>` del header, exactamente 1 `<h1>` por ruta (promocionar titular del hero; en Vue el `<h2>` del `SliderComponent.vue:7` pasa a `<h1>`, secciones `<h2>`, h4→`<h3>`); verificación: grep `<h1` en headers → 0; test por ruta ×3 con ≤1 `h1` y orden de headings
- [x] 3.3 Enlace carrito: texto visible fuera del `<i aria-hidden>`, quitar `title="carito de la compra"`; verificación: test ×3 — accessible name del link === "Carrito"
- [x] 3.4 `aria-hidden="true"` en todos los iconos decorativos (lista M5 del informe); verificación: grep `<i class="bi` sin `aria-hidden` → 0 en templates de los 3
- [x] 3.5 **Angular** `sr-only` → `visually-hidden` o label visible con `form-label` (open question de diseño: decide la tarea según el render); verificación: grep `sr-only` → 0; spec — cada control tiene label asociado
- [x] 3.6 Dropdowns de escritorio accesibles por foco: override propio en capa propia (`.navbar .dropdown:focus-within>ul { opacity:1; visibility:visible; top:100% }` + nivel análogo de submenú) ×3 (D7); verificación: test de componente ×3 — foco en el enlace padre revela el submenu; grep de selectores duplicados en vendor → sin cambios en ficheros vendidos
- [x] 3.7 Skip-link "Saltar al contenido" → `#main` en los 3 (Vue: envolver `RouterView` en `<main id="main">`) + `scroll-margin-top` global por el `fixed-top` (D3); verificación: test de componente ×3 — skip-link es el primer enfocable del documento y apunta a `#main`; captura manual del tabulador adjunta al PR (pa11y NO es verificador aquí)
- [x] 3.8 Loading anunciado: sustituir "...Data Loading....." (React×7) y "Cargando..." Angular por "Cargando…" (en F6 sobre `<output>`, papel status implícito; Sonar S6819); en React el loading no borra el layout; verificación: grep `Data Loading` → 0; test — nodo de estado presente
- [x] 3.9 Errores 404/error: quitar `<pre>` (los 3) + enlace "Volver al inicio"; logout → `<button>` + confirmación Swal (los 3, espejo M7); verificación: test ×3 — 404 tiene link a `/`; logout emite confirmación antes de limpiar sesión
- [x] 3.10 **React** `globals.css:100-103` `.error-form`: color con contraste ≥ 4.5:1 + icono/texto (no solo color); verificación: `pnpm a11y` sin hallazgo de contraste en ficheros tocados
- [x] 3.11 Focus-visible: override propio que devuelve anillo a `.hero form .form-control:focus-visible` y a `a`/`button` propios (×3, D7; líneas vendidas ~1753-1769); verificación: Cypress/pa11y con foco de teclado muestra anillo; grep `outline: none` sin `:focus-visible` replacement → 0 en diffs
- [x] 3.12 Carrito (los 3): borrar línea con confirmación Swal (coherente con 3.9) o ventana de undo, label "Quitar del carrito {título}"; verificación: test — click borrar no muta el store hasta confirmar
- [x] 3.13 Empty/loading/error states restantes (M14): Angular `categorias.component.html:3`+ts:24 y `home.component.html:9,30,50`; React `index.tsx:35-40` y `categorias.tsx:41-53`; Vue `HomeComponent.vue:33-43,52-64` y `CategoriasComponent.vue:4-13`; verificación: spec/test ×3 por fichero — lista vacía → empty state; reject → error con acción
- [x] 3.14 Gate F2 (evidencia local completada; fusión consolidada en 9.1–9.3): greps 3.4/3.5/3.8 en cero y `pnpm a11y` local sin regresión (informes en `docs/reviews/baseline-2026-12-07/f2-a11y/`); apertura/fusión pasa al grupo 9: [histórico: 3.14 Gate F2: 3 PRs `fix/ui-f2-*` fusionados con transversales en verde +…]

## 4. F3 — P2: formularios

- [x] 4.1 `autocomplete` en todos los campos (×3): login `username`/`current-password`, registro `given-name`/`family-name`/`email`, búsqueda `off`, datos `name`/`email`; verificación: test de componente — atributo presente en cada input; grep `<input` sin `autocomplete` → 0 en formularios
- [x] 4.2 `spellcheck="false"` en inputs de email (×3); verificación: grep + test de atributo
- [x] 4.3 Submit seguro (×3): spinner y bloqueo solo durante la petición; Angular quitar `[disabled]="f.invalid"` de `registro:50` + foco al primer error; Vue `Registro:45` usar el `loading` existente (y resetearlo); React `isSubmitting`; verificación: test con servicio mock lento — segundo click no repite la llamada; spec Angular — submit inválido muestra errores y enfoca el primero
- [x] 4.4 Errores inline accesibles (×3): `role="alert"`/`aria-live="polite"` + `aria-describedby` al campo (registro los 3, acceso Angular/Vue); verificación: test — tras submit inválido el `aria-describedby` apunta al mensaje visible
- [x] 4.5 **Angular** `registro.ts:44-46`: `alert()` nativo → SweetAlert2; verificación: grep `alert(` en `src/app` → 0; spec — el feedback usa Swal
- [x] 4.6 **React** `registro.tsx`: guard de navegación con datos sin guardar (`beforeunload` en Next Pages); verificación: test — dirty + `beforeunload` → `preventDefault`
- [x] 4.7 Placeholders/copy de campos (×3): ejemplo de patrón terminado en `…` o eliminar si repiten label; retirar `autofocus` de `vue3/AccesoComponent.vue:9`; verificación: revisión del diff en el PR + tests de snapshot de formulario actualizados
- [x] 4.8 Gate F3 (evidencia local completada; fusión consolidada en 9.1–9.3): tests nuevos pasando, `pnpm a11y` sin regresión; apertura/fusión pasa al grupo 9: [histórico: 4.8 Gate F3: 3 PRs `fix/ui-f3-*` fusionados con transversales en verde, te…]

## 5. F4 — P3: i18n, copy y formato (`Intl`)

- [x] 5.1 Helpers `Intl` por proyecto (D6) — Angular pipes `formatoMoneda`/`formatoFecha`, React `utils/format.ts`, Vue `src/utils/format.ts`; verificación: unit tests ×3 de los helpers (0, decimales, null/undefined)
- [x] 5.2 Aplicar helpers en carrito (precio/total + `font-variant-numeric: tabular-nums` en columna de importes), curso, categoria, valoracion y home (×3, tabla M6 del informe); verificación: grep `{{ *item.precio }}`/`{product.precio}`/`fechaCreacion }}` sin helper → 0; tests de componente assertan "12,50 €" y fecha legible
- [x] 5.3 `lang="es"`: `angular/src/index.html`, `react/pages/_document.tsx:7`, `vue3/index.html:2`; verificación: grep `lang="en"` → 0; test snapshot de `<Html>` (React)
- [x] 5.4 Copy: `…` por `...`, tildes ("Categorías", "Últimas", "Estás"), Title Case en links/botones, labels específicos ("Iniciar sesión", "Quitar del carrito", "Finalizar compra"), quitar lipsum (Angular `slider:6-10`, Vue `Slider:8-10`), inglés→español (M11: labels login, footer) — ×3, actualizando en la misma tarea los tests de F2/F3 que assertan copy; verificación: `grep -rn '\.\.\.' <src> --include='*.html' --include='*.tsx' --include='*.vue'` → 0 por proyecto; grep "Email address|Password|All Rights Reserved" → 0 en templates; suite completa verde
- [x] 5.5 **React** `HeaderComponent.tsx:95`: `active` condicionado a `router.pathname`; verificación: test por ruta — solo el link de la ruta actual lleva `active`
- [x] 5.6 **Vue** `Slider:12`: `name="q"` en el input de búsqueda; verificación: test — el input tiene `name`
- [x] 5.7 Gate F4 (evidencia local completada; fusión consolidada en 9.1–9.3): greps 5.2/5.3/5.4 en cero, suite completa; apertura/fusión pasa al grupo 9: [histórico: 5.7 Gate F4: 3 PRs `fix/ui-f4-*` fusionados con transversales en verde + g…]

## 6. F5 — P4: CSS, tema y rendimiento de carga

- [x] 6.1 **Vue** `base.css`: `color-scheme: light dark` en `:root` según toggle + `<meta name="theme-color">` en los 3 (valores del fondo real por tema; React `#7cc5d9` header); verificación: grep `color-scheme` > 0 en Vue; `<meta name="theme-color"` presente en los 3 HTML raíz; captura visual adjunta al PR
- [x] 6.2 `transition: all` en CSS propio (Vue `main.css:14`): listar propiedades; el vendido NO se edita — si se percibe, override propio y deuda registrada; verificación: grep `transition: all` en ficheros propios → 0 (vendor excluido)
- [x] 6.3 `@media (prefers-reduced-motion: reduce)` en capa propia ×3 (transiciones de tema en Vue `base.css:65-67`, animaciones de preloader/pulsado del template); verificación: grep `prefers-reduced-motion` > 0 en capa propia ×3 + captura manual con emulador OS en modo reducido adjunta al PR
- [x] 6.4 `touch-action: manipulation` + `-webkit-tap-highlight-color` en `button, a, input` (×3, capa propia); `env(safe-area-inset-*)` en header/footer full-bleed; `overscroll-behavior: contain` donde haya scroll anidado (modal Swal: documentar si hereda handling); verificación: grep `touch-action`/`safe-area-inset` > 0 ×3
- [x] 6.5 **React** eliminar `styles/external.css` (duplicado de los `<link>` de `_document`) dejando una sola fuente de verdad; verificación: `next build` ok; 8 URLs pa11y sin errores de CSS en consola; grep `@import` → 0
- [x] 6.6 **React** dedupe `globals.css` (`.pagina-datos`, `.icono-carrito` con tamaño único); verificación: grep de selectores duplicados → 0
- [x] 6.7 Imágenes: `width/height` en `<img>` Angular/Vue (logo, 404, slider) y React `priority` above-fold (logo, 404; caveat: `images.unoptimized: true` → width/height a mano); verificación: test de componente — atributos presentes
- [x] 6.8 **Angular** `index.html:14,16`: `defer` en scripts vendor; verificación: smoke e2e/manual — menú móvil y dropdown funcionan tras DOMContentLoaded (los tests de 3.1 cubren el toggle)
- [x] 6.9 clamp/`min-w-0` en contenido UGC (M15, ×3: valoracion, home, busqueda, categorias); verificación: test de componente con título de 200 chars — sin overflow (class aplicada)
- [x] 6.10 Fuentes: `<link rel="preconnect">` a dominios de assets + `font-display: swap` propio sobre el vendido (React `all.min.css` usa `block`; Vue `base.css:69`/`index.html`: Inter referenciado sin servirse — retirar la referencia o servirla); verificación: grep `preconnect` > 0; waterfall revisado en la captura del PR
- [x] 6.11 Menores opcionales (posponer = declararlo como deuda en el PR): React `className=""`/spans vacíos (`valoracion/[id].tsx:31-33`) y flash de loading + `cartState` duplicado (`carrito.tsx:12-25`); Angular `*ngFor` sin `trackBy` (6 listas); React `HomePageData` recreado (`index.tsx:49-53`); verificación: greps propios de cada fichero + suite verde
- [x] 6.12 Gate F5 (evidencia local completada; fusión consolidada en 9.1–9.3): greps de la fase + `pnpm a11y`/builds sin regresión; apertura/fusión pasa al grupo 9: [histórico: 6.12 Gate F5: 3 PRs `fix/ui-f5-*` fusionados con transversales + greps de…]

## 7. Cierre

- [x] 7.1 Re-ejecutar la auditoría `web-design-guidelines` sobre los 3 proyectos y archivar el informe en `docs/reviews/`; verificación: solo quedan hallazgos explícitamente aceptados (items de vendor no corregibles documentados en los PRs de F5) y los criterios de aceptación globales del plan F0–F5 se cumplen
- [x] 7.2 Actualizar `docs/plans/2026-12-07-wig-remediacion-frontends.md` con los conteos finales vs baseline y enlazar este change como estado de ejecución; verificación: doc actualizado en el monorepo con PR docs fusionado → plan en estado EJECUTADO Y FUSIONADO, fusionado en #50 (`e10293f`)

## 8. F6 — Retoca detectada por la re-auditoría 7.1 (2026-12-10)

- [x] 8.1 **Angular+React** submenús del drawer móvil alcanzables: `dropdown-active` gestionado por el componente bajo <1280px (click capturado + preventDefault; el vendor nunca binda en el SPA); +specs — verificación: test ×3 (móvil abre, escritorio no interfiere)
- [x] 8.2 **React** regresión F5: `.error-form::before` solo con contenido (`:not(:empty)`) — verificación: registro sin "!" huérfano en DOM del test
- [x] 8.3 **Vue** regresión F1: cadena `v-if/v-else-if/v-else` en CursoComponent (no pintar detalle con huecos durante carga) — verificación: spec guard
- [x] 8.4 Estados error≠vacío+cargando con retry en las 12 vistas no cubiertas por 3.13 (categoria/busqueda/mis-cursos/valoracion ×3 proyectos; valoracion Angular con null-guards) — verificación: specs actualizados ×3
- [x] 8.5 **React** SliderComponent: `void push` + `encodeURIComponent` + guard vacío (igual que Angular/Vue), `priority` en hero; **Vue** idem guard+encode — verificación: specs de slider reescritos
- [x] 8.6 Contrastes AA en capas propias: `goldenrod/olivedrab/red` de `vue3/src/styles.css` y `logout-enlace` React — verificación: `pnpm a11y` 0 hallazgos (confirmado en corrida final)
- [x] 8.7 `aria-hidden` retirado del `<i>` con bio del instructor (Angular) + comillas tipográficas UGC — verificación: grep de `aria-hidden` solo en iconos
- [x] 8.8 Fuentes: re-declaración `@font-face` con `font-display: swap` para FA y bootstrap-icons (React), `--font-*` a pila del sistema (Vue) — verificación: grep `font-display: *swap` >0 en capa propia
- [x] 8.9 Menores: tildes de copy (sesión/Estás), `active-class` inválido fuera, `pass-error` aria-describedby (React), `serverFetch` 404→solo notFound, `main tabindex="-1"` (Vue), Escape cierra drawer (Angular/Vue), viewport `initial-scale` (React), `formatError` en red + fuera PII console.log (Vue registro), `formError` fuera (Vue acceso) — verificación: suite + lint verdes
- [x] 8.10 Copy "Logeado" → "Sesión iniciada correctamente" también en Angular/React (WARNING de la verificación pre-push; specs de acceso actualizados) y test de skip-link en `app.component.spec.ts` de Angular (WARNING D3) — suites 250/201 verdes
- [x] 8.11 Informe de re-auditoría archivado (`docs/reviews/2026-12-10-wig-reauditoria-frontends.md`) con aceptados explícitos + corrida pa11y final (`f6-a11y/` 24/24, 0 errores)

## 9. Entrega — un PR por proyecto (política actualizada, design D1)

- [x] 9.1 **angular**: push de `fix/ui-remediacion-wig-angular` (tip final 1282dd7) + PR #343 con descripción (resumen, áreas, testing, deuda de vendor del informe de re-auditoría); fusión squash con TODOS los checks verdes (incl. Sonar 0 issues) → main `e649960`; CI en main confirmada (push: Tests/CI/CodeQL/Security/SCA ✔; el cron diario `Imagen publicada` falló por 504 transitorio de Docker Hub, reencolado, no bloquea el merge)
- [x] 9.2 **react**: push de `fix/ui-remediacion-wig-react` (tip final ff19c6d, incluye fix del spec Cypress obsoleto que mantenía Sonar en skipping) + PR #332; gate de fusión en verde (Codacy ESLint9, CodeQL, Sonar 0 abiertas, security) → main `3fd584a`; CI en main confirmada (todo ✔)
- [x] 9.3 **vue3**: push de `fix/ui-remediacion-wig-vue3` (tip final c7e15eb) + PR #347; ídem gate en verde (Sonar 0 abiertas) → main `9ac7db2`; CI en main confirmada (todo ✔)
- [x] 9.4 **monorepo**: push + fusión del PR docs de la rama `docs/openspec-wig-remediacion-frontends` (propuesta del change, baseline F0, informes); tras cada merge de 9.1–9.3, actualizar punteros de submódulo al commit de `main` (`update-submodules.yml`) y dejar `./scripts/test-all.sh` en verde → #50 fusionado (`e10293f`) con punteros angular `e649960`, react `3fd584a`, vue3 `9ac7db2`; `./scripts/test-all.sh` 4/4 sobre el árbol fusionado

## Workflow follow-up

- Fusionar cada PR solo con TODOS los checks en verde (incluidos no-requeridos: Codacy ESLint9, CodeQL, Sonar) — política del AGENTS.md.
- Archivar este change (`/opsx-archive`) tras cumplir 7.1/7.2 y verificar el spec principal resultante `frontend/ui-guidelines`.
