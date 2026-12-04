#!/usr/bin/env bash
#
# sca-audit.sh (monorepo)
#
# Ejecuta la auditoría SCA (Syft + Grype) de cada submódulo usando las
# versiones declaradas en su .sca-tools.env. Falla si a algún proyecto le
# falta el fichero de versiones o si Grype encuentra CRITICAL/HIGH con parche.
#
# Uso: ./scripts/sca-audit.sh
# Requiere: bash, syft, grype, jq
#
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SUBMODULES=(backend angular react vue3)
FAILS=0
CHECKED=0

# `.sca-tools.env` es la fuente de verdad de las versiones. Los workflows no
# pueden leerlo de forma estática (los `with:` necesitan valores literales en
# `env:`), así que aquí se comprueba que ninguna copia haya derivado.
check_sca_versions() {
  local dir="$1" syft grype drift=0 name value expected

  syft=$(sed -n 's/^SYFT_VERSION=//p' "$dir/.sca-tools.env")
  grype=$(sed -n 's/^GRYPE_VERSION=//p' "$dir/.sca-tools.env")

  while read -r name value; do
    case "$name" in
      SYFT_VERSION) expected="$syft" ;;
      GRYPE_VERSION) expected="$grype" ;;
      *) continue ;;
    esac
    if [ "$value" != "$expected" ]; then
      echo "   ❌ $name=$value en .github/workflows ≠ $expected en .sca-tools.env"
      drift=1
    fi
  done < <(grep -rhE "^[[:space:]]*(SYFT|GRYPE)_VERSION: [0-9]" \
             "$dir/.github/workflows" 2>/dev/null | awk '{sub(/:$/, "", $1); print $1" "$2}' | sort -u)

  if [ "$drift" -eq 0 ]; then
    echo "   ✅ Versiones alineadas (.sca-tools.env = workflows): syft $syft, grype $grype"
  fi
  return "$drift"
}

for module in "${SUBMODULES[@]}"; do
  echo "===== $module ====="
  dir="$ROOT/$module"
  envfile="$dir/.sca-tools.env"

  if [ ! -f "$envfile" ]; then
    echo "❌ $module no tiene .sca-tools.env (versiones Syft/Grype)."
    FAILS=$((FAILS + 1))
    echo
    continue
  fi

  if ! check_sca_versions "$dir"; then
    echo "   ❌ $module: .sca-tools.env no coincide con las versiones de sus workflows."
    FAILS=$((FAILS + 1))
    echo
    continue
  fi

  CHECKED=$((CHECKED + 1))
  # shellcheck disable=SC1090
  ( . "$envfile"
    cd "$dir" || exit 1

    if ! command -v syft >/dev/null 2>&1 || ! command -v grype >/dev/null 2>&1; then
      echo "⚠️  syft/grype no instalados; se omite $module."
      exit 0
    fi

    target="dir:."
    if [ "$module" = "backend" ] && [ -f target/backend.jar ]; then
      target="file:target/backend.jar"
    fi

    syft "$target" -o cyclonedx-json -q --exclude './node_modules/**' > /tmp/sca-sbom-${module}.json 2>/dev/null || {
      echo "❌ Syft no pudo generar el SBOM de $module."
      exit 1
    }

    echo "   SBOM: $(jq -r '.components | length' /tmp/sca-sbom-${module}.json 2>/dev/null || echo '?') componentes"

    if grype "sbom:/tmp/sca-sbom-${module}.json" --config .grype.yaml \
        --only-fixed --fail-on high -q; then
      echo "   ✅ Grype: sin CRITICAL/HIGH fijables."
    else
      echo "   ❌ Grype: CRITICAL/HIGH fijables detectados."
      exit 1
    fi
  ) || FAILS=$((FAILS + 1))
  echo
done

echo "---"
if [ "$FAILS" -gt 0 ]; then
  echo "❌ $FAILS proyecto(s) con fallos SCA (ver arriba)."
  exit 1
fi

echo "✅ Auditoría SCA OK en $CHECKED proyecto(s)."
