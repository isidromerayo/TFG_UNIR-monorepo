# Plan: Remediación Web Interface Guidelines — frontends (F0–F5)

**Fecha:** 2026-12-07
**Origen:** informe `docs/reviews/2026-12-07-web-interface-guidelines-frontends.md`
**Herramienta/modelo:** OpenCode (auditoría con skill `web-design-guidelines`)
**Estado:** EJECUTADO Y FUSIONADO (2026-12-12): F0–F6 implementados y verificados; re-auditoría 7.1 archivada en `docs/reviews/2026-12-10-wig-reauditoria-frontends.md` (10 hallazgos corregidos en F6, aceptados de vendor declarados). Fusión squash por proyecto: angular PR#343 → `e649960`, react PR#332 → `3fd584a`, vue3 PR#347 → `9ac7db2` (todos los checks verdes + Sonar 0 issues por PR). Cierre: punteros de submódulos en el monorepo, verificación cruzada con `./scripts/test-all.sh` y fusión del PR docs #50 (ejecución detallada en `openspec/changes/wig-remediacion-frontends/tasks.md`)

---

## Decisiones de ejecución

| Decisión | Elección |
|---|---|
| Unidades de trabajo | ~~1 rama + 1 PR por proyecto y fase~~ → **actualizado 2026-12-10: 1 PR por proyecto** (`fix/ui-remediacion-wig-<proyecto>`) conservando los commits de fase F1–F6 dentro de la rama + 1 PR docs del monorepo; las fases siguieron ejecutándose en orden con su evidencia por gate (design D1 del change) |
| Política de ramas | La del AGENTS.md: nunca directo a `main`, squash + Conventional Commits, **NO-GO con ANY check en rojo/pendiente** (incluidos no-requeridos: Codacy ESLint9, CodeQL, Sonar) |
| CSS vendido (`main.css`) | **No se toca el vendor**: los fixes M13 se hacen en la capa propia (`styles.css`/`globals.css`/`base.css`) con overrides específicos; documentar cada override. Excepción: eliminar reglas muertas duplicadas en `globals.css` (react) |
| Gate de cobertura | Cada fix P0/P1 lleva **prueba nueva** (maintiene branches ≥ 80% exigido por Sonar) |
| i18n | Se corrige copy directamente en español (sin introducir framework de l10n: fuera de alcance) |

## Verificadores transversales (aplican a TODAS las fases)

Comandos de cada proyecto (pre-commit del AGENTS.md), todos con `pnpm`, Node 24.23.0:

- **Angular**: `pnpm run lint && pnpm run test-headless && pnpm run build && pnpm run verify`; single test: `pnpm run test-headless --include="**/x.spec.ts"`
- **React**: `pnpm lint && pnpm test-headless && pnpm cypress:component && pnpm build`
- **Vue 3**: `pnpm lint && pnpm type-check && pnpm test-headless && pnpm cypress:component && pnpm build`
- **Accesibilidad**: `pnpm a11y` en cada proyecto (dev server + backend `:8080` via `backend/scripts/podman-pod.sh start`) o `./scripts/a11y-audit.sh` desde la raíz del monorepo. Comparar nº de issues contra el baseline de F0: **regresión = NO-GO**
- **Tras merge**: `./scripts/test-all.sh` + actualizar puntero de submódulo (`update-submodules.yml`) + CI del monorepo en verde

---

## Fase 0 — Baseline (sin código de producción)

**Objetivo:** fotografia medible del estado actual para que cada fase demuestre su delta.

1. Correr y archivar en `docs/reviews/baseline-2026-12-07/`: salida de `./scripts/a11y-audit.sh` (informes HTML en `reports/a11y/`), conteos de las suites de los 3 proyectos, y los greps mecánicos de abajo.
2. Greps de baseline (guardar salidas como texto):

