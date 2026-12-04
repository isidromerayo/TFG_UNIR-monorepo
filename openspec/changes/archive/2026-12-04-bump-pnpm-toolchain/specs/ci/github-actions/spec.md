# Spec Delta

## MODIFIED Requirements

### Requirement: Los bumps preservan el comportamiento de las pipelines
Las actualizaciones de versiones MUST mantener inalterados los jobs, pasos, artefactos y semántica de disparo de los workflows existentes; el pipeline MUST seguir funcionando tras los cambios.

#### Scenario: Ejecución verde tras los bumps
- **WHEN** se abre un PR con los cambios y se ejecutan `CI Simple - All Projects` y `Update Submodules`
- **THEN** ambos workflows completan con éxito, los informes de Trivy y las auditorías de pnpm se suben como artefactos, y `Update Submodules` sigue pudiendo commitear y pushear actualizaciones de submódulos

#### Scenario: Sin cambios de versión de pnpm
- **WHEN** los jobs de frontend ejecutan la instalación con `pnpm/action-setup` actualizado
- **THEN** se usa pnpm `10.34.9`, en coherencia con el campo `packageManager` de los `package.json` de cada frontend (la acción corre en la raíz del monorepo, que carece de `packageManager`, por lo que la versión se declara explícitamente en el workflow), y `pnpm install --frozen-lockfile` tiene éxito

### Requirement: Homogeneidad de runtime entre repositorios
Los workflows de todos los repositorios MUST usar runtimes consistentes: la compilación y el análisis del backend, incluido el job correspondiente del monorepo, MUST usar JDK 21; los frontends MUST usar Node 24.23.0 (LTS Krypton); y pnpm MUST ser `10.34.9`, declarado explícitamente o resuelto desde el campo `packageManager`.

#### Scenario: JDK del backend en el monorepo
- **WHEN** el workflow `ci-simple.yml` del monorepo prepara la compilación del backend
- **THEN** `actions/setup-java` configura `java-version: '21'`, igual que los workflows del repositorio backend

#### Scenario: Versión de Node en los frontends
- **WHEN** los jobs de angular, react y vue3 preparan Node con `actions/setup-node`
- **THEN** todos fijan `node-version: '24.23.0'` y no queda ninguna referencia a `22.x`

#### Scenario: Versión de pnpm en los frontends
- **WHEN** los jobs de angular, react y vue3 instalan dependencias
- **THEN** se usa pnpm `10.34.9` y `pnpm install --frozen-lockfile` tiene éxito
