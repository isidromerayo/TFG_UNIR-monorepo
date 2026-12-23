# 🔒 Estado de Seguridad - Proyectos TFG UNIR

**Fecha de auditoría**: 29 de junio de 2026

---

## 📊 Resumen General

| Proyecto | Vulnerabilidades | Dependencias Desactualizadas | Estado |
|----------|------------------|------------------------------|--------|
| **Backend** | ✅ 0 | ✅ 0 | ✅ Seguro |
| **React** | ✅ 0 | ✅ 0 | ✅ Seguro |
| **Angular** | ✅ 0 | ✅ 0 | ✅ Seguro |
| **Vue3** | ✅ 0 | ✅ 0 | ✅ Seguro |
| **TOTAL** | **✅ 0** | **✅ 0** | **✅ Seguro** |

---

## 🧩 Cobertura SCA y CVE Lite (actualización 2026-12-23)

| Proyecto | Gates y herramientas | CVE Lite CLI 1.50.0 (gate prod) | Baseline | Hallazgos `--all` (dev-only) |
|---|---|---|---|---|
| Backend | dependency-check + OSV + Trivy + Syft/Grype | No aplica (Maven) | — | — |
| Angular | `pnpm audit --prod`, OSV, Trivy `fs`, Syft/Grype | 0 hallazgos, exit 0 | 0 entradas | 2 paquetes dev-only medium (4 advisories) + 69 higiene overrides |
| React | `pnpm audit --prod`, OSV, Trivy `fs`, Syft/Grype | 0 hallazgos, exit 0 | 0 entradas | 3 paquetes dev-only medium (5 advisories) + 34 higiene overrides |
| Vue3 | `pnpm audit --prod`, OSV, Trivy `fs`, Syft/Grype | 0 hallazgos, exit 0 | 0 entradas | 5 paquetes dev-only medium (7 advisories) + DM001 + PD002 |

- **Job nuevo** en `security.yml` de angular/react/vue3: `cve-lite` con
  `OWASP/cve-lite-cli@8081f6f9… # v1.50.0`, `version` desde `.security-tools.env`,
  `prod-only`, `fail-on: high`, SARIF a Code Scanning, artefactos y comentario delta en PR.
- **Aceptaciones**: `.cve-lite/baseline.json` (0 entradas) + `docs/security/accepted-advisories.md`
  (0 entradas); `./scripts/check-accepted-advisories.sh` valida caducidad, parche OSV y cruce en ambos
  sentidos.
- **CVE remediados (2026-12-23)**: `domutils` 4.1.2 y `parse5` 8.1.1 con overrides + patch de `isTag` para `cheerio`; el gate `SBOM + Grype (repositorio)` deja de fallar por `domutils@3.2.2`/`parse5@7.3.0/8.0.1`.
- **Medición completa**: `<frontend>/docs/security/cve-lite-baseline.md`; guía:
  `<frontend>/docs/security/cve-lite-cli.md`.
- **Límite conocido**: CVE Lite CLI 1.50.0 no lee el bloque `overrides` de `pnpm-workspace.yaml`
  (Vue3, 42 overrides); la higiene completa de overrides requiere `node_modules` y se ejecuta en local.

---

## 🎯 Proyecto Backend (Spring Boot)

### Estado de Versión
```
Versión: 3.5.16 (Junio 2026)
Java: 21
```

### Vulnerabilidades
```
✅ No vulnerabilities found by OWASP Dependency Check
```

### Dependencias Críticas
| Paquete | Versión | Estado |
|---------|---------|--------|
| Spring Boot | 3.5.16 | ✅ Actualizado |
| Spring Security | Managed by SMB | ✅ Actualizado |
| Hibernate | Managed by SMB | ✅ Actualizado |
| RestAssured | Managed by SMB | ✅ Actualizado |

### Calidad de Código
- ✅ **Cobertura**: 99%
- ✅ **SonarQube**: Pass
- ✅ **SpotBugs**: 0 errores

---

## 🎯 Proyecto React (Next.js)