```bash
# Esperar >0 al inicio y 0 al final (patrones a eliminar):
grep -rn '\.\.\.' angular/src --include='*.html' | grep -v spec
grep -rn 'sr-only' angular/src --include='*.html'
grep -rn 'mobile-nav-toggle' */src */components */pages 2>/dev/null | grep -v '\.js\|\.css'
grep -rn '<h1' angular/src/app/components/header react/components/HeaderComponent.tsx vue3/src/components/HeaderComponent.vue
grep -rn 'lang="en"\|lang=.en.' angular/src/index.html react/pages/_document.tsx vue3/index.html
# Solo capa propia (>0 → 0); el vendor (assets/css|vendor/main.css) queda fuera del gate:
grep -rn 'transition: all\|outline *: *none' angular/src/styles.css react/styles/globals.css vue3/src/assets/base.css vue3/src/assets/main.css
# Esperar 0 al inicio y >0 al final (reglas ausentes):
grep -rn 'Intl\.' angular/src/app react/components react/pages vue3/src/components
grep -rn 'prefers-reduced-motion\|overscroll-behavior\|touch-action\|color-scheme\|theme-color\|safe-area-inset' angular/src react/styles vue3/src
```

**Criterio de salida:** baseline archivado en la rama `chore/ui-baseline` (PR docs-only) o adjunto al PR de F1. Los conteos de greps quedan registrados en este fichero al completar F0.

**Conteos F0 (completado 2026-12-08, archivo en `docs/reviews/baseline-2026-12-07/`):**

- a11y (pa11y-ci WCAG2AA): angular 8/8 passes, react 8/8, vue3 8/8 — **0 errores** en los 3 (informes en `a11y/<proyecto>/`, regla de no-regresión = mantener 0).
- Suites: angular 217/217 (Karma), react 173/173 (27 suites Jest), vue3 121/121 (23 ficheros Vitest) — ver `suites.md`.
- Greps (ver `greps.md` para matices): `...` Angular html = 5 · `sr-only` = 2 · `mobile-nav-toggle` markup = 6 (referencia, no métrica) · `<h1` headers = 3 · `lang="en"` raíz = 2 · `transition: all`/`outline: none` capa propia = 0 literal (forma real: `transition:` en vue3 `main.css:14`/`base.css:65`) · `Intl.` = 0 (esperado →) · reglas ausentes sin vendor = 0 reales (1 falso positivo `prefers-color-scheme`).

## Fase 1 — P0: bugs funcionales, crashes y hydration (12 hallazgos)

Cada fix con su prueba nueva **primero** (TDD, obligatorio en backend y deseable aquí):

| # | Fix | Prueba verificable |
|---|---|---|
| 1.1 | **Vue** `CategoriaComponent.vue:20`: `length < 0` → `length === 0` | Vitest: lista vacía → renderiza "Sin cursos…"; con cursos → no lo renderiza |
| 1.2 | **Vue** `MisCursosComponent.vue`: implementar sección vacía (h1 + lista de cursos del usuario o empty state "No tienes cursos", enlace a `/` si no hay sesión) | Vitest: sin sesión → CTA acceso; sesión sin cursos → empty state |
| 1.3 | **Vue** `MisDatosComponent.vue:21`: guard `JSON.parse(getUser())` + estado "sin sesión" | Vitest: `getUser()` null → no lanza, muestra enlace `/acceso` |
| 1.4 | **Vue** `ValoracionComponent.vue:9`: guard `v-if="valoracion"` en bloque fecha/puntuación | Vitest: antes de resolver → no hay "undefined" en el DOM |
| 1.5 | **Vue** `CursoComponent.vue:44-46`: estado de error en fetch fallido (mensaje + retry/next step, fin de "Cargando…") | Vitest: mock fetch reject → texto de error, no "Cargando" |
| 1.6 | **Angular** `slider.component.ts:20-22`: guard `if (!query.trim()) return` + `type="search"` | spec: query vacío → no navega |
| 1.7 | **Angular** `mis-datos.component.html:5-7`: null-guard de `usuario` + estado "sin sesión" + `<dl>` | spec: `getUser()` null → sin excepción, empty state |
| 1.8 | **React** `HeaderComponent.tsx:70`: mover `getToken()` a `useEffect` (+ estado inicial neutro coherente con el HTML SSR) | test Jest: primer render coincide con markup SSR (sin mismatch); Cypress component: "Privado" aparece tras hidratar |
| 1.9 | **React** `categoria/[id].tsx:71-75` y `valoracion/[id].tsx:57-63`: comprobar `res.ok` en GSSP → `notFound: true` o props de error | Jest con `fetch` mock: 404 backend → `notFound`, no crash |
| 1.10 | **React** `HeaderComponent.tsx:79-80`: header siempre renderizado; loading solo en el menú dinámico | test: `loading=true` → `<nav>` sigue en DOM |
| 1.11 | **React+Vue** `acceso`/`Header`: reemplazar `push`/`location.replace` promesas flotantes (`await`/router) y `router.push` sin `void` (S9383) | lint Sonar sin S9383 en los ficheros tocados |
| 1.12 | **Vue** `acceso:46`/`header:85`: `location.replace` → `router.replace` | Vitest: mock router, `push/replace` llamado, sin recarga |

