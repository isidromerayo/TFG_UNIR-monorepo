# Informe: Revisión Web Interface Guidelines — frontends angular / react / vue3

**Fecha:** 2026-12-07
**Método:** skill `web-design-guidelines` (snapshot vercel-labs/web-interface-guidelines@434b7f9, SHA-256 `d246b026…0234`), revisores paralelos por proyecto (agente principal + 3 subagentes en OpenCode)
**Alcance:** 52 ficheros de UI (17 Angular, 20 React, 16 Vue + HTML raíz/estilos globales de cada proyecto). Solo lectura: no se modificó código.
**Relación con pa11y:** complementa la suite `pa11y-ci` (WCAG2AA) ya existente — pa11y NO detecta jerarquía de encabezados, `autocomplete`, `Intl`, hydration mismatch, `prefers-reduced-motion` ni estados de foco del template.

---

## 1. Hallazgos espejo (idénticos en los 3 proyectos)

La app es la misma, triplicada desde la misma plantilla BootstrapMade. Estos 15 patrones se corrigen con la misma decisión tres veces (mismo copy/paste, mismas líneas de `main.css` vendido):

| # | Patrón | Angular | React | Vue 3 |
|---|---|---|---|---|
| M1 | Hamburguesa móvil: `<i>` con click, no `<button>`, sin `aria-label`/teclado (`mobile-nav-toggle`, JS solo escucha `click`) | `header.component.html:10-11` | `HeaderComponent.tsx:91-92` | `HeaderComponent.vue:11-12` |
| M2 | `<h1>` en el logo del header en TODAS las páginas + `<h1>` por vista → múltiples h1, jerarquía rota | `header.component.html:7` | `HeaderComponent.tsx:88` | `HeaderComponent.vue:5-9` |
| M3 | Home con 3 `<h1>` de sección + salto h1→h4 | `home.component.html:7,28,48` (+`11,53`) | `HomeComponent.tsx:14,42,67` (+`20/74`) | `HomeComponent.vue:8,31,50` (+`12,55`) |
| M4 | Enlace "carrito": texto visible DENTRO del `<i aria-hidden>` → nombre accesible vacío; typo `title="carito de la compra"` | `header.component.html:24-25` | `HeaderComponent.tsx:103` | `HeaderComponent.vue:26-27` |
| M5 | Iconos decorativos `<i class="bi …">` sin `aria-hidden="true"` (flechas, chevrones) | busqueda:15-16, categoria:12-13, categorias:9-10, home:14-15,37,57-58, header:16,30 | home:25,51,77, categorias:49-50, busqueda:53, categoria:54-55, header:96,108 | busqueda:17, categoria:14-15, categorias:10, home:16-17,37,57-58, header:17,36 |
| M6 | CERO uso de `Intl.*`: precios crudos sin moneda, fechas ISO del backend sin formatear, sin `tabular-nums` | carrito:15, curso:6-7, categoria:9, valoracion:8 | carrito:68,71, curso:70,72, valoracion:24,33, categoria:51 | carrito:11,15, curso:7-8, valoracion:9,18, categoria:11 |
| M7 | Logout como `<a href="#">`/`<Link href="#">` (debe ser `<button>`), sin confirmación | `header.component.html:34` (+ts:34-38) | `HeaderComponent.tsx:112-115` | `HeaderComponent.vue:40` |
| M8 | Borrar del carrito inmediato, sin confirmación/undo; botones en minúscula y genéricos ("borrar"/"comprar") | `carrito.component.html:11-12,17` (+ts:32-34) | `carrito.tsx:28,69,73` | `CarritoComponent.vue:12,17` |
| M9 | Login/registro sin `autocomplete`, sin `spellcheck=false` en email, sin spinner ni bloqueo de doble-submit durante la petición | acceso:6-11, registro:8-42 | acceso:58-65, registro:91-122 | Acceso:9-17, Registro:10-45 |
| M10 | Tipografía/copy: `...` en vez de `…`; "Categorias"/"Ultimas" sin tilde; placeholders sin `…` ni ejemplo de patrón | busqueda:4, categoria:2, curso:2, no-encontrado:2 | 404:7, index:56 + 5 ficheros "...Data Loading....." | busqueda:5, categoria:3, categorias:3, curso:3, error:3 |
| M11 | Copy en inglés en sitio español: labels "Email address"/"Password", footer "All Rights Reserved" | acceso:6,10; footer:8 | acceso:58,62; Footer:10,13 | Acceso:7,8,12,13; Footer:9 |
| M12 | Sin skip-link pese a existir `<main id="main">`; header `fixed-top` sin `scroll-margin-top` global | `app.component.html:3` | `LayoutComponent.tsx:9` | `App.vue:9` (sin `<main>` siquiera) |
| M13 | Sin `prefers-reduced-motion`, sin `touch-action: manipulation`, sin `-webkit-tap-highlight-color`, sin `theme-color`; `transition: all` ×6 en `main.css` (líneas 209-210/237-238/286-287/524-525/717-718/1527-1528) + `.hero form .form-control:focus { outline:none }` sin reemplazo (~1753-1769) | `main.css` ídem | `main.css` + `globals.css` (sin ninguna regla de foco propia) | `base.css:65-67`, `main.css:14` |
| M14 | Estados vacíos/error ausentes: fetch falla → `console.log` y secciones en blanco; sin loading en home/categorias | categorias:3+ts:24, home:9,30,50 | index:35-40, categorias:41-53 | categorias:4-13, home:33-43,52-64 |
| M15 | Contenido UGC sin `line-clamp`/`break-words`/`min-w-0` → cards rotas con textos largos | valoracion:7-13 | home:20-21,49,74-75 | busqueda:16, categorias:9, home:13,36,56, valoracion:12 |

