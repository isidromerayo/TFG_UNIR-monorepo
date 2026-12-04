# Plan de acción: revisión de documentación SCA (2026-12-04)

## Contexto

La unificación de SCA/Trivy/OSV quedó completa y fusionada el 2026-12-04:

| Elemento | Estado final |
|---|---|
| Syft / Grype | 1.57.2 / 0.122.1 vía `.sca-tools.env` en los 4 repos |
| Trivy | 0.77.0 fijado en `trivy.dockerfile` (monorepo, digest `sha256:6c905f47…`) y `version: 'v0.77.0'` en backend (`#214`) y los 3 frontends (`#329`, `#319`, `#336`) |
| OSV | `osv-scanner-action` v2.7.1 en los 4 repos; binario local 2.7.1 en `~/.local/bin` |
| Fuente única | `.security-tools.env` (monorepo) + check `check_security_tools` en `scripts/sca-audit.sh` |
| Audit global | `scripts/security-audit.sh` ejecuta Trivy + delega en `sca-audit.sh`; exit code propagado |

PRs fusionadas: monorepo #41 (Trivy offline), #42 (delegación SCA), #43 (checks que validan), #44 (pin 0.77.0);
frontends #318/#319 (react), #335/#336 (vue3), #328/#329 (angular); backend #213 (offline) y #214 (pin).

Verificación: `sca-audit.sh` 4/4 en clon limpio; auditoría completa 0×429, 0×FATAL; deriva simulada detectada.

## Pendiente (documentación)

Revisión del 2026-12-04 sobre lo fusionado: los cambios están documentados en
comentarios y PRs, pero faltan 6 huecos en la documentación de referencia.
Todos de menor severidad. Ordenado por prioridad:

### 1. `docs/security/sca-baseline.md` (monorepo)
Solo lista "Syft 1.57.2 · Grype 0.122.1". Añadir:
- Trivy `0.77.0` + digest, OSV `2.7.1`, y `.security-tools.env` como fuente única.
- Una línea con la decisión y el riesgo aceptado de subir de 0.75.0 a 0.77.0
  (hoy esa información solo vive en la PR #44).
- Acción: PR en el monorepo (`docs: record Trivy/OSV in the SCA baseline`).

### 2. `AGENTS.md` raíz (`/home/isidromerayo/projects/TFG_UNIR-multi/AGENTS.md`, sin versionar)
La línea de CI/CD Conventions menciona `.sca-tools.env` y la guía
`sca-tooling.md`, pero no `.security-tools.env` ni Trivy/OSV. Es el primer
fichero que leen los agentes. Acción: añadir una frase citando la fuente única
de Trivy/OSV y el check de deriva.

### 3. Backend sin `docs/security/sca-tooling.md`
El AGENTS raíz la da por existente para "cada proyecto". El backend lo suple con
la cabecera de `.sca-tools.env` y su `AGENTS.md` (sección de workflows, líneas
195-207). Hueco preexistente, no introducido por los cambios de hoy.
Acción: crear la guía con el mismo esquema que las frontends, cuando termine el
refactor hexagonal (`refactor/migrate-to-hexagonal-architecture`).

### 4. `scripts/README.md` de angular y react (y falta en vue3)
Lista "Herramientas que Ejecuta" sin Syft+Grype ni Trivy, y con el enlace
genérico de OSV en vez del binario fijado v2.7.1. Vue3 no tiene README de scripts.
Acción: un PR por frontend actualizando el README (o creándolo en vue3).

### 5. Cabeceras de los scripts del monorepo
- `sca-audit.sh`: la cabecera no menciona el check de Trivy/OSV
  (`check_security_tools`) que valida dockerfile y workflows.
- `security-audit.sh`: el título dice "análisis con Trivy" aunque también
  ejecuta SCA.
Acción: dos líneas en el mismo PR del punto 1.

### 6. `backend/AGENTS.md` (sección de workflows de seguridad)
No menciona que el pin de Trivy ahora es explícito (`version: 'v0.77.0'`, antes
heredaba v0.70.0). Acción: una frase en la PR del punto 3 (o PR propia cuando
el refactor lo permita).

## Restricciones

- No tocar `TFG_UNIR-backend` (refactor hexagonal en curso, rama
  `refactor/migrate-to-hexagonal-architecture`); los cambios de backend van en
  PR desde `origin/main` cuando termine.
- El check de deriva es **local** (`sca-audit.sh`); si algún día se quiere como
  gate de CI, añadir un paso en `ci-simple.yml` con syft/grype/trivy disponibles.
- Dependabot puede subir el digest de `trivy.dockerfile` solo: el check lo
  marcará y obligará a actualizar los `version:` de los 4 repos en el mismo ciclo.

## Para continuar mañana

```bash
# 1. PR del monorepo (puntos 1 y 5)
git -C TFG_UNIR-monorepo switch -c docs/sca-baseline origin/main
# 2. PRs de frontends (punto 4) y root AGENTS (punto 2)
# 3. Puntos 3 y 6 cuando el backend salga del refactor
```