**Gate de fase (por proyecto):** verificadores transversales en verde + las pruebas nuevas pasan + suite completa sin regresiones + `pnpm a11y` sin nuevas issues.

## Fase 2 — P1: accesibilidad estructural (teclado, foco, roles, landmarks)

| # | Fix (espejo M1–M7 en los 3) | Verificación mecánica |
|---|---|---|
| 2.1 | Hamburguesa → `<button type="button" aria-label="Abrir menú" aria-expanded aria-controls>` + gestión de estado en el componente (no `main.js`) | test de componente: es `BUTTON`, alterna `aria-expanded`; Cypress/Vitest: `tab`+`Enter` abre el menú |
| 2.2 | Jerarquía de encabezados: logo `<h1>` → `<span>`; `<h1>` del header eliminado; en el home **exactamente 1 `<h1>`** (recomendado: promocionar el titular del hero/slider a `h1` — corrige además el `<h2>` del hero ANTES del h1 en `vue3/src/components/SliderComponent.vue:7` — y secciones → `<h2>`; h4 → `<h3>`) | grep `<h1` en header → 0; un test e2e/pa11y por ruta que asserte ≤1 `h1` y `heading-order` (axe ya lo cubre en WCAG2AA) |
| 2.3 | Enlace carrito: icono `aria-hidden` fuera del texto visible "Carrito"; quitar `title` typo "carito" | test: accessible name del link === "Carrito" |
| 2.4 | `aria-hidden="true"` en todos los iconos decorativos (lista M5 del informe) | grep `<i class="bi` sin `aria-hidden` → 0 en templates de los 3 |
| 2.5 | **Angular** `sr-only` → `visually-hidden` (o label visible: preferir label visible con `form-label`) | grep `sr-only` → 0; spec: control tiene label asociado |
| 2.6 | Dropdown de escritorio solo `:hover` (vendido, idéntico en los 3: `angular/src/assets/css/main.css:412/424/437`, `react/styles/main.css:411/423/436`, `vue3/src/assets/css/main.css:411/423/436`): override propio `.navbar .dropdown:hover>ul, .navbar .dropdown:focus-within>ul { opacity:1; visibility:visible; top:100% }` (y el nivel análogo para `.dropdown .dropdown`) | test de componente: `focus` en el `<a>` del padre revela el submenu (mismo test en los 3) |
| 2.7 | Skip-link "Saltar al contenido" → `#main` en los 3 (Vue: envolver `RouterView` en `<main id="main">`); `scroll-margin-top` global para compensar el `fixed-top` | test e2e: primer tabulable de la página es el skip link y lleva el foco a `#main`. **Nota:** pa11y/axe WCAG2AA no tiene regla de skip-link → no usarla como verificador |
| 2.8 | Loading con `role="status"`: sustituir "...Data Loading....." (React×7, "Cargando..." Angular) por "Cargando…" + `role="status"`; en React el loading no debe borrar el layout | grep `Data Loading` → 0; test: nodo `[role=status]` presente |
| 2.9 | Errores: quitar `<pre>` en 404/error (los 3) y añadir enlace "Volver al inicio"; logout → `<button>` + confirmación Swal (espejo M7) | test: 404 tiene link a `/`; logout emite confirmación |
| 2.10 | **React** `globals.css:100-103` `.error-form`: color con contraste ≥ 4.5:1 + icono/texto (no solo color) | pa11y: sin hallazgo de contraste en ficheros tocados |
| 2.11 | Focus-visible: override propio que devuelve anillo a `.hero form .form-control:focus-visible` (vendido: `angular .../main.css:1766`, `react .../main.css:1753`, `vue3 src/assets/css/main.css:1765`) y a `a`/`button` propios de `globals.css`/`main.css`/`base.css` (los 3) | Cypress/pa11y: `outline:none` sin `:focus-visible` replacement → grep manual en diffs = 0 |
| 2.12 | **M8 carrito (los 3)**: borrar línea del carrito → confirmación Swal (coherente con logout 2.9) o ventana de undo; label "Quitar del carrito {título}" | test: click borrar → no muta el store hasta confirmar |
| 2.13 | **M14 empty/loading/error states restantes**: Angular `categorias.component.html:3`+ts:24 y `home.component.html:9,30,50`; React `index.tsx:35-40` (error tragado) y `categorias.tsx:41-53`; Vue `HomeComponent.vue:33-43,52-64` y `CategoriasComponent.vue:4-13` | por proyecto: spec/test con fetch mock → lista vacía muestra empty state; reject muestra error con acción (retry/enlace) |

