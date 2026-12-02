# Línea base SCA (Syft + Grype)

**Fecha:** 2026-11-30
**Herramientas:** Syft 1.57.2 · Grype 0.122.1 (coinciden con `.sca-tools.env`)
**Base de datos de Grype:** última publicada en la fecha del escaneo

## Metodología

Se escanearon las imágenes ya construidas en el entorno local con `grype podman:<imagen> -o json`.
Las imágenes locales no se reconstruyeron para esta línea base; su antigüedad va de 2 días a 2 meses,
por lo que los recuentos reflejan también la edad de cada imagen. Tras fijar las bases por digest
(tarea 2.x) se reconstruirán y se refrescarán estos números.

Para el SBOM de repositorio se usó `syft dir:<proyecto> -o cyclonedx-json`, excluyendo `node_modules`
en los frontends.

## Imágenes

| Imagen local | Edad aprox. | Critical | High | Medium | Low | Total | CRIT/HIGH con parche |
|---|---|---:|---:|---:|---:|---:|---:|
| `spring-backend-tfg:latest` | 4 semanas | 3 | 36 | 552 | 150 | 742 | 39 |
| `frontend-angular-tfg:test` | 9 días | 21 | 70 | 20 | 3 | 114 | 81 |
| `frontend-react-tfg:test` | 8 horas | 1 | 24 | 21 | 1 | 47 | 15 |
| `frontend-vue-tfg:test` | 2 días | 21 | 70 | 20 | 3 | 114 | 81 |
| `postgres-tfg:latest` | 2 meses | 31 | 279 | 220 | 61 | 734 | 200 |

## SBOM de repositorio

| Proyecto | Componentes | Hallazgos con parche | Veredicto con `severity-cutoff: high` |
|---|---:|---|---|
| angular | 1259 | 2 Medium (`minimatch`) | Pasa |
| backend (sólo `pom.xml`) | 43 | 0 | Pasa |

**Limitación registrada:** `syft dir:backend` cataloga sólo las dependencias declaradas en `pom.xml`
(43 componentes) y no resuelve las transitivas. El SBOM del backend debe generarse desde
`target/backend.jar` tras `./mvnw package`, tal y como fija el diseño (D4). Los frontends sí
resuelven transitivas desde `pnpm-lock.yaml` (1.259 componentes en Angular).

## Consecuencias para el gate

- Las cinco imágenes tienen vulnerabilidades `CRITICAL`/`HIGH` **con parche disponible**, por lo que
  el gate de release (`only-fixed: true`) **fallará de forma inmediata**. Es el comportamiento
  esperado: el gate convierte en bloqueante una deuda que hasta ahora era invisible.
- Antes de habilitar el gate hay dos vías, no excluyentes: actualizar las bases a digests ya
  parcheados (Dependabot tras el pin) o reducir el hallazgo en las dependencias de aplicación.
  No se aceptan excepciones para CVEs con parche.
- El escaneo de repositorio (SBOM) no bloquea hoy: Angular sólo tiene 2 `Medium` con parche y el
  backend, sobre `pom.xml`, ninguno.