---

## 2. Hallazgos por proyecto (no compartidos)

### 2.1 Angular — `angular/`

| Archivo:línea | Hallazgo | Severidad |
|---|---|---|
| `acceso/acceso.component.html:6,10` | **`sr-only` no existe en Bootstrap 5.3** (es `visually-hidden`; verificado: cero ocurrencias de `.sr-only` en `bootstrap.min.css`/`main.css`) → label visible sin estilizar | P0 visual |
| `slider/slider.component.ts:20-22` | **Bug**: `goSearch()` navega con query vacío → `/buscar/` rota; falta guard | P0 |
| `registro/registro.component.html:50` | `[disabled]="f.invalid"`: el usuario no descubre qué falta; contradice la regla (submit activo + errores inline + foco al primer error) | P1 |
| `registro/registro.component.ts:44-46` | `alert()` nativo en lugar de feedback accesible | P1 |
| `mis-datos/mis-datos.component.html:5,7` | `usuario` puede ser `null` (`auth.service.ts:32-43`) → template revienta/queda vacío; sin estado "sin sesión"; pares etiqueta/valor como `<div>` planos (mejor `<dl>`) | P0 |
| `slider/slider.component.html:6-10` | Texto lorem en producción; `12`: `type="text"` → `type="search"`, sin `autocomplete`; `17-19`: `<div class="row gy-4">` vacío (markup muerto) | P2/P3 |
| `index.html:14,16` | Scripts vendor sin `defer` (bloquean render) | P4 |
| `no-encontrado.component.html:5,7-9` | `<img>` sin `width/height` (CLS); `<pre>` para mensaje de error | P1/P4 |
| `styles.css:65-69` | `.fecha` sin formato (vedi M6) | P3 |
| `*ngFor` sin `trackBy` | busqueda:9, carrito:11, categoria:4, categorias:3, home:9,30,50 | P4 (menor) |

### 2.2 React — `react/`

| Archivo:línea | Hallazgo | Severidad |
|---|---|---|
| `components/HeaderComponent.tsx:70` | **`getToken()` (localStorage) leído DURANTE el render → hydration mismatch SSR/cliente**: el servidor pinta "Registro/Acceso", el cliente "Privado" | **P0** |
| `pages/categoria/[id].tsx:71-75` | `getServerSideProps` sin comprobar `res.ok`: un 404/500 propaga el payload de error y revienta el render (`data.id` undefined) | **P0** |
| `pages/valoracion/[id].tsx:57-63` | Ídem: 3 fetch en GSSP sin `res.ok` | **P0** |
| `components/HeaderComponent.tsx:79-80` | Header completo sustituido por "...Data Loading....." → navegación desaparece + layout shift | P0 |
| `pages/_document.tsx:7` | `<Html lang="en">` en sitio 100% español | P0 (i18n) |
| `pages/_document.tsx:12-18` + `styles/external.css:1-4` | CSS de vendor duplicado (`<link>` en `_document` + `@import` en `external.css`): doble cadena bloqueante de render; dos fuentes de verdad (`/assets/vendor` vs `styles/`) | P4 perf |
| `styles/main.css:411-416` | Dropdown escritorio solo `:hover`, sin `:focus-within` → submenús inalcanzables por teclado | P1 |
| `components/HeaderComponent.tsx:95` | `className="active"` hardcodeado en Home en todas las rutas (link activo no refleja estado) | P2 |
| `styles/globals.css:12-23,95-98` | `.icono-carrito` duplicado con tamaños contradictorios (64px vs 24px); `.pagina-datos` duplicado; `margin-top: 10em` hardcodeado | P4 |
| `styles/globals.css:100-103` | `.error-form { color: red }`: contraste ~4:1 límite + señal solo cromática (falta icono/texto) | P1 |
| `acceso.tsx:40`, `registro.tsx:55`, `carrito.tsx:41,50`, `HeaderComponent.tsx:76` | `router.push` como promesa flotante (Sonar S9383) | P2 |
| `pages/index.tsx:56` + 6 ficheros | "...Data Loading....." sin `role="status"`; reemplaza todo el layout (CLS) | P1 |
| `pages/curso/[id].tsx:22,61` | Fallo de red indistinguible de 404 ("Curso no encontrado"); sin enlace de retorno (dead-end) | P1 |
| `pages/valoracion/[id].tsx:31-33` | `className=""` (basura de plantilla) | P4 |

