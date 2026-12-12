# Baseline de greps mecánicos — 2026-12-08

Comandos de `docs/plans/2026-12-07-wig-remediacion-frontends.md` F0.2, ejecutados desde la raíz del monorepo el 2026-12-08.
Los greps del plan apuntan a `angular/src`/`vue3/src` en general y casan con CSS vendor; para el gate se usa el conteo **sin vendor** (capa propia: `styles.css`, `globals.css`, `assets/base.css`, `assets/main.css` de cada proyecto y templates). Cada fase F1–F5 re-ejecuta su grep y el PR adjunta el diff de conteos.

## Patrones a ELIMINAR (esperar >0 inicio → 0 final)

### `...` en templates Angular (→ F4 copy)
- Comando: `grep -rn '\.\.\.' angular/src --include='*.html' | grep -v spec`
- **Conteo inicial: 5**
  - `angular/src/app/components/header/header.component.html:21:            <li><a [routerLink]="['/categorias']" routerLinkActive="active">...</a></li>`
  - `angular/src/app/components/busqueda/busqueda.component.html:4:            No hay resultados para el texto indicado, revise o refine la palabra de búsqueda...`
  - `angular/src/app/components/curso/curso.component.html:2:    <h1>{{ curso?.titulo || 'Cargando...' }}</h1>`
  - `angular/src/app/components/no-encontrado/no-encontrado.component.html:2:    <h1>Página no encontrada...</h1>`
  - `angular/src/app/components/categoria/categoria.component.html:2:    <h1>Categoria <span class="destacar-palabra">{{categoria.nombre}}</span>, sus cursos...</h1>`

### `sr-only` Angular (→ F2.5)
- Comando: `grep -rn 'sr-only' angular/src --include='*.html'`
- **Conteo inicial: 2**
  - `angular/src/app/components/acceso/acceso.component.html:6:                <label for="inputEmail" class="sr-only">Email address</label>`
  - `angular/src/app/components/acceso/acceso.component.html:10:                <label for="inputPassword" class="sr-only">Password</label>`

### `mobile-nav-toggle` en markup (→ F2.1: referencia, no se espera 0: migra a <button>)
- Comando: `grep -rn 'mobile-nav-toggle' */src */components */pages 2>/dev/null | grep -v '\.js\|\.css'`
- **Conteo inicial: 6**
  - `angular/src/app/components/header/header.component.html:10:    <i class="mobile-nav-toggle mobile-nav-show bi bi-list"></i>`
  - `angular/src/app/components/header/header.component.html:11:    <i class="mobile-nav-toggle mobile-nav-hide d-none bi bi-x"></i>`
  - `vue3/src/components/HeaderComponent.vue:11:      <i class="mobile-nav-toggle mobile-nav-show bi bi-list"></i>`
  - `vue3/src/components/HeaderComponent.vue:12:      <i class="mobile-nav-toggle mobile-nav-hide d-none bi bi-x"></i>`
  - `react/components/HeaderComponent.tsx:91:                    <i className="mobile-nav-toggle mobile-nav-show bi bi-list"></i>`
  - `react/components/HeaderComponent.tsx:92:                    <i className="mobile-nav-toggle mobile-nav-hide d-none bi bi-x"></i>`

### <h1> en headers de los 3 (→ F2.2)
- Comando: `grep -rn '<h1' angular/src/app/components/header react/components/HeaderComponent.tsx vue3/src/components/HeaderComponent.vue`
- **Conteo inicial: 3**
  - `angular/src/app/components/header/header.component.html:7:      <h1>TFG - FFJ: AEP</h1>`
  - `react/components/HeaderComponent.tsx:88:                        <h1>TFG - FFJ: AEP</h1>`
  - `vue3/src/components/HeaderComponent.vue:8:        <h1>TFG - FFJ: AEP</h1>`

### lang="en" en HTML raíz (→ F4.3)
- Comando: `grep -rn 'lang="en"\|lang=.en.' angular/src/index.html react/pages/_document.tsx vue3/index.html`
- **Conteo inicial: 2**
  - `react/pages/_document.tsx:7:      <Html lang="en">`
  - `vue3/index.html:2:<html lang="en">`

### transition: all / outline: none en capa propia (→ F2.11/F5.2; vendor excluido por definición)
- Comando: `grep -rn 'transition: all\|outline *: *none' angular/src/styles.css react/styles/globals.css vue3/src/assets/base.css vue3/src/assets/main.css`
- **Conteo inicial: 0**

## Reglas AUSENTES (esperar 0 inicio → >0 final)

### `Intl.` en código de los frontends (→ F4.1/4.2)
- Comando: `grep -rn 'Intl\.' angular/src/app react/components react/pages vue3/src/components`
- **Conteo inicial: 0**

### `prefers-reduced-motion`/`overscroll-behavior`/`touch-action`/`color-scheme`/`theme-color`/`safe-area-inset` — capa propia (→ F2.11/F5) [sin vendor, que sí las trae]
- Comando: `grep -rn 'prefers-reduced-motion\|overscroll-behavior\|touch-action\|color-scheme\|theme-color\|safe-area-inset' angular/src react/styles vue3/src`
- **Conteo inicial: 1**
  - `vue3/src/assets/base.css:39:@media (prefers-color-scheme: dark) {`

## Notas de divergencia con el plan (F0.2)

1. **`transition: all`/`outline: none` en capa propia → conteo 0 con el grep literal del plan**, pero el hallazgo existe en otra forma: `vue3/src/assets/main.css:14` usa `transition: 0.4s` (≡ `all`, ya declarado en el plan F5.2) y `vue3/src/assets/base.css:65` abre un bloque `transition:` multilínea (propiedades de tema). `outline: none` solo vive en el vendor (fuera del gate por decisión del plan). **Gate real de F2.11/F5.2:** grep propio extendido `transition: *0\.[0-9]|transition: all|transition:$` en los 4 ficheros de capa propia → 0, más los overrides `:focus-visible` presentes.
2. **Greps de "reglas ausentes" con 1 sola coincidencia**: es `prefers-color-scheme` (casa con el subpatrón `color-scheme`). La propiedad **`color-scheme:` declarada sigue ausente** en los 3 (F5.1), igual que `prefers-reduced-motion`, `touch-action`, `theme-color`, `safe-area-inset` y `overscroll-behavior` en capa propia. Para el gate final usar grep de palabra: `grep -rn 'color-scheme: *\(light\|dark\)' ...`.
3. `mobile-nav-toggle` (6 ocurrencias: 2 por proyecto en header) es **referencia, no métrica >0→0**: F2.1 conserva la clase en el nuevo `<button>` (design D2); el verificador de F2.1 es el test de `aria-expanded`, no este grep.
