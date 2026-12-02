# Spec Delta

## MODIFIED Requirements

### Requirement: Equivalencia de CI entre los tres frontends
Los repositorios angular, react y vue3 MUST usar el mismo conjunto de acciones con versiones alineadas en sus workflows equivalentes (`node.js`, `tests`, `security`, `sca`, `codeql`), de modo que las diferencias de CI no sesguen la comparación entre frameworks.

#### Scenario: Comparación de acciones entre frontends
- **WHEN** se comparan las referencias `uses:` de angular, react y vue3
- **THEN** toda acción presente en uno de los tres aparece en los otros dos con la misma versión, sin acciones desactualizadas o ausentes en un frontend respecto a los otros

#### Scenario: Workflow SCA presente en los tres frontends
- **WHEN** se listan los workflows de angular, react y vue3
- **THEN** los tres incluyen un workflow `sca` con las mismas acciones de Syft y Grype y las mismas versiones fijadas
