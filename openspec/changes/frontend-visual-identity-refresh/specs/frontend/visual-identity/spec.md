# frontend/visual-identity Specification

## Purpose

Define la identidad visual compartida de los tres frontends del TFG (Angular, React y Vue 3): una misma estructura y acabados (header, hero, secciones, tarjetas, footer) con el color de acento propio de cada framework, contraste AA en todos los textos y la versión desplegada visible en el pie.

## ADDED Requirements

### Requirement: Identidad visual común con acento por framework
Los tres frontends SHALL compartir la misma estructura visual (header fijo, hero, títulos de sección, rejilla de tarjetas, footer) y los mismos tokens de diseño (radios, sombras, espaciados, tipografía) en su capa propia de estilos. Cada framework SHALL usar su acento —Angular rojo `#b52e31`, React azul `#7cc5d9`, Vue verde `#42b883`— con derivados hover/focus de contraste AA (≥ 4.5:1 texto, ≥ 3:1 UI) sin tocar el CSS vendido.

#### Scenario: Header con el acento del framework
- **WHEN** se renderiza el header en Angular, React y Vue 3
- **THEN** el fondo usa el color de acento del framework correspondiente y los textos/iconos del header cumplen contraste AA sobre él

#### Scenario: Derivados de acento con contraste
- **WHEN** se hace hover/focus sobre un botón primario, enlace de acento o anillo de foco
- **THEN** el color resultante mantiene ≥ 4.5:1 (texto) o ≥ 3:1 (UI) respecto a su fondo en los tres frontends

#### Scenario: Vendor intacto
- **WHEN** se revisa el diff de los tres repositorios
- **THEN** los ficheros CSS vendidos (`main.css`, `all.min.css`, bootstrap) no tienen cambios; todo el nuevo estilo vive en la capa propia de cada proyecto

### Requirement: Logo del header legible
El texto del logo (`.logo-text`) de cada frontend SHALL usar la tinta adecuada al fondo de su header y mantener una relación de contraste ≥ 4.5:1: blanco sobre el rojo de Angular y tinta oscura sobre el azul de React y el verde de Vue.

#### Scenario: Angular logo en blanco sobre el header rojo
- **WHEN** se renderiza el header de Angular
- **THEN** `.logo-text` se muestra en blanco y el contraste con `#b52e31` es ≥ 4.5:1 (no vuelve el color oscuro `#0a0d13`)

#### Scenario: Contraste suficiente en React y Vue
- **WHEN** se renderiza el header de React o Vue 3
- **THEN** `.logo-text` usa la tinta oscura (o blanca sobre un acento oscurecido) con contraste ≥ 4.5:1 frente al fondo del header

### Requirement: Portada con jerarquía visual común
La portada (home) de los tres frontends SHALL presentar el mismo orden y jerarquía: hero con un único `<h1>`, texto de apoyo, buscador con botón en color de acento, y las secciones "Cursos destacados", "Opiniones" y "Últimas actualizaciones" con título de sección con acento y rejilla de tarjetas; los estados cargando/error/vacío existentes SHALL mantenerse.

#### Scenario: Hero común
- **WHEN** se carga el home en Angular, React y Vue 3
- **THEN** el hero muestra un solo `<h1>` ("Encuentra tu curso"), el buscador con botón de acción y el mismo espaciado/estructura visual

#### Scenario: Títulos de sección con acento
- **WHEN** se renderiza una sección de la portada
- **THEN** su `<h2>` comparte tipografía/tamaño y lleva el indicador de acento del framework

#### Scenario: Estados preservados
- **WHEN** una sección de la portada está cargando, falla o está vacía
- **THEN** se siguen mostrando los estados existentes (`<output>` "Cargando…", error con "Reintentar", vacío) con el estilo común de estado

### Requirement: Tarjetas uniformes en portada y listados
Las tarjetas de curso, opinión y actualización (en portada y en los listados de categoría/búsqueda) SHALL compartir el mismo tratamiento visual en los tres frontends: superficie con borde y radio común, sombra sutil con elevación en hover, padding consistente, metadatos (valoración/fecha) en chips legibles y enlace de acción con icono en color de acento; el texto largo no SHALL desbordar y la tarjeta SHALL ser operable por teclado.

#### Scenario: Tarjeta de curso homogénea
- **WHEN** se compara una tarjeta de curso de la portada y de un listado en los tres frontends
- **THEN** comparten fondo, borde, radio, sombra, padding y estructura de contenido

#### Scenario: Hover y foco visibles
- **GIVEN** una tarjeta con enlace
- **WHEN** se pasa el ratón o se enfoca con teclado
- **THEN** la tarjeta se eleva sutilmente y el enlace muestra el anillo de foco visible existente

### Requirement: Versión desplegada visible en el pie
Cada frontend SHALL mostrar en su footer la versión desplegada en formato `vX.Y.Z` (texto "Versión vX.Y.Z"), obtenida en tiempo de build desde `package.json.version` sin peticiones de red en runtime, visible en todas las rutas y accesible como texto; en producción SHALL coincidir con la versión del release/tag que publicó la imagen.

#### Scenario: Versión en el footer
- **WHEN** se renderiza cualquier ruta en Angular, React o Vue 3
- **THEN** el footer muestra "Versión vX.Y.Z" con la versión de `package.json` usada en el build

#### Scenario: Coincidencia con la release
- **GIVEN** la release `v0.4.6` (Angular), `v0.3.4` (React) o `v0.3.3` (Vue 3) publicada por el workflow Release
- **WHEN** se construye la imagen con `VERSION` igual a esa release
- **THEN** la versión mostrada en el footer es `v0.4.6` / `v0.3.4` / `v0.3.3` respectivamente

### Requirement: Sin regresiones de accesibilidad ni de las guías WIG
Los cambios visuales SHALL conservar los requisitos vigentes de `frontend/ui-guidelines`: skip-link, landmark `main`, foco visible, `prefers-reduced-motion`, `lang="es"` y contraste AA; la auditoría pa11y (htmlcs+axe, WCAG2AA) SHALL permanecer en 0 errores en los tres frontends.

#### Scenario: pa11y sin errores
- **WHEN** se ejecuta la auditoría pa11y sobre las rutas de cada frontend tras el refresh
- **THEN** no aparecen errores de accesibilidad nuevos

#### Scenario: Preferencias respetadas
- **GIVEN** el SO con "reducir movimiento"
- **WHEN** se navega tras el refresh
- **THEN** las nuevas transiciones/hover quedan desactivadas por la regla `prefers-reduced-motion` existente
