# 🤖 AGENTS.md - Contexto Global del Monorepo TFG UNIR

Este archivo sirve como punto de entrada para Agentes de Inteligencia Artificial que operan en el monorepo. Proporciona una visión general y redirige a la documentación específica de cada submódulo.

## 📋 Descripción del Monorepo

Este repositorio contiene la implementación de una plataforma de cursos online (TFG) utilizando cuatro tecnologías diferentes para fines comparativos:

- **Backend**: Java con Spring Boot.
- **Frontend 1**: Angular.
- **Frontend 2**: React (Next.js).
- **Frontend 3**: Vue 3.

## 🔒 Política de ramas y merges (MUST, aplica a los 4 proyectos)

- **Nunca commitear ni pushear directo a `main`/`master`**, ni force-push. Todo cambio va por
  rama + PR (squash) con Conventional Commits.
- **Prohibido aprobar o fusilar un PR con ANY check fallando o pendiente — incluidos los checks
  que GitHub marca como no requeridos** ("Some non-required checks are failing" es un NO-GO).
  Esperar a que TODOS estén en verde (build, lint, tests unit/E2E, Codacy, CodeQL, Sonar,
  seguridad). La ruleset del repo no lo fuerza: la responsabilidad es de quien (o qué agente)
  fuse.
- **Codacy:** el "Default coding standard" de la org forzaba el tool ESLint8, incapaz de leer
  los `eslint.config.*` flat de los frontends (avalancha `error typed`). Decisión 2026-11-22
  (P2 del plan de CI): en angular/react/vue3 el estándar está desvinculado, ESLint8 desactivado
  y **ESLint9** activo (con "use configuration file" donde Codacy lo detecta). Si vuelve a
  aparecer una ola de anotaciones `ESLint8_*` en un PR, re-aplicar y reanalizar el PR.

## 🗺️ Mapa de Navegación

Para instrucciones detalladas, reglas de codificación y comandos específicos, consulta el `AGENTS.md` de cada proyecto:

| Proyecto | Tecnología Principal | Versión Actual | Ruta a Docs |
|----------|----------------------|----------------|-------------|
| **Backend** | Spring Boot / Java | 4.1.3 / 21 | [backend/AGENTS.md](./backend/AGENTS.md) |
| **Angular** | Angular / TypeScript | 22.2.4 | [angular/AGENTS.md](./angular/AGENTS.md) |
| **React** | Next.js / React | 16.4.6 / 19.3.1 | [react/AGENTS.md](./react/AGENTS.md) |
| **Vue3** | Vue 3 / Vite | 3.5.45 / 8.3.7 | [vue3/AGENTS.md](./vue3/AGENTS.md) |

> **⚠️ IMPORTANTE**: Antes de realizar cambios en un submódulo, LEE SIEMPRE su archivo `AGENTS.md` específico.

## ⚡ Comandos Globales

El monorepo cuenta con scripts para facilitar tareas comunes a nivel global.

### Testing Global
Ejecuta los tests de TODOS los proyectos (Backend + 3 Frontends):
```bash
./scripts/test-all.sh
```

### Actualización de Submódulos
Sincroniza todos los submódulos con sus ramas remotas:
```bash
./scripts/update-all.sh
```
Los cuatro repos (backend, angular, react y vue3) notifican al monorepo mediante
`repository_dispatch` (`submodule-updated`) en cada push a `main`; `update-submodules.yml` actualiza
los punteros y mantiene un cron cada 6 horas como respaldo.

### Auditoría de Seguridad
Ejecuta un análisis de seguridad en todos los proyectos:
```bash
./scripts/security-audit.sh
```

Además lanza la auditoría SCA (Syft + Grype) de cada submódulo con las versiones
fijadas en su `.sca-tools.env`, y falla si Grype detecta CRITICAL/HIGH con parche:
```bash
./scripts/sca-audit.sh
```
Requiere `syft`, `grype` y `jq` en el `PATH`. Los scripts `security-check.sh` de
cada proyecto usan además `osv-scanner` (versión fijada, `2.8.1`) si está
instalado.

Las versiones de Trivy y OSV viven en `.security-tools.env` (fuente única para
CI y scripts locales). `.security-tools.env`, `.github/workflows/trivy.dockerfile` y los workflows
de los cuatro repos deben coincidir; no se usa `:latest` en ninguna imagen.

`sca-audit.sh` comprueba además:

- CodeQL alineado por módulo: existe `.github/workflows/codeql.yml` con los lenguajes esperados
  (`java-kotlin` + `actions` en backend; `javascript-typescript` + `actions` en los frontends), y
  todas las referencias `github/codeql-action/*` están fijadas a un único SHA de 40 caracteres con
  `# vX.Y.Z`.
- `OSV_VERSION` del `.security-tools.env` de cada frontend coincide con el del monorepo, y
  `scripts/security-check.sh` no conserva literales de versión de OSV distintos.
