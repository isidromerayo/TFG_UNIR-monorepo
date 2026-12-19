# Tasks — frontend-visual-identity-refresh

## 1. Angular (`TFG_UNIR-angular`)

- [x] 1.1 Definir en `src/styles.css` el bloque de tokens `:root` de identidad visual (D1: `--color-accent: #b52e31`, `--color-on-accent: #fff`, `--color-accent-hover: #9f282b`, `--color-accent-strong: #8a2326`, `--color-accent-soft: #fbeaea`, `--color-accent-soft-ink: #7a1f22`, radios/sombras/espaciados comunes). Verificar: `grep -n -- "--color-accent" src/styles.css` muestra los 6 tokens y `pnpm run lint` sin errores.
- [x] 1.2 Corregir `.header .logo .logo-text` a `color: var(--color-on-accent)` y ajustar la tinta de los enlaces `.navbar a` del header para contraste AA por framework. Verificar: test de header/logo existente pasa (`pnpm run test-headless --include="**/header.component.spec.ts"`) y revisión de que `.logo-text` usa `var(--color-on-accent)` (equivale a blanco `#fff` sobre `#b52e31`).
- [x] 1.3 Refresh de información visual en portada y tarjetas: estilos propios para `.hero` (overlay con acento), `.ui-section-title`, `.ui-card`/`.service-item` (fondo, borde, radio, sombra, hover con elevación bajo `prefers-reduced-motion`), `.ui-chip`, `.ui-link-arrow` y `.listado-categorias`; aplicar las clases comunes en `home.component.html` y el listado de categorías sin cambiar textos ni estados. Verificar: `pnpm run build` OK y las 250+ pruebas de `pnpm run test-headless` en verde.
- [x] 1.4 Añadir `APP_VERSION` desde `package.json` (helper `src/app/utils/app-version.ts` + `resolveJsonModule` si procede; plan B: script `prebuild`) y mostrar `Versión vX.Y.Z` en `footer.component.html` con clase `.app-version`. Verificar: test unitario del footer que comprueba `Versión v${package.json.version}`; `pnpm run build` y `pnpm run test-headless`.
- [x] 1.5 Verificación de cierre Angular: `pnpm run lint && pnpm run test-headless && pnpm run build && pnpm run test-headless-cc` (branches ≥ 80%) y `pnpm run a11y` (con backend en :8080 si aplica) sin errores nuevos; revisar que `src/assets/vendor`/`main.css` no tienen cambios en el diff.

## 2. React (`TFG_UNIR-react`)

- [x] 2.1 Definir en `styles/globals.css` el bloque de tokens `:root` de identidad visual (D1: `--color-accent: #7cc5d9`, `--color-on-accent: #0a0d13`, `--color-accent-hover: #65b6cc`, `--color-accent-strong: #14677c`, `--color-accent-soft: #e8f5f9`, `--color-accent-soft-ink: #0b4f61`, radios/sombras/espaciados). Verificar: `grep -n -- "--color-accent" styles/globals.css` y `pnpm lint` limpio.
- [x] 2.2 Corregir `.header .logo .logo-text` a `color: var(--color-on-accent)` y la tinta de `.navbar a` del header para contraste AA (tinta oscura sobre azul claro, hover con `--color-accent-hover`/subrayado). Verificar: `pnpm test-headless` (specs de HeaderComponent) y revisión de la regla.
- [x] 2.3 Refresh de portada y tarjetas: aplicar los mismos estilos/clases comunes (`.ui-section-title`, `.ui-card`, `.ui-chip`, `.ui-link-arrow`) en `styles/globals.css`, `components/HomeComponent.tsx`, `components/SliderComponent.tsx` y los listados/páginas que usan tarjetas, sin cambiar textos ni estados. Verificar: `pnpm build` OK y `pnpm test-headless` en verde.
- [x] 2.4 Exponer `NEXT_PUBLIC_APP_VERSION` en `next.config.js` desde `require('./package.json').version` y mostrar `Versión vX.Y.Z` en `components/FooterComponent.tsx` con `.app-version`. Verificar: test de `FooterComponent` con `Versión v${version}`; `pnpm build` y `pnpm test-headless`.
- [x] 2.5 Verificación de cierre React: `pnpm lint && pnpm test-headless && pnpm cypress:component && pnpm build` (o su equivalente CI si el binario Cypress falla por entorno) y `pnpm a11y` sin errores nuevos; confirmar que no hay cambios en CSS vendor.

## 3. Vue 3 (`TFG_UNIR-vue3`)

- [x] 3.1 Definir en `src/styles.css` (capa propia cargada tras overrides) el bloque de tokens `:root` de identidad visual (D1: `--color-accent: #42b883`, `--color-on-accent: #0a0d13`, `--color-accent-hover: #36a071`, `--color-accent-strong: #2a7f5d`, `--color-accent-soft: #e6f6ee`, `--color-accent-soft-ink: #1e5b40`, radios/sombras/espaciados). Verificar: `grep -n -- "--color-accent" src/styles.css` y `pnpm lint`.
- [x] 3.2 Corregir `.header .logo .logo-text` a `color: var(--color-on-accent)` y la tinta de `.navbar a` del header para contraste AA. Verificar: `pnpm test-headless tests/unit/componentes/HeaderComponent.spec.ts` y revisión de la regla.
- [x] 3.3 Refresh de portada y tarjetas: aplicar los mismos estilos/clases comunes en `src/styles.css`, `src/components/HomeComponent.vue`, `src/components/SliderComponent.vue` y listados de categoría/búsqueda, sin cambiar textos ni estados. Verificar: `pnpm type-check`, `pnpm build` y `pnpm test-headless`.
- [x] 3.4 Inyectar `__APP_VERSION__` en `vite.config.ts` (`define` desde `package.json`) con declaración en `env.d.ts` y mostrar `Versión vX.Y.Z` en `src/components/FooterComponent.vue` con `.app-version`. Verificar: test unitario de footer con la versión de `package.json`; `pnpm test-headless` y `pnpm build`.
- [x] 3.5 Verificación de cierre Vue 3: `pnpm lint && pnpm type-check && pnpm test-headless && pnpm build` (y `pnpm cypress:component` si el entorno lo permite) y `pnpm a11y` sin errores nuevos; confirmar vendor sin cambios.

## 4. Verificación integrada y PRs

- [x] 4.1 Abrir rama + PR en cada repo (Conventional Commits, checks de CI en verde) y fusionar los tres tras revisión visual de la portada y tarjetas.
- [x] 4.2 Comprobar en los tres frontends servidos en local que header (logo blanco en Angular, oscuro en React/Vue), hero, tarjetas y footer con `Versión vX.Y.Z` se ven homogéneos y con contraste AA (captura o inspección de `getComputedStyle`/Lighthouse/pa11y). Verificar: `pnpm a11y` 0 errores en cada uno. (Verificado con workflow `a11y.yml` sobre `main`: 8/8 URLs y 0 errores en Angular, React y Vue 3.)
- [x] 4.3 Verificar que la versión del footer coincide con `package.json.version` en los builds de producción de los tres repos y que `git diff` no incluye ficheros CSS vendor ni cambios de dependencias/lockfiles.

## Workflow follow-up

- Archivar el change (`openspec archive frontend-visual-identity-refresh`) tras fusionar y verificar los tres PRs, sincronizando la nueva spec `frontend/visual-identity`.
- Documentar la identidad visual en la guía/README de cada frontend (referencia a tokens y clases comunes) en el PR correspondiente o en uno de docs.
- No requiere release inmediata: el siguiente release de cada repo mostrará la versión actualizada en el footer.
