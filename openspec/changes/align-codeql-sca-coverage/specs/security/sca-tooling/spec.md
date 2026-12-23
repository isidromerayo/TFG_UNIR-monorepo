# Spec Delta

## ADDED Requirements

### Requirement: Fuente única de la versión de OSV Scanner
La versión de OSV Scanner MUST declararse una sola vez en `OSV_VERSION` del `.security-tools.env` del monorepo, y los workflows de los cuatro repositorios, las pistas de instalación de sus scripts locales y su documentación de seguridad MUST reflejar esa misma versión en la misma iteración en que cambia.

#### Scenario: Bump sin actualizar la fuente de verdad
- **WHEN** los workflows de los repositorios fijan `osv-scanner-action` a una versión distinta de `OSV_VERSION`
- **THEN** `scripts/sca-audit.sh` falla indicando el pin del workflow y la versión declarada en `.security-tools.env`

#### Scenario: Bump coordinado
- **WHEN** se publica una nueva versión de OSV Scanner y se actualizan a la vez `OSV_VERSION`, los pines de los cuatro repositorios, las pistas de `scripts/security-check.sh` y las tablas de `docs/security/`
- **THEN** `scripts/sca-audit.sh` reporta alineación para los cuatro módulos y la corrida local usa la misma versión que CI

#### Scenario: Versión obsoleta en material de apoyo
- **WHEN** un script o documento del proyecto sigue citando una versión de OSV Scanner distinta de `OSV_VERSION`
- **THEN** la revisión de la iteración lo señala como deriva pendiente y se corrige antes de cerrar el bump

### Requirement: Los bumps de Dependabot no dejan el gate en rojo
Un bump de una herramienta de seguridad gestionada por Dependabot MUST fusionarse junto con el cambio del monorepo que actualice su fuente de verdad y los punteros de submódulo correspondientes.

#### Scenario: PRs de submódulo fusionadas primero
- **WHEN** se fusionan las PRs Dependabot de los repositorios sin el PR del monorepo
- **THEN** la siguiente corrida de `scripts/sca-audit.sh` en `main` falla y el cambio se considera incompleto

#### Scenario: Bloque completo fusionado
- **WHEN** se fusionan las PRs de los repositorios y el PR del monorepo con `OSV_VERSION` y punteros actualizados
- **THEN** `main` queda con el gate de SCA en verde y las cuatro revisiones de módulo informativas
