#!/usr/bin/env bash
#
# sca-audit.sh (monorepo)
#
# Ejecuta la auditoría SCA (Syft + Grype) de cada submódulo usando las
# versiones declaradas en su .sca-tools.env. Falla si a algún proyecto le
# falta el fichero de versiones o si Grype encuentra CRITICAL/HIGH con parche.
#
# Uso: ./scripts/sca-audit.sh [--check-alignment]
#   --check-alignment: valida versiones, pines y acciones compartidas sin
#                      generar SBOM ni ejecutar Grype (no requiere syft/grype)
# Requiere: bash, syft, grype, jq (solo modo completo)
#
set -uo pipefail

CHECK_ALIGNMENT_ONLY=0
case "${1:-}" in
  --check-alignment) CHECK_ALIGNMENT_ONLY=1 ;;
  "") ;;
  *) echo "Uso: $0 [--check-alignment]" >&2; exit 2 ;;
esac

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

check_sast_alignment() {
  local dir="$1" module="$2" wf="$1/.github/workflows/codeql.yml" drift=0
  local expected lang refs pinned shas versions sha_count ver_count ver

  case "$module" in
    backend) expected="java-kotlin actions" ;;
    angular|react|vue3) expected="javascript-typescript actions" ;;
    *)
      echo "   ❌ $module: lenguajes CodeQL esperados no definidos para este módulo."
      return 1 ;;
  esac

  if [ ! -f "$wf" ]; then
    echo "   ❌ Falta $module/.github/workflows/codeql.yml."
    return 1
  fi

  for lang in $expected; do
    if ! grep -qE "language:[[:space:]]*['\"]?${lang}['\"]?[[:space:]]*$" "$wf"; then
      echo "   ❌ $module/codeql.yml no incluye el lenguaje $lang."
      drift=1
    fi
  done

  refs=$(grep -rhoE 'github/codeql-action/[a-z-]+@[^[:space:]]+' "$dir/.github/workflows" 2>/dev/null | wc -l)
  pinned=$(grep -rhoE 'github/codeql-action/[a-z-]+@[0-9a-f]{40} # v[0-9]+\.[0-9]+\.[0-9]+' "$dir/.github/workflows" 2>/dev/null | wc -l)
  if [ "$refs" -eq 0 ]; then
    echo "   ❌ $module no usa github/codeql-action en .github/workflows."
    drift=1
  elif [ "$pinned" -ne "$refs" ]; then
    echo "   ❌ $module tiene referencias a github/codeql-action sin SHA de 40 y comentario # vX.Y.Z."
    drift=1
  fi

  shas=$(grep -rhoE 'github/codeql-action/[a-z-]+@[0-9a-f]{40}' "$dir/.github/workflows" 2>/dev/null | sed 's/.*@//' | sort -u | tr '\n' ' ')
  versions=$(grep -rhoE 'github/codeql-action/[a-z-]+@[0-9a-f]{40} # v[0-9]+\.[0-9]+\.[0-9]+' "$dir/.github/workflows" 2>/dev/null | sed 's/.* # //' | sort -u | tr '\n' ' ')
  sha_count=$(printf '%s\n' "$shas" | grep -oE '[0-9a-f]{40}' | wc -l)
  ver_count=$(printf '%s\n' "$versions" | grep -oE 'v[0-9]+\.[0-9]+\.[0-9]+' | wc -l)
  if [ "$sha_count" -gt 1 ] || [ "$ver_count" -gt 1 ]; then
    echo "   ❌ $module fija github/codeql-action con varios SHA/versiones: SHA [${shas% }] / versiones [${versions% }]."
    drift=1
  fi

  if [ "$drift" -eq 0 ]; then
    ver="${versions% }"
    echo "   ✅ CodeQL alineado: lenguajes ($expected) y github/codeql-action $ver con un único SHA."
  fi
  return "$drift"
}