- Las acciones de seguridad compartidas (`codeql-action`, `osv-scanner-action`, `trivy-action`,
  `anchore/sbom-action` y `anchore/scan-action`) tienen el mismo SHA y versión en los cuatro repos;
  una deriva lista módulo, fichero y referencia.
- Test offline de las guardas: `./scripts/tests/sca-audit-sast.test.sh` (fixtures en `mktemp -d`,
  sin red; `passed: 29, failed: 0`). El workflow `.github/workflows/alignment-guards.yml` ejecuta
  ese test y `./scripts/sca-audit.sh --check-alignment` en PRs, push y de forma diaria.

Detalle en `docs/security/alignment-guards.md`.

Los tres frontends tienen además su propio `.security-tools.env` con
`CVE_LITE_VERSION=1.50.0` y `OSV_VERSION=2.8.1` (el backend no aplica: CVE Lite CLI no lee Maven). El
gate local de CVE Lite CLI (`--prod-only --fail-on high` sobre `.cve-lite/baseline.json`)
y la comprobación de que las cuatro declaraciones de versión coinciden se ejecutan con:

```bash
./scripts/cve-lite-audit.sh          # versiones + gate local de angular/react/vue3
./scripts/cve-lite-audit.sh --versions-only
```

Requiere `pnpm`, `jq` y `node_modules` instalado para la auditoría completa de overrides
(en CI sin `node_modules` las reglas OA004/OA006/OA008/OA009 quedan fuera). Detalle del
gate, baseline y límites: `<frontend>/docs/security/cve-lite-cli.md` y
`<frontend>/docs/security/cve-lite-baseline.md`.

### Auditoría de Accesibilidad (pa11y)
Ejecuta pa11y (WCAG2AA) en los 3 frontends y genera informes comparativos (advisory, no falla por hallazgos):
```bash
./scripts/a11y-audit.sh
```
Requiere backend en `:8080` y Chrome del sistema. Informes en `reports/a11y/`.

**Advisories aceptados (sin parche upstream)**: cada proyecto registra los suyos en
`<proyecto>/docs/security/accepted-advisories.md` y un CVE sólo se acepta si **no existe** versión
parcheada publicada. Antes de dar por buena una iteración, revísalos:

```bash
./scripts/check-accepted-advisories.sh
```

Falla si algún advisory aceptado ya tiene parche: entonces se sube la dependencia y se retira el
silencio (`ignoreCves`, lista `ACCEPTED` del gate, dismissal de Dependabot, supresión de
dependency-check) en el proyecto correspondiente, borrando la entrada del registro.

En los frontends el script valida además `.cve-lite/baseline.json`: `expires` vencido (aviso
14 días antes), advisory ya parcheado en OSV, entrada sin `reason`/`expires` y desalineación
baseline ↔ `docs/security/accepted-advisories.md` en ambos sentidos. Toda entrada del baseline
lleva `reason` y `expires`; nunca se acepta un CVE con parche publicado.

## 🔄 Flujo de Trabajo Recomendado para Agentes

1.  **Identificar el Ámbito**: Determina en qué submódulo(s) necesitas realizar cambios.
2.  **Leer Documentación Específica**:
    *   Si trabajas en `backend/`, lee `backend/AGENTS.md`.
    *   Si trabajas en `angular/`, lee `angular/AGENTS.md`.
    *   Etc.
3.  **Seguir Reglas Locales**: Cada proyecto tiene sus propios comandos de test, build y linting. **ÚSALOS**.
    *   *Ejemplo*: Vue3 usa `pnpm type-check`, mientras que Backend usa `./mvnw spotbugs:check`.
4.  **Verificación**: Antes de confirmar cambios, asegúrate de que los tests pasen en el módulo modificado.

## 🛠️ Tecnologías Comunes

- **Gestión de Paquetes (Frontend)**: `pnpm` es el estándar para React y Vue3. Angular utiliza `pnpm` (versión 10.34.9). Verifica siempre el `package.json` local. La versión de pnpm está fijada en los 3 frontends vía `packageManager` en su `package.json` (y `version:` en los workflows del monorepo), resuelta con corepack.
- **Runtime (Frontend)**: Node **24.24.0** (LTS Krypton) en los tres frontends y en el CI del monorepo; fijado con `.nvmrc` y `engines.node` (`>=24.23.0 <25`).
- **Base de Datos**: PostgreSQL para producción, H2 para tests (Backend).
- **CI/CD**: GitHub Actions configurado en `.github/workflows`.

---
**Última actualización de este índice:** Dic 2026 (versiones sincronizadas con los manifests: Spring Boot 4.1.3, Angular 22.2.4, Next 16.4.6 / React 19.3.1, Vue 3.5.45 / Vite 8.3.7, axios 1.21, eslint 9.39.5)
