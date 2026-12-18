# Design — Identidad visual común, refresh de portada/tarjetas y versión en el pie

## Context

Ver `proposal.md` — Why. Estado observado:

- Los tres frontends comparten la plantilla BootstrapMade (vendor `main.css`/bootstrap) y una capa propia de overrides: `TFG_UNIR-angular/src/styles.css`, `TFG_UNIR-react/styles/globals.css`, `TFG_UNIR-vue3/src/assets/overrides.css`.
- El header usa una clase de color por framework: `.color-angular-rojo` (`#b52e31`), `.color-react-azulclaro` (`#7cc5d9`), `.color-vue-verde` (`#42b883`).
- La regla F2.2 de los tres proyectos fija `.header .logo .logo-text { color: var(--color-default) }` (`#0a0d13`). El vendor tenía `.header .logo h1 { color: #fff }`. Contraste calculado: blanco sobre rojo Angular = **6.18:1** (AA), tinta oscura sobre rojo = **3.15:1** (límite de texto grande, regresión visual); tinta oscura sobre azul React = **10.04:1**; sobre verde Vue = **7.79:1**; blanco sobre azul/verde falla (1.94:1 / 2.50:1).
- La portada y las tarjetas (`.featured-services .service-item`, `.portada-cards`) apenas tienen estilos propios: el vendor define poco y los tres divergen en detalles.
- `package.json.version` se actualiza en la release (`chore(release): X.Y.Z`), que construye la imagen con `--build-arg VERSION=X.Y.Z`; `VERSION` solo alimenta la label OCI de la imagen, no la app.

## Goals / Non-Goals

- **Goals**: identidad visual común con acento por framework en la capa propia; logo legible (AA) en los tres headers; refresh de hero, secciones y tarjetas de portada y listados; versión desplegada visible en el footer; sin regresiones WIG/a11y.
- **Non-Goals**:
  - Tocar ficheros CSS vendor (`main.css`, bootstrap, iconos).
  - Cambiar la estructura funcional de rutas, servicios, estados ni dependencias.
  - Añadir tema oscuro o selector de tema (sigue solo tema claro).
  - Cambiar el flujo de release o `package.json.version`.

## Decisions

### D1 — Tokens de color por framework (contraste verificado)

Cada capa propia define en `:root` un bloque de identidad visual con los mismos nombres de variable:

| Token | Angular | React | Vue 3 |
|---|---|---|---|
| `--color-accent` | `#b52e31` | `#7cc5d9` | `#42b883` |
| `--color-on-accent` | `#ffffff` | `#0a0d13` | `#0a0d13` |
| `--color-accent-hover` | `#9f282b` | `#65b6cc` | `#36a071` |
| `--color-accent-strong` (enlaces/foco sobre blanco) | `#8a2326` | `#14677c` | `#2a7f5d` |
| `--color-accent-soft` (chips/fondos suaves) | `#fbeaea` | `#e8f5f9` | `#e6f6ee` |
| `--color-accent-soft-ink` | `#7a1f22` | `#0b4f61` | `#1e5b40` |

Contraste comprobado: `on-accent` sobre `accent` y sobre `accent-hover` ≥ 5.9:1 en los tres; `accent-strong` sobre `#fff` = 8.94 / 6.44 / 4.89; `accent-soft-ink` sobre `accent-soft` = 8.82 / 8.18 / 7.15. Tokens comunes de forma: `--radius-card: .75rem`, `--radius-pill: 999px`, `--shadow-card`, `--shadow-card-hover`, `--space-section: clamp(2rem, 5vw, 4rem)`.

### D2 — Una sola capa de estilos por repo, con selectores/estructura homólogos

Los tokens y reglas viven al final de la capa propia de cada repo (secciones comentadas `/* Identidad visual */`), sin tocar vendor. Se reutilizan las clases existentes (`.header`, `.logo-text`, `.navbar`, `.hero`, `.featured-services`, `.service-item`, `.portada-cards`, `.footer`, `.listado-categorias`) y se añaden clases comunes nuevas mínimas: `.ui-section-title`, `.ui-card`, `.ui-card-meta`, `.ui-chip`, `.ui-link-arrow`, `.app-version`. Así las plantillas cambian poco y los tests existentes de texto/selectores siguen valiendo.

### D3 — Fix del logo y tinta del header por framework

`.header .logo .logo-text` pasa a `color: var(--color-on-accent)` → blanco en Angular, tinta oscura en React y Vue. Los enlaces de navegación del header sobre fondo de acento usan `--color-on-accent` (con `--color-accent-hover`/subrayado en hover) para cumplir AA también en React/Vue (hoy el vendor usa blanco al 85%, que sobre `#7cc5d9` no llega a 2:1). El panel móvil mantiene su fondo oscuro con texto claro.