### Vulnerabilidades
```
✅ No known vulnerabilities found
```

### Estado de Versión
- **Next.js**: 16.2.4 (Actualizado)
- **React**: 19.2.4 (Actualizado)
- **TypeScript**: 5.9.3 (Actualizado)

### Recomendaciones
- ✅ **Next.js 16**: Implementado
- ✅ **TypeScript 5.9**: Implementado
- 🔄 Mantener monitoreo de nuevas versiones de Cypress y ESLint.

---

## 🎯 Proyecto Angular

### Vulnerabilidades
```
✅ No known vulnerabilities found
```

### Estado de Versión
- **Angular**: 21.2.11 (Actualizado)
- **TypeScript**: 5.9.3 (Actualizado)
- **Cypress**: 15.9.0 (Actualizado)

### Recomendaciones
- ✅ **Angular 21**: Implementado
- ✅ **TypeScript 5.9**: Implementado
- 🔄 Explorar la migración a componentes standalone y el uso de signals.

---

## 🎯 Proyecto Vue3

### Vulnerabilidades
```
✅ No known vulnerabilities found
```

### Estado de Versión
- **Vue**: 3.5.33 (Actualizado)
- **Vite**: 7.3.2 (Actualizado)
- **Vitest**: 4.0.16 (Actualizado)
- **TypeScript**: 5.9.3 (Actualizado)

### Recomendaciones
- ✅ **Vite 7**: Implementado
- ✅ **Vitest 4**: Implementado
- ✅ **Remover @types/cypress deprecado**: Completado
- 🔄 Aumentar la cobertura de tests unitarios y de componentes.

---

## 🛡️ Estrategia de Actualización Recomendada

### Fase 1: Actualizaciones Seguras (Inmediato)