check_shared_actions_alignment() {
  local drift=0 idx pattern label module dir matches m file match
  local refs shas vers
  local patterns=(
    'github/codeql-action/[a-z-]+'
    'google/osv-scanner-action/osv-scanner-action'
    'aquasecurity/trivy-action'
    'anchore/sbom-action'
    'anchore/scan-action'
  )
  local labels=(
    'github/codeql-action'
    'google/osv-scanner-action'
    'aquasecurity/trivy-action'
    'anchore/sbom-action'
    'anchore/scan-action'
  )

  for idx in "${!patterns[@]}"; do
    pattern="${patterns[$idx]}"
    label="${labels[$idx]}"
    refs=()
    for module in "${SUBMODULES[@]}"; do
      dir="$ROOT/$module"
      matches=$(grep -rHoE "${pattern}@[0-9a-f]{40} # v[0-9]+\.[0-9]+\.[0-9]+" "$dir/.github/workflows" 2>/dev/null || true)
      if [ -z "$matches" ]; then
        echo "   ❌ $module no fija referencias de $label en .github/workflows."
        drift=1
        continue
      fi
      while IFS= read -r m; do
        [ -n "$m" ] || continue
        file="${m%%:*}"
        match="${m#*:}"
        refs+=("${file#"$ROOT"/}: $match")
      done <<< "$matches"
    done

    if [ "${#refs[@]}" -gt 0 ]; then
      shas=$(printf '%s\n' "${refs[@]}" | grep -oE '@[0-9a-f]{40}' | sed 's/.*@//' | sort -u | wc -l)
      vers=$(printf '%s\n' "${refs[@]}" | grep -oE '# v[0-9]+\.[0-9]+\.[0-9]+' | sed 's/^# //' | sort -u | wc -l)
      if [ "$shas" -gt 1 ] || [ "$vers" -gt 1 ]; then
        echo "   ❌ Acción compartida $label con varias versiones/SHA entre repositorios:"
        printf '      %s\n' "${refs[@]}"
        drift=1
      fi
    fi
  done

  if [ "$drift" -eq 0 ]; then
    echo "   ✅ Acciones de seguridad compartidas alineadas en los cuatro repositorios."
  fi
  return "$drift"
}

check_security_tools() {
  local dir="$1" module="$2" drift=0 tver tdig osv proj_osv lit lv lov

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

  if [ -f "$dir/.security-tools.env" ]; then
    proj_osv=$(sed -n 's/^OSV_VERSION=//p' "$dir/.security-tools.env" | tail -1 | tr -d '[:space:]\r')
    if [ -z "$proj_osv" ]; then
      echo "   ❌ .security-tools.env de $module no define OSV_VERSION."
      drift=1
    elif [ "$proj_osv" != "$osv" ]; then
      echo "   ❌ OSV_VERSION=$proj_osv en $module/.security-tools.env ≠ $osv de .security-tools.env del monorepo."
      drift=1
    fi
  fi

  if [ -f "$dir/scripts/security-check.sh" ]; then
    while read -r lit; do
      [ -n "$lit" ] || continue
      if [ "$lit" != "$osv" ]; then
        echo "   ❌ Literal OSV v$lit en $module/scripts/security-check.sh ≠ $osv de OSV_VERSION."
        drift=1
      fi
    done < <(grep -oE 'osv-scanner/releases/download/v[0-9]+\.[0-9]+\.[0-9]+' "$dir/scripts/security-check.sh" 2>/dev/null | sed 's#.*/v##' | sort -u)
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

  if ! check_security_tools "$dir" "$module"; then
    echo "   ❌ $module: Trivy/OSV no están alineados con .security-tools.env."
    FAILS=$((FAILS + 1))
  fi

  if ! check_sast_alignment "$dir" "$module"; then
    echo "   ❌ $module: CodeQL no está alineado (codeql.yml, lenguajes o versión única)."
    FAILS=$((FAILS + 1))
  fi

  CHECKED=$((CHECKED + 1))
  if [ "$CHECK_ALIGNMENT_ONLY" -eq 1 ]; then
    echo "   ⏭️  SBOM/Grype omitidos (--check-alignment)."
    echo
    continue
  fi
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

if ! check_shared_actions_alignment; then
  echo "❌ Acciones compartidas de seguridad desalineadas entre repositorios."
  FAILS=$((FAILS + 1))
fi

echo "---"
if [ "$FAILS" -gt 0 ]; then
  echo "❌ $FAILS fallo(s) SCA (ver arriba)."
  exit 1
fi

echo "✅ Auditoría SCA OK en $CHECKED proyecto(s)."
