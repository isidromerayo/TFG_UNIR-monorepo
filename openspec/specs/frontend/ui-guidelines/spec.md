# frontend/ui-guidelines Specification

## Purpose

Define el contrato de cumplimiento de las Web Interface Guidelines en los tres frontends del TFG (Angular, React, Vue 3): navegación accesible por teclado, jerarquía de encabezados, estados empty/loading/error reales, formularios usables y seguros, contenido formateado en español y respeto de las preferencias del usuario.

## Requirements

### Requirement: Navegación principal operable por teclado
Todos los controles de navegación primaria de los tres frontends (menú móvil y submenús de escritorio) SHALL ser operables exclusivamente con teclado, con el estado de apertura expuesto en el DOM.

#### Scenario: Alternar el menú móvil con teclado
- **GIVEN** una viewport móvil en cualquiera de los 3 frontends
- **WHEN** el usuario enfoca el botón de la hamburguesa y pulsa Enter o Espacio
- **THEN** el menú se abre y el atributo `aria-expanded` del botón pasa a `true` (y `false` al cerrarlo)

#### Scenario: Submenú de escritorio alcanzable por foco
- **WHEN** el enlace padre de un dropdown de escritorio recibe foco de teclado
- **THEN** el submenú se vuelve visible y sus enlaces son tabulables (equivalente al comportamiento `:hover`)

### Requirement: Nombres accesibles y iconos decorativos ocultos
Todo enlace o botón cuyo único contenido sea un icono SHALL exponer un nombre accesible, y los iconos puramente decorativos SHALL quedar ocultos a tecnologías de asistencia.

#### Scenario: Enlace del carrito
- **WHEN** se consulta el nombre accesible del enlace del carrito en el header
- **THEN** es exactamente "Carrito" (el texto visible está fuera del `<i aria-hidden="true">`)

#### Scenario: Icono decorativo
- **GIVEN** cualquier template de los 3 proyectos
- **WHEN** un icono Bootstrap (clase `bi`) acompaña a un texto visible
- **THEN** el elemento del icono lleva `aria-hidden="true"`

### Requirement: Un único encabezado h1 por ruta con jerarquía correcta
Cada ruta de los tres frontends SHALL renderizar exactamente un `<h1>` que identifique el contenido de la página, sin saltos de nivel en la jerarquía; el logotipo del header NO SHALL ser un `<h1>`.

#### Scenario: Jerarquía en el home
- **WHEN** se renderiza la página principal en cualquiera de los 3 frontends
- **THEN** hay exactamente un `<h1>` (el titular del hero) y las secciones usan `<h2>`, sin saltos h1→h4

#### Scenario: Logo no es h1
- **WHEN** se renderiza el header en cualquier ruta
- **THEN** el logotipo es texto plano (`<span>`/`<a>`) y no contribuye al árbol de encabezados

### Requirement: Skip-link y landmark main
Toda página SHALL ofrecer un enlace "Saltar al contenido" como primer elemento enfocable que desplace el foco al contenido principal, existente bajo un landmark `<main id="main">`.

#### Scenario: Primer tabulable es el skip-link
- **WHEN** el usuario pulsa Tab al cargar cualquier ruta
- **THEN** el primer elemento enfocado es el enlace "Saltar al contenido" y, al activarlo, el foco pasa a `#main`

### Requirement: Estados empty, loading y error reales en vistas de datos
Toda sección alimentada por datos SHALL distinguir y renderizar estado vacío, carga y error; la carga SHALL anunciarse con un elemento `<output>` (papel `status` implícito) en copy comprensible en español, y el error SHALL ofrecer una acción (reintentar o retorno).

#### Scenario: Categoría sin cursos
- **GIVEN** una categoría cuyo listado resuelve vacío
- **WHEN** se renderiza la vista en Vue/Angular/React
- **THEN** aparece "Sin cursos en esta categoría" (no queda la sección en blanco)

#### Scenario: Fallo de red en el detalle de curso
- **WHEN** la petición del curso falla
- **THEN** la vista muestra un mensaje de error con acción y NO se queda indefinidamente en "Cargando…"

#### Scenario: Loading anunciado
- **WHEN** cualquier bloque de la página está cargando datos
- **THEN** existe un nodo `<output>` (papel `status` implícito) cuyo texto es "Cargando…" (nunca "...Data Loading.....")

### Requirement: Integridad del render en servidor (React)
Las páginas de React con `getServerSideProps` SHALL validar la respuesta del backend antes de inyectar props, y el primer render del cliente SHALL coincidir con el HTML servido (sin leer `localStorage` durante el render).

#### Scenario: Backend responde 404
- **GIVEN** una ruta `categoria/[id]`, `valoracion/[id]` o `curso/[id]`
- **WHEN** el backend responde 404/5xx o un payload sin `id`
- **THEN** la página renderiza `notFound` o un error explícito, sin lanzar excepción en el render

