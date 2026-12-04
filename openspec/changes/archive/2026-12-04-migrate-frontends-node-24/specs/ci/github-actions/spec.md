# Spec Delta

## MODIFIED Requirements

### Requirement: Homogeneidad de runtime entre repositorios
Los workflows de todos los repositorios MUST usar runtimes consistentes: la compilación y el análisis del backend, incluido el job correspondiente del monorepo, MUST usar JDK 21; los frontends MUST usar Node 24.23.0 (LTS Krypton); y pnpm MUST ser `10.17.1`, declarado explícitamente o resuelto desde el campo `packageManager`.

#### Scenario: JDK del backend en el monorepo
- **WHEN** el workflow `ci-simple.yml` del monorepo prepara la compilación del backend
- **THEN** `actions/setup-java` configura `java-version: '21'`, igual que los workflows del repositorio backend

#### Scenario: Versión de Node en los frontends
- **WHEN** los jobs de angular, react y vue3 preparan Node con `actions/setup-node`
- **THEN** todos fijan `node-version: '24.23.0'` y no queda ninguna referencia a `22.x`

#### Scenario: Versión de pnpm en los frontends
- **WHEN** los jobs de angular, react y vue3 instalan dependencias
- **THEN** se usa pnpm `10.17.1` y `pnpm install --frozen-lockfile` tiene éxito
