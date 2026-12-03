# Tasks

> Los cambios se aplican en cada repositorio standalone (`backend`, `angular`, `react`, `vue3`) vía
> rama + PR; el monorepo sólo aloja este cambio OpenSpec y el script agregado. Nunca commit directo a `main`.

## 1. Preflight y línea base

- [x] 1.1 Crear `.sca-tools.env` en cada repositorio con `SYFT_VERSION=1.57.2` y `GRYPE_VERSION=0.122.1`; verificar con `syft version` y `grype version` que las versiones instaladas coinciden
- [x] 1.2 Construir las cinco imágenes y ejecutar `grype image` sobre cada una; guardar el recuento por severidad en `docs/security/sca-baseline.md` y verificar que el documento lista las cinco imágenes
- [x] 1.3 Verificar que `syft dir:. -o cyclonedx-json` detecta los paquetes de `pnpm-lock.yaml` en un frontend y las transitivas de `pom.xml` en backend, y registrar la limitación si alguna no aparece

## 2. Imágenes base fijadas y remediables

- [x] 2.1 Fijar `FROM` a versión + digest en `backend/Dockerfile` (`eclipse-temurin:21-jre`) y verificar que `docker build` sigue construyendo la imagen
- [x] 2.2 Fijar `FROM` a versión + digest en `Dockerfile-db-postgresql` (`postgres:17`) y verificar que el build de la imagen de BD funciona
- [x] 2.3 Fijar `FROM` en `angular/Dockerfile` y `vue3/Dockerfile` (`node:24-alpine` de build y `nginxinc/nginx-unprivileged:1.30-alpine` de runtime) y verificar el build de ambas imágenes
- [x] 2.4 Fijar `FROM` en `react/Dockerfile` (`node:24-alpine` en build y runtime) y verificar el build
- [x] 2.5 Añadir el ecosistema `docker` a los `dependabot.yml` de backend, angular, react y vue3; verificar que Dependabot reconoce el fichero (pestaña Insights → Dependency graph) y abre PR al publicarse una nueva versión base
- [x] 2.6 Documentar en `docs/security/sca-tooling.md` de cada repositorio la regla de pin por digest y su renovación por Dependabot; verificar que el documento enlaza al `dependabot.yml`

## 3. SBOM con Syft

- [x] 3.1 Crear `sca.yml` en backend con build del JAR y `anchore/sbom-action` (`format: cyclonedx-json`, `syft-version` desde `.sca-tools.env`) sobre `target/backend.jar`; verificar que el artefacto `backend-sbom.cdx.json` se sube y contiene dependencias transitivas
- [x] 3.2 Crear `sca.yml` en angular con Syft sobre `.` sin instalar dependencias (`node_modules` ausente); verificar que el SBOM incluye los paquetes de `pnpm-lock.yaml`
- [x] 3.3 Replicar `sca.yml` en react y vue3 con los mismos pasos y versiones; verificar con `diff` que los tres ficheros sólo difieren en el nombre del proyecto
- [x] 3.4 Adjuntar el SBOM como asset del GitHub Release (detección automática de `sbom-action` o `publish-sbom`); verificar en un release de prueba que el asset aparece
- [x] 3.5 Documentar formato, nombre y retención del SBOM en `docs/security/sca-tooling.md`; verificar que el documento coincide con el artefacto subido

## 4. Escaneo con Grype y gate del repositorio

- [x] 4.1 Añadir `anchore/scan-action` al `sca.yml` de backend con `sbom`, `severity-cutoff: high`, `only-fixed: true`, `fail-build: true`, `output-format: json` y `grype-version` desde `.sca-tools.env`; verificar que el JSON se sube como artefacto
- [x] 4.2 Replicar el paso de Grype en los `sca.yml` de angular, react y vue3; verificar que los tres workflows siguen siendo idénticos
- [x] 4.3 Añadir al step summary un listado de hallazgos (paquete, versión, severidad, fix) y verificar que aparece en la ejecución
- [x] 4.4 Probar el gate contra una imagen deliberadamente vulnerable (p. ej. `alpine:3.10`) y verificar que el job falla; retirar la prueba después
- [x] 4.5 Documentar la política de severidad y la frontera con Trivy en `docs/security/sca-tooling.md`; verificar que el documento explica por qué no se escanea lo mismo dos veces