#### Scenario: Sin hydration mismatch en el header
- **WHEN** el header se hidrata con sesión activa en localStorage
- **THEN** el primer render coincide con el markup SSR y el menú privado aparece solo tras montar (sin console error de hidratación)

### Requirement: Vistas dependientes de sesión con guard sin sesión
Las vistas que requieren usuario SHALL detectar la ausencia de sesión sin lanzar excepciones y mostrar una invitación de acceso coherente con el router de cada framework.

#### Scenario: Mis datos sin sesión
- **GIVEN** `getUser()` nulo en localStorage
- **WHEN** se abre la página de datos personales (Angular y Vue)
- **THEN** no hay excepción ni pantalla vacía: se muestra un estado "sin sesión" con enlace a la página de acceso

#### Scenario: Valoración antes de resolver
- **WHEN** la vista de valoración se renderiza antes de que resuelvan sus datos
- **THEN** no aparece la cadena "undefined" en el DOM (el bloque de fecha/puntuación está guardado por `v-if`)

### Requirement: Formularios accesibles con envío seguro
Los formularios de acceso y registro de los tres frontends SHALL declarar `autocomplete` y `spellcheck="false"` (emails), mantener el botón de envío activo hasta el submit mostrando errores inline asociados por `aria-describedby` con anuncio (`role="alert"`/`aria-live`), enfocar el primer error, impedir el doble envío durante la petición y usar SweetAlert2 (nunca `alert()` nativo) para el feedback global.

#### Scenario: Submit con campos vacíos
- **WHEN** el usuario envía el registro con errores
- **THEN** cada campo inválido muestra su mensaje inline vinculado por `aria-describedby` y el foco va al primer campo con error (el botón no estaba deshabilitado sin explicación)

#### Scenario: Doble clic durante la petición
- **GIVEN** un servicio mock lento
- **WHEN** el usuario hace doble clic en enviar
- **THEN** el servicio se llama una sola vez y la UI muestra el estado de envío

### Requirement: Confirmación de acciones destructivas
El cierre de sesión y la eliminación de una línea del carrito SHALL requerir confirmación (o ventana de deshacer) antes de mutar el estado.

#### Scenario: Quitar del carrito
- **WHEN** el usuario pulsa "Quitar del carrito {título}"
- **THEN** el store no muta hasta que confirma el diálogo; si cancela, el artículo permanece

### Requirement: Contenido formateado según locale es-ES
Importes y fechas SHALL mostrarse formateados con `Intl` en locale `es-ES` (moneda EUR, fechas legibles), los importes del carrito SHALL usar cifras tabulares, y los tres documentos raíz SHALL declarar `lang="es"`.

#### Scenario: Precio en el carrito
- **GIVEN** un producto con precio `12.5`
- **WHEN** se renderiza la fila del carrito en cualquiera de los 3 frontends
- **THEN** se muestra "12,50 €" producido por el helper `Intl.NumberFormat` compartido del proyecto

#### Scenario: Idioma del documento
- **WHEN** se sirve cualquier página
- **THEN** el elemento `<html>` tiene `lang="es"` (no queda ningún `lang="en"`)

### Requirement: Copy coherente en español sin texto de plantilla
Todo el texto visible de la UI SHALL estar en español, con tipografía correcta (elipsis `…`, tildes, Title Case en acciones), nombres de botón/enlace específicos y sin lorem ipsum.

#### Scenario: Sin residuos de plantilla
- **WHEN** se auditan los templates de los 3 proyectos
- **THEN** no existen cadenas "Email address", "Password", "All Rights Reserved", "Data Loading" ni texto lipsum, y `grep` de `...` (tres puntos) en templates devuelve 0

### Requirement: Respeto de preferencias del usuario y foco visible
La capa propia de estilos de cada frontend SHALL proveer indicador de foco visible allí donde el vendor lo suprime, desactivar animaciones bajo `prefers-reduced-motion`, declarar `color-scheme` y `<meta name="theme-color">`, y aplicar `touch-action: manipulation` a los elementos interactivos, sin modificar los ficheros CSS vendidos.

#### Scenario: Foco visible en la búsqueda del hero
- **WHEN** el input de búsqueda del hero recibe foco por teclado
- **THEN** muestra un anillo de foco (el `outline: none` del vendor está compensado con un override propio en `:focus-visible`)

#### Scenario: Reduced motion
- **GIVEN** el SO en modo "reducir movimiento"
- **WHEN** se navega la app
- **THEN** las transiciones de tema y animaciones del preloader quedan desactivadas vía `@media (prefers-reduced-motion: reduce)` en la capa propia