**Gate de fase:** transversales en verde + greps 2.4/2.5/2.8 en cero + `pnpm a11y` con **menos issues que el baseline** (archivar diff de informes en el PR).

## Fase 3 — P2: formularios

| # | Fix | Verificación |
|---|---|---|
| 3.1 | `autocomplete` en todos los campos: login `username`/`current-password`, registro `given-name`/`family-name`/`email`, búsqueda `off`, datos `name`/`email` (M9, los 3) | test de componente: atributo presente en cada input; grep inputs `<input` sin `autocomplete` → 0 en formularios |
| 3.2 | `spellcheck="false"` en emails | grep + test |
| 3.3 | Spinner + botón deshabilitado **solo durante la petición** (no `disabled=invalid`); doble-submit imposible (Angular: quitar `[disabled]="f.invalid"` de `registro:50` y mostrar errores inline + foco al primer error; Vue `Registro:45`: usar `loading` que ya existe; React: `isSubmitting`) | test: mock servicio lento → segundo click no llama de nuevo al servicio; spec Angular: submit con campos vacíos muestra errores y enfoca el primero |
| 3.4 | Errores inline con `role="alert"`/`aria-live="polite"` + `aria-describedby` al campo (registro los 3, acceso Angular/Vue) | test: tras submit inválido, `aria-describedby` apunta al mensaje |
| 3.5 | **Angular** `registro.ts:44-46`: `alert()` nativo → SweetAlert2 (convención del proyecto) | grep `alert(` en src/app → 0 |
| 3.6 | **React** guard de navegación con datos sin guardar en `registro.tsx` (Next Pages: `beforeunload`) | test: dirty + `beforeunload` → `preventDefault` |
| 3.7 | Placeholders: ejemplo de patrón terminado en `…` (o eliminarlos si repiten el label) | revisión en el PR + tests de snapshot de formulario. **Ojo mobile**: el `autofocus` de `vue3/AccesoComponent.vue:9` se retira en esta fase |

**Gate de fase:** transversales + tests nuevos + `pnpm a11y` sin regresión (pa11y sí cubre label/autocomplete básico).

## Fase 4 — P3: i18n, copy y formato (`Intl`)

1. **Helpers compartidos por proyecto** (un módulo, testeable):
   - Angular: pipe standalone `formatoMoneda` / `formatoFecha` sobre `Intl.NumberFormat('es-ES',{style:'currency',currency:'EUR'})` y `Intl.DateTimeFormat('es-ES')`
   - React: `utils/format.ts` (`formatoMoneda`, `formatoFecha`)
   - Vue: `src/utils/format.ts` ídem
   - **Verificación:** unit tests de los helpers (casos: 0, decimales, null/undefined) + grep `{{ *item.precio }}`/`{product.precio}`/`fechaCreacion }}` sin helper → 0.
