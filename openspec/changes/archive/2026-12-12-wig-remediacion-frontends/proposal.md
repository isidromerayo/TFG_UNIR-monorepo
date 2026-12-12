# Proposal

## Why

La auditoría `docs/reviews/2026-12-07-web-interface-guidelines-frontends.md` documentó ~130 hallazgos (12 P0, ~34 P1, ~25 P2, ~36 P3, ~24 P4) en los tres frontends: bugs funcionales (empty states imposibles, crashes sin guard, hydration mismatch), problemas estructurales de accesibilidad (menú no operable por teclado, jerarquía de encabezados rota, falta de roles/landmarks), formularios sin `autocomplete` ni protección de doble-submit, copy sin internacionalizar (precios/fechas crudos, `lang="en"`) y CSS sin `prefers-reduced-motion` ni gestión de foco. El plan `docs/plans/2026-12-07-wig-remediacion-frontends.md` define la remediación en fases F0–F5 con verificadores mecánicos; este change la convierte en trabajo ejecutable con trazabilidad de estado por tarea.

## What Changes

- Remediación completa del informe WIG en `angular/`, `react/` y `vue3/`, en 6 fases secuenciales por severidad, con 1 rama + 1 PR por proyecto y fase (15 PRs de código + 1 PR docs de baseline).
- **F0 baseline**: archivar salidas de `./scripts/a11y-audit.sh`, conteos de suites y greps mecánicos como referencia de no-regresión.
- **F1 P0**: 12 fixes funcionales (guards de estado en Vue/Angular, `res.ok` en GSSP de React, hidratación del header, promesas flotantes, `router.replace` en Vue) — más dos huecos detectados al trazar el plan contra el informe y que se añaden a este change:
  - `react/pages/curso/[id].tsx` (fetch cliente en `useEffect`, sin GSSP): distinguir fallo de red de 404 + enlace de retorno (hallazgo 2.2 del informe, ausente en el plan).
  - `angular slider.component.html:17-19`: eliminar el `<div class="row gy-4">` vacío (markup muerto, hallazgo 2.1, ausente en el plan).
- **F2 P1**: accesibilidad estructural espejada en los 3 (menú hamburguesa como `<button>` con estado en componente, un solo `<h1>` por ruta, iconos decorativos `aria-hidden`, `visually-hidden`, dropdowns accesibles por foco, skip-link, loading anunciado (en F6 vía `<output>`, papel status implícito), confirmación Swal en logout/borrar-del-carrito, errores con contraste y acción).
- **F3 P2**: formularios (atributos `autocomplete`/`spellcheck`, submit activo con errores inline + foco al primer error, sin doble-submit, `alert()` → SweetAlert2, guard de navegación con datos sin guardar).
- **F4 P3**: i18n/copy/formato — helpers `Intl` compartidos por proyecto (`formatoMoneda`/`formatoFecha`), `lang="es"` en los 3 HTML raíz, tipografía (`…`, tildes, Title Case), eliminación de lipsum y de copy en inglés.
- **F5 P4**: CSS/rendimiento en capa propia sin tocar vendor (`color-scheme`, `theme-color`, `prefers-reduced-motion`, `touch-action`, `safe-area-inset`, dedupe de `globals.css`/`external.css` en React, `width/height` en imágenes, `defer` en Angular, `line-clamp` en UGC, preconnect/fonts) y menores opcionales declarados como deuda si se posponen.
- Cada fix P0/P1 lleva prueba nueva (gate de cobertura Sonar ≥ 80% branches); ningún PR se fusiona con ANY check en rojo (pipeline AGENTS.md).
- Sin cambios de API, de datos ni de dependencias nuevas.

## Capabilities

### New Capabilities

- `frontend/ui-guidelines`: contrato de cumplimiento de las Web Interface Guidelines en los tres frontends — navegación operable por teclado y con roles/landmarks correctos, jerarquía de encabezados por ruta, estados empty/loading/error reales en cada vista, formularios con autocomplete y feedback accesible, contenido formateado por locale (`Intl`, `lang="es"`) y CSS de capa propia que respeta preferencias del usuario (reduced-motion, color-scheme, foco visible).

### Modified Capabilities

- (ninguno — `angular/routing` conserva su contrato de navegación intacto; los fixes de F1 no alteran paths, guards ni lazy-loading)

## Impact

- **Código**: 52 ficheros de UI auditados en `angular/src/`, `react/` (components/pages/styles), `vue3/src/` + HTML raíz y estilos propios de cada proyecto. El CSS vendor (`assets/**/main.css`, `styles/main.css`) NO se edita: los overrides van en la capa propia (`styles.css`, `globals.css`, `base.css`, `main.css` de `src/assets`).
- **Tests**: suites unitarias/component de los 3 proyectos (Karma, Jest, Vitest + Cypress component) con pruebas nuevas por cada fix P0/P1; `pnpm a11y` / `./scripts/a11y-audit.sh` como gate de no-regresión contra el baseline F0.
- **Proceso**: 16 PRs en ramas `fix/ui-f<fase>-<proyecto>` + actualización de punteros de submódulo del monorepo tras cada merge; verificación `./scripts/test-all.sh`.
- **Referencias**: informe y plan origen; este change es la fuente de verdad del estado de ejecución.
