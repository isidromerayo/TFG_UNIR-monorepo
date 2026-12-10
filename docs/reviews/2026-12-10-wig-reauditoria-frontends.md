# Informe: Re-auditoría Web Interface Guidelines — frontends angular / react / vue3

**Fecha:** 2026-12-10
**Método:** skill `web-design-guidelines` (snapshot vercel-labs/web-interface-guidelines@434b7f9, SHA-256 `d246b026…0234`), 3 subagentes en paralelo (uno por proyecto) sobre las ramas locales `fix/ui-f5-*`, solo lectura
**Origen:** `docs/reviews/2026-12-07-web-interface-guidelines-frontends.md` → plan `docs/plans/2026-12-07-wig-remediacion-frontends.md` → change OpenSpec `wig-remediacion-frontends` (F0–F5 ejecutados)
**Relación con pa11y:** la suite pa11y-ci (24/24, 0 errores WCAG2AA en F0/F1–F5) complementa pero no sustituye esta revisión.

---

## 1. Veredicto global

Los fixes F0–F5 declarados están presentes y verificados en los 3 proyectos (toggle accesible, jerarquía de encabezados, skip-link, role=status, logout/baja con confirmación, autocomplete/spellcheck/doble-submit, Intl es-ES, lang, capa propia de foco/motion/táctil/tema, imgs, trackBy/dedupe). La re-auditoría encontró **7 huecos reales** que la remediación no cubrió y **2 regresiones propias** (una introducida en F5 y una en el `v-else` de F1). Todos se corrigieron el mismo día en el grupo F6 del change (`fix/ui-f6-*` no existe: commits `9cda229` angular, `7af64b5` react, `9861af4` vue sobre las ramas f5) y quedaron cubiertos por tests nuevos/actualizados.

## 2. Hallazgos de la re-auditoría → resolución

| # | Hallazgo (proyecto) | Sev | Resolución F6 |
|---|---|---|---|
| R1 | Submenús del drawer móvil inalcanzables en Angular/React: el `main.js` vendido se binda en `DOMContentLoaded` (antes del montaje del SPA, verificado) y la compensación propia `:focus-within` solo aplicaba ≥1280px → Mis datos/Mis cursos/Desconectar/categorías sin ruta en móvil (el mayor hueco de F2.1) | Alta | Estado `dropdown-active` gestionado por el componente con click capturado + `preventDefault` solo bajo 1280px (React `onClickCapture`, Angular `(click.capture)` con `stopImmediatePropagation`; Next Link y RouterLink respetan el evento prevenida). Specs +2 React, +1 Angular |
| R2 | React F5: `.error-form::before { content:"! " }` se pintaba huérfano en los spans `role="alert"` que siempre se renderizan (registro) | Media (regresión) | `.error-form:not(:empty)::before` |
| R3 | Vue F1: `CursoComponent` `<section v-else>` encadenaba con `v-if="error"` → detalle con huecos durante la carga | Media (regresión) | Cadena correcta `v-if/v-else-if/v-else` + guard de test |
| R4 | Conflación error↔vacío sin retry en vistas no cubiertas por F2.13: `react/categoria/[id]`, `react/busqueda`, `react/mis-cursos`, `angular/categoria|busqueda|mis-cursos|valoracion`, `vue3/Categoria|Busqueda|MisCursos|Valoracion` | Media | `cargando` (role=status) + `error` con Reintentar/enlace en las 12 vistas; specs actualizados |
| R5 | `valoracion` Angular con refs `{}` truthy → "Valoración /5 / Fecha " con huecos y "Curso de ," pintados de forma permanente | Media | Inicialización a `null` + guards + estados cargando/error |
| R6 | React `SliderComponent.push` sin `void` ni `encodeURIComponent` (S9383 + rutas rotas con `#`/`?`/`/`); mismo guard de vacío que Angular/Vue | Media | `void push(encodeURIComponent)` + guard vacío/espacios + `priority` en el hero; specs reescritos (el anterior codificaba la ruta rota) |
| R7 | Contrastes AA en capas propias: `vue3/src/styles.css` goldenrod/olivedrab/red (~2.1–4.0:1) | Media | #8a6d00 / #556b2f / #b3261e; logout React #6b7280 |
| R8 | `aria-hidden="true"` sobre contenido significativo (bio del instructor en Angular `curso.component.html:13`) | Media | Retirado; comillas tipográficas |
| R9 | Tipografías: vendido declara Inter/Open Sans/Poppins y ninguna app las carga (sin @font-face/link); bootstrap-icons y FontAwesome con `font-display: block` | Baja | React re-declara @font-face swap (FA + bootstrap-icons); Vue reubica `--font-*` a pila del sistema en overrides.css; Angular: `font-display:swap` FA ya cubierto por su capa; se documenta |
| R10 | Menores de copy: "Cierre de sesion"/"¿Estas"/"Logeado", placeholders sin `…`, `active-class` inválido en React, `aria-describedby` del password en registro React, `serverFetch` 404 marcaba también `error:true`, `main` sin `tabindex="-1"`, Escape sin cerrar drawer (React/Angular), viewport sin `initial-scale` (React), PII en `console.log` de registro Vue + crash `error.response.data` en red, `formError` muerto | Baja | Todos aplicados en F6 (commits de arriba) |

## 3. Aceptados explícitamente (deuda declarada, no corregible sin violar la política de no tocar vendor)

- 6× `transition: all` y `scroll-behavior: smooth` en `main.css` vendido — mitigados por el blanket `prefers-reduced-motion` de la capa propia en los 3; la compensación property-by-property exigiría reescribir selectores vendidos.
- Colores base del drawer móvil del vendor (`rgba(0,0,0,.85)` sobre navy en algunas rutas de `main.css`) — no compensados por capa propia en Angular/React/Vue; riesgo residual limitado a ese contexto.
- Cierre del drawer por backdrop con Escape: el patrón del vendor no lo ofrece; sí hay botón de cierre y Escape propio desde F6.
- `getServerSideProps` de mis-cursos/mis-datos (redirección 307 con `getToken()` en servidor → solo navegable en cliente): defecto preexistente de diseño del espejo React (último touch #297), fuera del alcance WIG; documentado como deuda funcional.
- Compra del carrito sin backend (`/api` aún sin endpoint de compra en el espejo): mensaje de éxito honesto pero la transacción es simulada en los 3 (coherente con Angular/Vue); se mantiene y se documenta aquí.

## 4. Verificación tras F6

- Suites: angular **249/249**, react **201/201**, vue **147/147** (Jest 30 suites, Cypress 16/16 React, 3/3 Vue, lint/tsc/build verdes en los 3; `openspec validate` OK).
- Greps de gate: 0 (headers sin `<h1`, sin `sr-only`, sin `...` en copy, sin `lang="en"`, sin Data Loading) y >0 (Intl, role=status, skip-link, focus-visible/focus-within, reduced-motion, touch-action, color-scheme, theme-color, safe-area, overscroll) en capa propia ×3.
- pa11y-ci local (2026-12-10, informes en `docs/reviews/baseline-2026-12-07/f6-a11y/`): **24/24 URLs, 0 errores** en los 3 proyectos; sin regresión.