**Prioridad Alta**:
1. ✅ Remover `@types/cypress` deprecado en Vue3
2. ✅ Actualizar TypeScript a 5.9.3 en los 3 proyectos
3. ✅ Actualizar herramientas de linting (ESLint, Prettier)
4. ✅ Actualizar tipos (@types/*)

**Comandos**:
```bash
# Vue3
cd TFG_UNIR-vue3
pnpm remove @types/cypress
pnpm update eslint-plugin-vue prettier typescript @vue/tsconfig

# React
cd ../TFG_UNIR-react
pnpm update @types/node eslint react react-dom typescript

# Angular
cd ../TFG_UNIR-angular
pnpm update sweetalert2 typescript zone.js
```

### Fase 2: Actualizaciones Mayores (Planificado)

**Prioridad Media** (próxima semana):
1. 🔄 Cypress 15 (los 3 proyectos)
2. 🔄 Vite 7 (Vue3)
3. 🔄 Vitest 4 (Vue3)

**Prioridad Baja** (próximo mes):
1. 🔄 Next.js 16 (React) - Requiere revisión exhaustiva
2. 🔄 Angular 21 (Angular) - Requiere Angular Update Guide
3. 🔄 Jasmine 5 (Angular)

### Fase 3: Monitoreo Continuo

**Automatización**:
- ✅ Dependabot configurado (checks diarios)
- ✅ Security workflow (auditoría diaria)
- ✅ PRs automáticas de Dependabot

**Revisión Manual**:
- 📅 Semanal: Revisar PRs de Dependabot
- 📅 Mensual: Ejecutar `pnpm outdated` manualmente
- 📅 Trimestral: Actualizar dependencias mayores

---

## 📋 Checklist de Actualización

### Antes de Actualizar
- [ ] Leer changelog de la dependencia
- [ ] Revisar breaking changes
- [ ] Crear rama específica para la actualización
- [ ] Hacer backup del lockfile

### Durante la Actualización
- [ ] Ejecutar `pnpm update <package>`
- [ ] Revisar cambios en lockfile
- [ ] Ejecutar `pnpm install` para verificar

### Después de Actualizar
- [ ] `pnpm type-check` (si aplica)
- [ ] `pnpm lint`
- [ ] `pnpm test-headless`
- [ ] `pnpm build`
- [ ] Probar manualmente en desarrollo
- [ ] Commit con mensaje descriptivo
- [ ] Crear PR con descripción de cambios

---

## 🎯 Conclusiones

### Estado General
✅ **Excelente**: Los 3 proyectos tienen **0 vulnerabilidades conocidas**

### Acciones Recomendadas

**Completado** ✅:
1. ✅ Remover `@types/cypress` deprecado en Vue3
2. ✅ TypeScript 5.9.3 en los 3 proyectos
3. ✅ Cypress v15 en los 3 proyectos
4. ✅ Vite 7 y Vitest 4 en Vue3
5. ✅ Next.js 16 (React)
6. ✅ Angular 21 (Angular)

**Monitoreo Continuo**:
1. 🔄 Mantener dependencias actualizadas vía Dependabot
2. 🔄 Revisar PRs de Dependabot semanalmente

### Monitoreo
- ✅ Dependabot activo y generando PRs
- ✅ Security workflows ejecutándose diariamente
- ✅ Sin vulnerabilidades críticas detectadas

---

**Próxima revisión**: 29 de julio de 2026  
**Responsable**: @isidromerayo  
**Estado**: ✅ Todos los proyectos seguros

---

## 📌 Advisories aceptados (sin parche upstream)

Un advisory sólo se acepta si **no existe** versión parcheada publicada. Cada proyecto lleva su
registro en `docs/security/accepted-advisories.md` y se revisa en cada iteración:

```bash
./scripts/check-accepted-advisories.sh     # wrapper del monorepo (todos los submódulos)
```

Falla si algún advisory aceptado ya tiene parche → subir la dependencia y retirar el silencio en ese
proyecto, borrando la entrada del registro.

| Proyecto | Registro | Estado (2026-10-30) |
|----------|----------|---------------------|
| Backend | `backend/docs/security/accepted-advisories.md` | sin advisories aceptados |
| Angular | `angular/docs/security/accepted-advisories.md` | sin advisories aceptados |
| React | `react/docs/security/accepted-advisories.md` | sin advisories aceptados |
| Vue3 | `vue3/docs/security/accepted-advisories.md` | `extract-zip@2.0.1` (`GHSA-jmr9-qjv8-65gv`, `GHSA-7pqw-9j4j-h8q3`, dev-only) |

---

## 🔎 SCA: Syft + Grype (2026-11-30)

Cobertura nueva sobre lo que se publica, no sólo sobre las dependencias declaradas:

| Objetivo | SBOM (Syft) | Vulnerabilidades (Grype) | Gate |
|---|---|---|---|
| Repo backend (JAR) | `backend-sbom.cdx.json` | `sca.yml` | CRITICAL/HIGH con parche |
| Repo angular/react/vue3 | `<repo>-sbom.cdx.json` | `sca.yml` | CRITICAL/HIGH con parche |
| Imagen `spring-backend-tfg` | `spring-backend-tfg-image-sbom.cdx.json` | release + cron | CRITICAL/HIGH con parche |
| Imágenes `frontend-*-tfg` (x3) | `frontend-<framework>-tfg-image-sbom.cdx.json` | release + cron | CRITICAL/HIGH con parche |
| Imagen `postgres-tfg` | `postgres-tfg-image-sbom.cdx.json` | `db-image.yml` + cron | CRITICAL/HIGH con parche |

- Imágenes base fijadas por digest; Dependabot (`docker`) las renueva.
- Primera medición: `docs/security/sca-baseline.md` (documento **global del monorepo**, no por proyecto).
- **Estado conocido:** Tomcat está fijado a 11.0.29 (`pom.xml`), que corrige los 2 `CRITICAL` y
  6 `HIGH` que bloqueaban el gate. Queda aceptado `CVE-2026-133325` (`tomcat-embed-core` 11.0.29,
  parche en 11.0.30 sin publicar), declarado en `.grype.yaml` y en
  `backend/docs/security/accepted-advisories.md`; el sweep de advisories fallará en cuanto se
  publique 11.0.30.