2. Aplicar en: carrito (precio/total + `font-variant-numeric: tabular-nums` en columna de importes), curso, categoria, valoracion, home (los 3) — tabla M6 del informe.
3. `lang="es"`: `angular/src/index.html`, `react/pages/_document.tsx:7`, `vue3/index.html:2`. **Verificación:** grep `lang="en"` → 0; test snapshot de `<Html>` (React).
4. Copy: `…` por `...` (M10), tildes ("Categorías", "Últimas", "Estás"), Title Case en links/botones, labels/button texts específicos ("Iniciar sesión", "Quitar del carrito", "Finalizar compra"), quitar lipsum (Angular `slider:6-10`, Vue `Slider:8-10`), inglés→español (M11: labels login, footer).
   - **Verificación:** `grep -rn '\.\.\.' <src> --include='*.html' --include='*.tsx' --include='*.vue'` → 0 (grep no admite alternación `|` en `--include`); grep "Email address|Password|All Rights Reserved" → 0 en templates; tests de componente que assertan textos de botones (ya creados en F3 se actualizan).
5. **React** `HeaderComponent.tsx:95`: `active` condicionado a `router.pathname` (URL refleja estado). **Verificación:** test por ruta.
6. **Vue** `Slider:12`: `name="q"` en el input.

**Gate de fase:** transversales + greps de esta sección en cero + suite completa (los tests de F2/F3 que assertan copy se actualizan en la misma fase).

## Fase 5 — P4: CSS, tema y rendimiento de carga

| # | Fix | Verificación |
|---|---|---|
| 5.1 | **Vue** `base.css`: `color-scheme: light dark` en `:root` (según toggle) + `<meta name="theme-color">` en los 3 (valores: fondo real por tema; React `#7cc5d9` header) | grep `color-scheme` > 0 en Vue; `<meta name="theme-color"` en los 3 HTML raíz; captura visual manual adjunta al PR |
| 5.2 | `transition: all` en el **CSS propio** (Vue `main.css:14`): listar propiedades. El `main.css` vendido (×6) NO se edita: si se percibe el problema, overrides en capa propia — registrar como deuda conocida si se pospone | grep `transition: all` en ficheros propios → 0 (vendor excluido) |
| 5.3 | `@media (prefers-reduced-motion: reduce)` en capa propia: desactivar transiciones de color/theme (Vue `base.css:65-67`) y animaciones del template que el usuario ve (preloader/pulsado; los 3 comparten keyframes en el vendido) | grep `prefers-reduced-motion` > 0 en capa propia ×3 + captura manual con el emulador de OS en modo reducido adjunta al PR |
| 5.4 | `touch-action: manipulation` + `-webkit-tap-highlight-color` en `button, a, input` (los 3, capa propia); `env(safe-area-inset-*)` en header/footer full-bleed; `overscroll-behavior: contain` donde haya scroll anidado (el modal es Swal: heredar su handling, documentar si hace falta) | grep `touch-action`/`safe-area-inset` > 0 ×3 |
| 5.5 | **React**: eliminar `styles/external.css` (duplicado de los `<link>` de `_document`) y dejar una sola fuente de verdad | `next build` + test e2e de estilos (capturas de las 8 URLs pa11y siguen sin errores de CSS en consola); grep `@import` → 0 |
| 5.6 | **React**: dedupe `globals.css` (`.pagina-datos`, `.icono-carrito` con tamaño único) | grep de selectores duplicados → 0 |
| 5.7 | Imágenes: `width/height` en `<img>` Angular/Vue (logo, 404, slider); React `priority` en above-fold (logo, 404). **Caveat:** `next.config.js` tiene `images.unoptimized: true` → `priority` solo aporta `fetchpriority`; width/height hay que ponerlos a mano | test de componente: atributos presentes |
| 5.8 | **Angular** `index.html:14,16`: `defer` en scripts vendor (verificar que `main.js` del template inicializa tras DOMContentLoaded) | smoke e2e: menú móvil y dropdown funcionan con `defer` (tests de F2 2.1 cubren el toggle) |
| 5.9 | clamp/`min-w-0` en contenido UGC (M15, los 3) | test de componente con título de 200 chars → sin overflow en el DOM (class aplicada) |
| 5.10 | Fuentes: `<link rel="preconnect">` a dominios de assets + `font-display: swap` propio sobre el vendido (React `all.min.css` usa `block`; Vue referencia Inter sin servirla — `base.css:69` y `index.html`) | grep `preconnect` > 0; revisión del waterfall en la captura de F5 |
| 5.11 | Menores opcionales (deuda si se posponen, declararlo en el PR): React `className=""`/spans vacíos (`valoracion/[id].tsx:31-33`), flash de loading + `cartState` duplicado (`carrito.tsx:12-25`); Angular `*ngFor` sin `trackBy` (6 listas); `HomePageData` recreado (`index.tsx:49-53`) | greps propios de cada fichero + suite verde |