### 2.3 Vue 3 — `vue3/`

| Archivo:línea | Hallazgo | Severidad |
|---|---|---|
| `components/CategoriaComponent.vue:20` | **Bug empty state**: `v-if="cursos.length < 0"` nunca es cierto → "Sin cursos en esta categoría" jamás se muestra (debe ser `=== 0`) | **P0** |
| `components/MisCursosComponent.vue:4-6` | **`<section>` completamente vacía**: la página no renderiza nada (ni listado, ni empty state); `isLogin`/`usuario` (L23-24) nunca se usan | **P0** |
| `components/MisDatosComponent.vue:21` | `JSON.parse(getUser())` sin guard → crash sin sesión; sin enlace a `/acceso` | **P0** |
| `components/ValoracionComponent.vue:9` | `valoracion.fecha`/`puntuacion` sin guard `v-if="valoracion"` (L11) → parpadeo `undefined` | P0 |
| `components/CursoComponent.vue:3,44-46` | Si el fetch falla, el título queda **"Cargando…" para siempre**: sin estado de error | P0 |
| `index.html:2` | `lang="en"` en sitio español | P0 (i18n) |
| `components/AccesoComponent.vue:46` + `HeaderComponent.vue:85` | `location.replace()` fuerza recarga completa de la SPA teniendo router (L45 comentado) | P2 |
| `assets/base.css:39-51` | Dark theme sin `color-scheme: dark` → scrollbars/inputs nativos/date-pickers en modo claro | P1 |
| `assets/main.css:14` | `transition: 0.4s` ≡ `transition: all` | P4 |
| `components/SliderComponent.vue:7-8` | `<h2>` del hero ANTES del `<h1>` de la página (jerarquía invertida); lipsum en latín en producción (L8-10); input búsqueda sin `name`/`autocomplete` (L12); `<img>` above-fold sin `width/height` (L21) | P1/P3 |
| `components/ErrorComponent.vue:6,8-10` | `<img>` sin dimensiones; `<pre>` para el error; sin acción de siguiente paso | P1/P4 |
| `components/RegistroComponent.vue:45,91` | `loading=true` (L91) nunca se usa en plantilla ni se resetea; foco no movido al primer error (L114-119) | P2 |
| `components/CarritoComponent.vue:56` | "¿Estas seguro…" → "¿Estás seguro…" | P3 |

---

## 3. Ficheros sin hallazgos

- Angular: `footer.component.html` ✓ (menor: copy inglés M11), `mis-cursos.component.html` ✓
- React: `components/MenuCategoriaComponent.tsx` ✓, `styles/vendor.css` ✓ (vacío), `services/session.ts` ✓, `store/useCartStore.ts` ✓
- Vue 3: ninguno (17/17 ficheros con al menos un hallazgo)

## 4. Resumen por severidad

| Severidad | Angular | React | Vue 3 | Total |
|---|---|---|---|---|
| **P0** bugs funcionales / crashes / hydration | 2 | 4 | 6 | 12 |
| **P1** a11y estructural (teclado, foco, roles, landmarks, estados) | ~12 | ~10 | ~12 | ~34 |
| **P2** formularios (autocomplete, doble-submit, guards) | ~8 | ~8 | ~9 | ~25 |
| **P3** i18n / copy / Intl | ~10 | ~12 | ~14 | ~36 |
| **P4** CSS/rendimiento (transition, reduced-motion, dedupe, defer) | ~8 | ~10 | ~6 | ~24 |

Plan de remediación por fases con verificación: `docs/plans/2026-12-07-wig-remediacion-frontends.md`.