### D4 — Refresh de portada y tarjetas

- **Hero**: mismo layout en los tres; overlay del hero con `--color-accent-strong` en gradiente (en lugar del azul fijo `#0e1d34`), botón "Buscar" con `--color-accent` + `--color-on-accent` y hover `--color-accent-hover`.
- **Títulos de sección** (`.ui-section-title`): mismo tamaño/peso y barra de acento (`border-left: 4px solid var(--color-accent)` o `::after`), manteniendo el `<h2>`.
- **Tarjetas** (`.service-item` / `.ui-card` en portada y listados): fondo blanco, borde `1px solid color-mix(...)`, radio `--radius-card`, sombra `--shadow-card`, padding `1.5rem`, `display:flex` columna con pie alineado; hover: `--shadow-card-hover` + `translateY(-2px)` (respetando `prefers-reduced-motion`); títulos en `--color-accent-soft-ink` o `--color-secondary`; metadatos en `.ui-chip` (fondo `--color-accent-soft`, texto `--color-accent-soft-ink`, radio pill); enlace con `.ui-link-arrow` en `--color-accent-strong`.
- **Listados** (`.listado-categorias`, búsqueda, carrito): reutilizan la misma clase de tarjeta/encabezado para que la imagen sea única.
- Enlaces generales y anillo `:focus-visible` pasan a `--color-accent-strong`/`--color-accent` por framework.

### D5 — Versión desplegada: fuente única `package.json.version`, inyectada en build

Cada frontend expone una constante `APP_VERSION` (formato `X.Y.Z`) leída de `package.json` en tiempo de build (sin fetch en runtime) y el footer renderiza `<p class="app-version">Versión v{{version}}</p>` (texto plano accesible):

- **Angular**: helper `src/app/utils/app-version.ts` que importa `package.json` de forma estática (`resolveJsonModule: true` en `tsconfig.app.json`/`tsconfig.spec.json`). Fallback `'0.0.0'` si no hubiera versión.
- **React**: `next.config.js` lee `require('./package.json').version` y lo expone en `env: { NEXT_PUBLIC_APP_VERSION }`, que Next inlinea en cliente y servidor (el `Dockerfile` ya copia `package.json` antes de `pnpm run build`).
- **Vue 3**: `vite.config.ts` lee `package.json` y lo inyecta con `define: { __APP_VERSION__: JSON.stringify(version) }`; declaración en `env.d.ts` (`declare const __APP_VERSION__: string`).

El release workflow fija `package.json.version = release_version` antes del build, por lo que la versión del footer coincide con el tag `vX.Y.Z` y con la label OCI `VERSION`. No requiere cambios en Dockerfiles ni en el workflow.

### D6 — Verificación y a11y

Tests unitarios/componentes nuevos: `.logo-text` presente y texto de versión en el footer (y `APP_VERSION` igual a `package.json.version`). Se mantiene `getComputedStyle`-free (los tests no calculan color; el contraste se valida en design con la tabla D1 y con pa11y en la ejecución manual). `pnpm a11y` sin errores nuevos; `prefers-reduced-motion` cubre las nuevas transiciones al estar definidas con la regla blanket existente, pero las nuevas `transition`/`transform` se añaden dentro de esa misma política.

## Risks / Trade-offs

- [Import de `package.json` en Angular fuera de `src/` puede requerir ajuste de tsconfig/build] → plan B: script `prebuild` mínimo que genere `src/environments/version.ts` desde `package.json`; se valida con `pnpm build` en la tarea de cada repo.
- [Especificidad de overrides frente al vendor] → selectores con la misma especificidad que las reglas vendidas ya sobrescritas por la capa propia (`.header .logo .logo-text`, `.navbar a`, `.service-item`); sin `!important` salvo el blanket de reduced-motion existente.
- [Tests de snapshot/DOM que asumen textos del footer] → actualizar expectations de footer (copyright + versión) en los tres repos.
- [En `main` la versión mostrada será la del último release hasta el siguiente release PR] → es el comportamiento esperado ("versión desplegada"); no se deriva del commit.

## Migration Plan

1. Rama + PR por repo: Angular, React, Vue 3 (cada uno con su capa de estilos, templates y tests); PR de spec/archivo en monorepo al final.
2. Verificación por repo: tests unitarios/componentes, build/lint, `pnpm a11y` (con backend si aplica) y revisión visual.
3. Tras fusionar, el siguiente release de cada repo publicará la versión en el footer (sin cambios en el workflow).
4. Rollback: revertir los commits de cada repo; sin estado persistente ni migraciones.

## Open Questions

- Ninguna.
