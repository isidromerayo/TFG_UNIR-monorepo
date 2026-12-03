# Design

## Context

Ver `proposal.md` para la motivación. El estado actual relevante:

- Backend: `trivy fs` (gate `CRITICAL,HIGH`, `--ignore-unfixed`), OSV Scanner (gate) y OWASP
  Dependency-Check (semanal, sólo informe).
- Frontends: `pnpm audit --prod` (gate), OSV y Snyk (`continue-on-error`).
- Monorepo: Trivy `fs` informativo con imagen pinneada en `.github/workflows/trivy.dockerfile`.
- Cinco imágenes publicadas (backend, angular, react, vue3, postgres-tfg) sin escanear, sin SBOM.
- Las imágenes base usan tags mutables y ningún `dependabot.yml` de proyecto declara `docker`.

Syft `1.57.2` cataloga `pnpm-lock.yaml` (transitivas, runtime) y `pom.xml`/JAR; Grype `0.122.1`
escanea imágenes, directorios y SBOM. Las actions oficiales son `anchore/sbom-action` `v0.24.4` y
`anchore/scan-action` `v7.4.3`.

## Goals / Non-Goals

**Goals:**

- Cubrir con evidencia (SBOM + veredicto) las cinco imágenes que se publican.
- Que un CVE con parche en una imagen bloquee el release, y que un CVE nuevo en una imagen ya
  publicada se detecte al día siguiente.
- Paridad entre la ejecución local y CI: mismas versiones de Syft y Grype.

**Non-Goals:**

- Retirar Trivy, `pnpm audit`, OSV o Dependency-Check.
- Firmar/atestar SBOM, VEX o publicar en Dependency-Track.
- Escanear licencias (queda para una iteración posterior; el SBOM ya las expondrá cuando se active
  la búsqueda de licencias).

## Decisions

### D1. Syft para SBOM, Grype para vulnerabilidades, con frontera explícita respecto a Trivy

Syft genera el SBOM; Grype lo escanea y también escanea imágenes. Trivy conserva exactamente sus
gates actuales (`fs` en backend y el informativo del monorepo); **no se añade `trivy image`**.

La frontera evita dos gates sobre la misma superficie con bases de datos distintas:

```
 dependencias declaradas (repo)  ->  Trivy fs / OSV / pnpm audit   (sin cambios)
 imagen publicada                ->  Syft (SBOM) + Grype           (nuevo)
 procedencia / inventario        ->  Syft CycloneDX                (nuevo)
```

Alternativas: migrar todo a Grype (mayor blast radius y pierde el histórico de gates) o quedarse
sólo con Trivy (no cubre SBOM ni la petición explícita). Se descartan.

### D2. Actions oficiales con versión fijada

En CI se usan `anchore/sbom-action` y `anchore/scan-action`, pinneadas a SHA de 40 caracteres. Ambas
aceptan `syft-version` / `grype-version`, así que la versión no queda implícita en el SHA: se declara
en un fichero único por repositorio (`.sca-tools.env`) que consumen el workflow y el script local.

Configuración de Grype: `severity-cutoff: high`, `only-fixed: true`, `fail-build: true`,
`output-format: json`. Justificación del umbral en D7.

Alternativas: CLI en pasos `run:` (más control, más mantenimiento y sin upload de artefactos) o
contenedores pinneados `anchore/syft`/`anchore/grype` (paridad total, pero se pierde la integración
con releases y hay que replicar la subida). Se prefiere la action con versión explícita.

### D3. Doble momento para las imágenes: release + cron diario

- **Release (gate):** construir la imagen local, escanearla y sólo entonces hacer `docker push`.
  En los frontends hay que insertarlo antes del push de `:version` y `:latest`; en backend, dentro
  de `publish-images.sh` o inmediatamente antes de su invocación; en `postgres-tfg`, en `db-image.yml`.
- **Cron diario:** escanear las etiquetas ya publicadas (`...:latest`) sin reconstruir nada.

El cron es el que cubre el caso real: una CVE publicada después del release. Escanear sólo en el
release deja imágenes antiguas ciegas; escanear en cada PR obliga a construir cinco imágenes por PR.

