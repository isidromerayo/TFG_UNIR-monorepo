# Guardas de alineación SCA y CodeQL

`scripts/sca-audit.sh` recorre los cuatro submódulos (`backend`, `angular`, `react`, `vue3`) y falla
si la configuración de seguridad deriva entre repositorios o respecto al `.security-tools.env` del
monorepo. Esta página resume qué comprueba tras el change `align-codeql-sca-coverage`.

## Comprobaciones por módulo

1. **Versiones Syft/Grype** (`check_sca_versions`): `.sca-tools.env` define `SYFT_VERSION` y
   `GRYPE_VERSION`; todos los `uses: anchore/sbom-action` y `uses: anchore/scan-action` pasan su
   `syft-version`/`grype-version`; algún workflow carga `.sca-tools.env`; no hay literales distintos.
2. **Trivy y pin de OSV** (`check_security_tools`): `.security-tools.env` del monorepo está
   completo (`TRIVY_VERSION`, `TRIVY_DIGEST`, `OSV_VERSION`); `trivy.dockerfile` usa
   `aquasec/trivy:<versión>@<digest>`; los workflows usan `aquasecurity/trivy-action` con
   `version: v<TRIVY_VERSION>` y fijan `osv-scanner-action` con `# v<OSV_VERSION>`.
3. **OSV por proyecto**: si el módulo tiene `.security-tools.env`, debe definir `OSV_VERSION` y
   coincidir con el del monorepo; `scripts/security-check.sh` no debe contener literales de
   descarga `vX.Y.Z` distintos de `OSV_VERSION`.
4. **CodeQL alineado** (`check_sast_alignment`):
   - existe `.github/workflows/codeql.yml` en el módulo;
   - la matriz analiza los lenguajes esperados: `java-kotlin` y `actions` en `backend`;
     `javascript-typescript` y `actions` en `angular`, `react` y `vue3`;
   - todas las referencias `github/codeql-action/*` de los workflows están fijadas a un SHA de 40
     caracteres hexadecimales con comentario `# vX.Y.Z`;
   - todas las referencias de un mismo repositorio comparten un único SHA y una única versión; si hay
     varias, el error lista los SHA y las versiones en conflicto.
5. **Acciones de seguridad compartidas** (`check_shared_actions_alignment`): `github/codeql-action`,
   `osv-scanner-action`, `aquasecurity/trivy-action`, `anchore/sbom-action` y `anchore/scan-action`
   están presentes en los cuatro repositorios con el mismo SHA y versión; si un repositorio falta o
   difiere, falla listando el módulo, el fichero y la referencia rezagada.
6. **Gate local Grype**: escanea el SBOM de cada módulo con `--only-fixed --fail-on high` y falla
   ante `CRITICAL`/`HIGH` con parche.

## Ejecución local

```bash
./scripts/sca-audit.sh                    # auditoría completa (requiere syft, grype, jq)
./scripts/sca-audit.sh --check-alignment  # solo versiones/pines y acciones compartidas (sin SBOM/Grype)
./scripts/tests/sca-audit-sast.test.sh    # test offline de las guardas (mktemp -d, sin red)
```

El workflow `.github/workflows/alignment-guards.yml` ejecuta el test offline y
`./scripts/sca-audit.sh --check-alignment` en `pull_request`, `push` a `main`/`develop` y
diariamente, para detectar derivas entre los cuatro repositorios sin depender de ejecuciones
manuales. Además, `update-submodules.yml` ejecuta esas mismas guardas antes de commitear los
punteros actualizados de los submódulos (sus commits llevan `[skip ci]`, por lo que no disparan
`alignment-guards.yml`).

Salida esperada por módulo cuando todo está alineado:

```text
✅ Versiones fijadas desde .sca-tools.env: syft 1.57.2, grype 0.122.1 (…)
✅ Trivy 0.77.0 y OSV 2.8.1 fijados en dockerfile y workflows.
✅ CodeQL alineado: lenguajes (<lenguajes>) y github/codeql-action v4.39.7 con un único SHA.
✅ Acciones de seguridad compartidas alineadas en los cuatro repositorios.
```

El test offline cubre: fixture alineado, falta de `codeql.yml`, lenguaje esperado ausente, dos
SHAs/versiones de `github/codeql-action` en un mismo repo (con la lista de versiones en conflicto),
referencia sin pin, `OSV_VERSION` de proyecto distinto del monorepo, `OSV_VERSION` ausente, literal
OSV obsoleto en `scripts/security-check.sh`, pin de `osv-scanner-action` desalineado, acción
compartida con versión/SHA distinto entre repositorios (con repo/fichero en el mensaje), acción
compartida ausente en un módulo y el modo `--check-alignment` sin syft/grype instalados.

## Referencias

- Workflows y detalle por proyecto: `<proyecto>/docs/security/sast-codeql.md`.
- Herramientas y umbrales: `backend/docs/security/sca-tooling.md` y docs equivalentes de frontends.
- Versiones fijadas: `.security-tools.env` (Trivy/OSV/CVE Lite), `.sca-tools.env` por módulo
  (Syft/Grype) y `.github/workflows/trivy.dockerfile`.
- Versiones por proyecto de OSV Scanner: `<frontend>/.security-tools.env`.
