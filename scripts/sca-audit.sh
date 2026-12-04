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

# `.sca-tools.env` es la fuente de verdad de las versiones. Los workflows la
# cargan en runtime (`grep ... >> $GITHUB_ENV`) y referencian `env.SYFT_VERSION`;
# por eso aquí se comprueba que TODOS los jobs pasen su pin y que ningún literal
# haya derivado respecto al fichero.
check_sca_versions() {
  local dir="$1" syft grype drift=0 sbom syftv scan grypev name value

  syft=$(sed -n 's/^SYFT_VERSION=//p' "$dir/.sca-tools.env")
  grype=$(sed -n 's/^GRYPE_VERSION=//p' "$dir/.sca-tools.env")

  if [ -z "$syft" ] || [ -z "$grype" ]; then
    echo "   ❌ .sca-tools.env no define SYFT_VERSION/GRYPE_VERSION."
    return 1
  fi

  # Cada job que invoca sbom-action/scan-action DEBE pasar su *-version. Sin el
  # input, la acción aplica su versión por defecto y el pin cambia sin PR.
  sbom=$(grep -rho "uses: anchore/sbom-action" "$dir/.github/workflows" 2>/dev/null | wc -l)
  syftv=$(grep -rho "syft-version:" "$dir/.github/workflows" 2>/dev/null | wc -l)
  scan=$(grep -rho "uses: anchore/scan-action" "$dir/.github/workflows" 2>/dev/null | wc -l)
  grypev=$(grep -rho "grype-version:" "$dir/.github/workflows" 2>/dev/null | wc -l)

  if [ "$sbom" -eq 0 ] || [ "$scan" -eq 0 ]; then
    echo "   ❌ No se ven las acciones de Syft/Grype en .github/workflows."
    return 1
  fi
  if [ "$sbom" -ne "$syftv" ]; then
    echo "   ❌ $sbom usos de sbom-action pero $syftv 'syft-version': hay jobs sin pin."
    drift=1
  fi
  if [ "$scan" -ne "$grypev" ]; then
    echo "   ❌ $scan usos de scan-action pero $grypev 'grype-version': hay jobs sin pin."
    drift=1
  fi

  if ! grep -qs '\.sca-tools\.env' "$dir"/.github/workflows/*.yml; then
    echo "   ❌ Ningún workflow carga .sca-tools.env en \$GITHUB_ENV."
    drift=1
  fi

  # Si alguien fija una versión literal en lugar de env.X, debe coincidir.
  while read -r name value; do
    [ -n "$value" ] || continue
    case "$name" in
      syft-version)
        if [ "$value" != "v$syft" ]; then
          echo "   ❌ syft-version=$value ≠ v$syft de .sca-tools.env"
          drift=1
        fi ;;
      grype-version)
        if [ "$value" != "v$grype" ]; then
          echo "   ❌ grype-version=$value ≠ v$grype de .sca-tools.env"
          drift=1
        fi ;;
    esac
  done < <(grep -rhoE "(syft|grype)-version: *v[0-9][^ ]*" "$dir/.github/workflows" 2>/dev/null | sed 's/: */ /' | sort -u)

  if [ "$drift" -eq 0 ]; then
    echo "   ✅ Versiones fijadas desde .sca-tools.env: syft $syft, grype $grype ($syftv+$grypev pines)"
  fi
  return "$drift"
}

check_security_tools() {
  local dir="$1" drift=0 tver tdig osv lv lov

  if [ ! -f "$ROOT/.security-tools.env" ]; then
    echo "   ❌ Falta .security-tools.env en la raíz del monorepo."
    return 1
  fi
  # shellcheck disable=SC1090
  ( . "$ROOT/.security-tools.env"
    printf '%s\n%s\n%s\n' "${TRIVY_VERSION:-}" "${TRIVY_DIGEST:-}" "${OSV_VERSION:-}" ) > /tmp/sca-tools-vars.$$
  { read -r tver; read -r tdig; read -r osv; } < /tmp/sca-tools-vars.$$
  rm -f /tmp/sca-tools-vars.$$

  if [ -z "$tver" ] || [ -z "$tdig" ] || [ -z "$osv" ]; then
    echo "   ❌ .security-tools.env incompleto (TRIVY_VERSION/TRIVY_DIGEST/OSV_VERSION)."
    return 1
  fi

  if ! grep -q "aquasec/trivy:${tver}@${tdig}" "$ROOT/.github/workflows/trivy.dockerfile"; then
    echo "   ❌ trivy.dockerfile no usa trivy ${tver}@${tdig}."
    drift=1
  fi

  if grep -rqs "aquasecurity/trivy-action" "$dir/.github/workflows"; then
    if ! grep -rh "version:" "$dir/.github/workflows" | grep -q "v${tver}"; then
      echo "   ❌ Los workflows de $dir no fijan version: v${tver}."
      drift=1
    fi
  else
    echo "   ❌ $dir no tiene job de Trivy (aquasecurity/trivy-action)."
    drift=1
  fi

  if ! grep -rqs "osv-scanner-action.*# v${osv}" "$dir/.github/workflows"; then
    echo "   ❌ El pin de osv-scanner-action no es v${osv}."
    drift=1
  fi

  if command -v trivy >/dev/null 2>&1; then
    lv="$(trivy --version 2>/dev/null | awk '/^Version:/{print $2; exit}')"
    [ "$lv" = "$tver" ] || echo "   ⚠️  trivy local $lv ≠ $tver (aviso, no falla)."
  fi
  if command -v osv-scanner >/dev/null 2>&1; then
    lov="$(osv-scanner --version 2>/dev/null | sed -n 's/^osv-scanner version: //p')"
    [ "$lov" = "$osv" ] || echo "   ⚠️  osv-scanner local $lov ≠ $osv (aviso, no falla)."
  fi

  if [ "$drift" -eq 0 ]; then
    echo "   ✅ Trivy ${tver} y OSV ${osv} fijados en dockerfile y workflows."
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

  if ! check_security_tools "$dir"; then
    echo "   ❌ $module: Trivy/OSV no están alineados con .security-tools.env."
    FAILS=$((FAILS + 1))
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