**Gate de fase:** transversales + greps de la tabla + `pnpm a11y` y `next build`/`pnpm run build` sin regresión.

---

## Criterios de aceptación globales

1. Los greps de F0 dan 0 en todas las métricas "esperar >0 al inicio" que estén en el alcance P0–P3 (vendor excluido).
2. CI de los 3 repos en verde **todos** los checks (build, lint, unit, E2E/component, Codacy ESLint9, CodeQL, Sonar, seguridad) tras cada PR fusionado.
3. Cobertura ≥ 80 % branches en los 3 (gate Sonar) — los tests nuevos la sostienen.
4. `./scripts/a11y-audit.sh` del monorepo: hallazgos totales < baseline de F0, sin issues nuevas.
5. Informe del skill re-ejecutado (`web-design-guidelines`) sobre los 3 proyectos: solo quedan aceptados explícitamente los items de vendor no corregibles, documentados en el PR de F5.
6. Punteros de submódulos del monorepo actualizados y `./scripts/test-all.sh` en verde.

**Conteos finales (2026-12-10, ramas locales f5+f6):** suites angular 249/249, react 201/201, vue 147/147 (+21/12/26 vs baseline F0); greps "esperar >0→0" en 0 y "reglas ausentes" presentes ×3 (ver `openspec/changes/wig-remediacion-frontends/tasks.md` §8 y `docs/reviews/2026-12-10-wig-reauditoria-frontends.md` §4); pa11y 24/24, 0 errores (baseline `f2-a11y/`, final `f6-a11y/`). Commits rama final: angular 9cda229, react 7af64b5, vue 9861af4.

## Orden y paralelismo

```
F0 (baseline) ──► F1 (P0) ──► F2 (P1 a11y) ──► F3 (P2 forms) ──► F4 (P3 i18n) ──► F5 (P4 CSS)
                   │ cada fase: 3 PRs en paralelo (angular / react / vue3) │
```

- F1–F2 son bloqueantes para el resto (tests de F3/F4 assertan DOM ya corregido).
- F4 y F5 son independientes entre sí: se pueden solapar tras F3.
- Estimación por PR: F1 ≈ 0.5–1 día; F2 ≈ 1–1.5 días; F3 ≈ 0.5–1 día; F4 ≈ 1 día; F5 ≈ 0.5–1 día (por proyecto).

## Rollback

Cada fase = PRs de squash independientes por proyecto: revert del commit del PR y `update-submodules.yml`. Sin migraciones de datos ni cambios de API; el único riesgo de rollback es visual (F5).

## Riesgos conocidos

- **main.js del template vende el menú móvil** (F2.1): pasar el estado al componente puede tocar código JS del vendor → alternativa: inicializar el `<button>` con el listener existente y dejar el vendor intacto; decidir en la implementación de F2 por proyecto.
- **pa11y con BD vacía en CI** (PoC declarada en AGENTS.md): la verificación de a11y de cada fase se ejecuta en local con el podman-pod de datos; el gate real es la corrida local archivada en el PR.
- **Hydration fix (F1.8)** puede provocar flash "Acceso→Privado": aceptable frente al mismatch; mitigar renderizando el menú privado solo tras `useEffect` (mismo patrón del header en F1.10).