### D4. Origen del SBOM por ecosistema

| Objetivo | Origen del SBOM | Motivo |
|---|---|---|
| Backend | `target/backend.jar` tras `./mvnw package -DskipTests` | Incluye las transitivas realmente empaquetadas |
| Frontends | `dir:.` sin `pnpm install` (o excluyendo `node_modules`) | El cataloger lee `pnpm-lock.yaml`; evita catalogar miles de ficheros |
| Imágenes | La imagen construida localmente | Es exactamente lo que se publica |

Alternativas descartadas: SBOM de `dist` (incompleto) y SBOM del árbol con `node_modules` (lento y
ruidoso).

### D5. Excepciones en un único registro

Cada repositorio declara sus `ignore` en `.grype.yaml` (con `reason`), y
`docs/security/accepted-advisories.md` sigue siendo la fuente de verdad legible. Se amplía
`scripts/check-accepted-advisories.sh` para comprobar que:

- cada `ignore` de `.grype.yaml` tiene entrada en el registro, y
- cada entrada del registro sigue sin parche (consulta OSV), fallando si ya lo hay.

Así no hay dos listas que se desincronicen. Alternativa: `ignore` embebidos en el workflow (deriva
silenciosa, sin auditoría). Se descarta.

### D6. Imágenes base fijadas y gestionadas por Dependabot

`FROM imagen:<version>@sha256:<digest>` en los cinco Dockerfiles y ecosistema `docker` en los cuatro
`dependabot.yml` de proyecto. Sin pin, un `nginx:1.30-alpine` puede cambiar entre el escaneo y el
push; sin Dependabot, el hallazgo de Grype no tiene PR de remediación.

### D7. Umbral `high` con `only-fixed`

Coherente con el gate existente de Trivy (`--ignore-unfixed`). `medium` genera ruido en imágenes
base; `critical` dejaría pasar `HIGH` explotables. Las vulnerabilidades sin parche no bloquean pero
quedan registradas, igual que el patrón actual de advisories aceptados.

### D8. SBOM CycloneDX JSON como artefacto y asset

CycloneDX JSON es consumible por Grype, Trivy y Dependency-Track, y es más compacto que SPDX para
este tamaño. Se publica con `upload-artifact` (retención 30 días, igual que el resto de informes) y
como asset del release.

## Risks / Trade-offs

- **Dos bases de datos (Grype y Trivy) pueden discrepar** → cada una tiene una superficie distinta;
  se documenta la frontera y no se comparan veredictos entre ellas.
- **Coste de CI** → el escaneo de imagen sólo ocurre en release y en el cron; el SBOM de frontends no
  instala dependencias.
- **Descarga de la base de datos de Grype en cada ejecución** → se usa la caché de la action y un
  `GRYPE_DB_CACHE_DIR` estable; si la descarga falla, el job falla con error explícito en vez de
  pasar en silencio.
- **El pin por digest puede quedar obsoleto o desaparecer** → Dependabot lo renueva semanalmente.
- **React sirve la app con Node en runtime**, así que su imagen tendrá más paquetes y previsiblemente
  más hallazgos que Angular/Vue (nginx). Es esperado, no un fallo del escaneo.
- **SBOM de frontends sin licencias** → asumido; las licencias quedan fuera de alcance.

## Migration Plan

1. Añadir `.sca-tools.env` y `.grype.yaml` por repositorio.
2. Fijar imágenes base y añadir `docker` a Dependabot (PR por repositorio).
3. Añadir `sca.yml` idéntico a los tres frontends y el equivalente en backend.
4. Insertar el gate de Grype en los flujos de release y en `db-image.yml`.
5. Añadir el cron diario sobre imágenes publicadas.
6. Ampliar `check-accepted-advisories.sh` y la documentación.
7. Rollback: retirar `sca.yml` y el paso de gate de los releases; no hay cambios de runtime ni de
   datos, así que el rollback es inmediato.

## Open Questions

- ¿Se retira Trivy en una iteración futura cuando Grype demuestre cubrir la misma superficie? Es una
  decisión posterior; no cambia specs, enfoque ni tareas de este cambio.
