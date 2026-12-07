# angular/routing Specification

## Purpose

Define el contrato de navegación de la app Angular: paths públicos y privados, redirects, guard de autenticación y la carga diferida del componente de cada ruta.

## Requirements

### Requirement: Carga diferida de componentes de ruta

La app SHALL cargar el componente de cada ruta bajo demanda (en la primera navegación a esa ruta) en lugar de empaquetar todos los componentes enrutados en el chunk inicial.

#### Scenario: Primera visita a una ruta

- **WHEN** el usuario navega por primera vez a una ruta con componente (p. ej. `/categorias`)
- **THEN** el router solicita el componente de esa ruta en diferido y la vista se renderiza sin errores

#### Scenario: Chunk inicial sin componentes de rutas

- **WHEN** se construye la app para producción y se inspecciona el chunk inicial
- **THEN** el código de los componentes enrutados no forma parte del chunk inicial (viaja en chunks separados por ruta)

### Requirement: Contrato de navegación preservado

La tabla de rutas SHALL mantener los paths, redirects y guards existentes: rutas públicas (`home`, `registro`, `categorias`, `categoria/:id`, `curso/:id`, `valoracion/:id`, `buscar/:search`, `carrito`, `acceso`), rutas privadas (`mis-datos`, `mis-cursos`) protegidas por el guard de autenticación, redirect de la ruta raíz a `/home` y vista de "no encontrado" para cualquier path no mapeado.

#### Scenario: Ruta privada sin sesión

- **WHEN** un usuario sin sesión activa navega a `/mis-datos` o `/mis-cursos`
- **THEN** el guard de autenticación bloquea la vista privada y navega a `/acceso`

#### Scenario: Ruta inexistente

- **WHEN** el usuario navega a un path que no existe en la tabla de rutas
- **THEN** se muestra la vista de "no encontrado"

#### Scenario: Ruta raíz

- **WHEN** el usuario abre la app en la ruta raíz (`/`)
- **THEN** se le redirige a `/home`
