# Change: Identidad visual común, refresh de portada/tarjetas y versión desplegada en el pie

## Why

La remediación WIG (F2.2) sustituyó el `<h1>` del logo por `<span class="logo-text">` en los tres frontends y le aplicó `color: var(--color-default)` (`#0a0d13`). En Angular el header tiene fondo rojo `#b52e31`: el texto del logo pasó de blanco a casi negro y perdió contraste (3.15:1, AA justo para texto grande, visualmente ilegible). Además, los tres proyectos han divergido en acabados (tarjetas sin estilo común, hero y secciones sin jerarquía visual compartida, colores de framework usados solo en el header) y el pie no permite saber qué versión está desplegada. Es el momento de fijar una identidad visual común —respetando el color de cada framework— y hacer visible la versión publicada.

## What Changes

- **Fix del logo del header**: `.logo-text` usa el color de tinta adecuado al fondo del header de cada framework (blanco sobre el rojo Angular; tinta oscura sobre azul React y verde Vue), con contraste AA ≥ 4.5:1.
- **Identidad visual común (capa propia, sin tocar vendor)**: tokens compartidos por framework (`--color-accent`, `--color-accent-strong`, `--color-on-accent`, radios, sombras, espaciados) aplicados a header, footer, hero, títulos de sección, botones, enlaces y estados. Angular rojo `#b52e31`, React azul `#7cc5d9`, Vue verde `#42b883` con derivados que garantizan contraste.
- **Refresh de portada (home + hero)**: hero con overlay y jerarquía comunes en los tres; encabezados de sección con acento por framework; búsqueda con botón en color de acento.
- **Refresh de tarjetas**: tarjetas de curso/opinión/actualización con el mismo tratamiento (fondo, borde, radio, sombra, hover, fila de metadatos con valoración/fecha como chips, enlace "Ver detalle" con icono) en portada y listados, manteniendo intactos los estados cargando/error/vacío.
- **Versión desplegada en el pie**: inyectar `package.json.version` en el build de cada frontend y mostrarla en el footer como `Versión vX.Y.Z` (el release workflow ya fija la versión en `package.json` antes de construir la imagen).
- **Accesibilidad y WIG preservados**: sin cambios en skip-link, foco visible, reduced-motion, `lang="es"` ni en los estados ya cubiertos por `frontend/ui-guidelines`; pa11y debe seguir en 0 errores.

## Capabilities

### New Capabilities

- `frontend/visual-identity` — contrato de identidad visual compartida de los tres frontends: paleta y tokens con color de acento por framework, contraste del logo del header, refresh de portada y tarjetas, y versión desplegada visible en el pie.

### Modified Capabilities

- Ninguna (los requisitos de accesibilidad, copy y estados de `frontend/ui-guidelines` no cambian; esta capability nueva añade el contrato visual y de versión).

## Impact

- Frontends (los tres): capa de estilos propia (`styles.css` Angular, `styles/globals.css` React, `src/assets/overrides.css` Vue), plantillas de header/footer/home y tarjetas (`.html`/`.tsx`/`.vue`), `environment`/`next.config.js`/`vite.config.ts` para inyectar la versión.
- Tests unitarios/componentes de header, footer y home en los tres repos; E2E y a11y sin cambios funcionales.
- Ficheros vendor (`main.css`, `all.min.css`, bootstrap) NO se tocan.
- Sin cambios de dependencias ni lockfiles; `package.json.version` no se toca (lo gestiona el release workflow).