## 5. Gate de imagen en los flujos de release

- [x] 5.1 Insertar el escaneo de Grype en `backend/.github/workflows/release.yml` antes de `publish-images.sh`; verificar por inspección que el paso de escaneo precede al build/push (dry_run sigue sin Docker por diseño)
- [x] 5.2 Insertar el escaneo antes de `docker push` en `angular`, `react` y `vue3` (`release.yml`); verificar que ningún `docker push` precede al escaneo
- [x] 5.3 Insertar el escaneo antes del push en `db-image.yml`; verificar el orden de pasos en una ejecución manual
- [x] 5.4 Verificar con un CVE conocido en la imagen base que el release se aborta antes de publicar

## 6. Vigilancia de imágenes publicadas

- [x] 6.1 Añadir disparo `schedule` diario al `sca.yml` que escanee las etiquetas `:latest` publicadas de backend, angular, react, vue3 y postgres-tfg; verificar con `workflow_dispatch` que el job reporta las cinco imágenes
- [x] 6.2 Añadir el escaneo de `postgres-tfg` a la matriz/cron y verificar que no necesita reconstruir la imagen
- [x] 6.3 Documentar la diferencia entre el gate de release y el cron en `docs/security/sca-tooling.md`; verificar que el documento indica qué cubre cada uno

## 7. Excepciones y revisión de advisories

- [x] 7.1 Crear `.grype.yaml` en cada repositorio con bloque `ignore` vacío y comentario de uso; verificar que `grype sbom:... --config .grype.yaml` lo acepta
- [x] 7.2 Ampliar `scripts/check-accepted-advisories.sh` para comprobar que cada `ignore` de `.grype.yaml` tiene entrada en `docs/security/accepted-advisories.md`; verificar con un ignore ficticio que el script falla
- [x] 7.3 Añadir la comprobación inversa (entrada registrada sin parche publicado) consultando OSV; verificar que una entrada con parche hace fallar el script
- [x] 7.4 Actualizar la plantilla de `docs/security/accepted-advisories.md` con el campo de regla Grype y verificar que un proyecto de prueba la rellena sin errores

## 8. Paridad local y documentación

- [x] 8.1 Ampliar `scripts/security-check.sh` de los cuatro repositorios para ejecutar Syft y Grype con las versiones de `.sca-tools.env`; verificar que el script informa versión y veredicto
- [x] 8.2 Añadir `scripts/sca-audit.sh` al monorepo que recorra los cuatro submódulos; verificar que informa un resultado por proyecto y falla si alguno carece de `.sca-tools.env`
- [x] 8.3 Actualizar los `AGENTS.md` de los cuatro proyectos con comandos y política SCA; verificar que cada comando documentado se ejecuta tal cual
- [x] 8.4 Actualizar `SECURITY_STATUS.md` del monorepo con la nueva cobertura; verificar que la tabla incluye imágenes y SBOM

## 9. Verificación de integración

- [x] 9.1 Abrir un PR por repositorio y verificar que todos los checks (build, tests, `sca`, CodeQL, seguridad y Codacy) terminan en verde
- [x] 9.2 Ejecutar `./scripts/check-accepted-advisories.sh` en el monorepo y verificar que recorre los cuatro submódulos sin fallos
- [x] 9.3 Ejecutar `openspec validate add-grype-syft-sca --strict` y verificar que no hay warnings

## Workflow follow-up

- Archivar el cambio cuando los PRs estén fusionados y los checks en `main` estén en verde.
- Revisar si Trivy sigue aportando valor tras una iteración con Grype y, si no, abrir un cambio aparte.
