#!/usr/bin/env bash
# Offline regression tests for scripts/sca-audit.sh:
# CodeQL alignment (codeql.yml, expected languages, single codeql-action SHA)
# and per-project OSV_VERSION consistency. Uses temporary fixtures and fake tools.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
FAILS=0
PASSES=0

pass() { PASSES=$((PASSES + 1)); echo "ok - $1"; }
fail() { FAILS=$((FAILS + 1)); echo "not ok - $1"; }

assert_contains() {
  local file=$1 needle=$2 label=$3
  if grep -qF -- "$needle" "$file"; then pass "$label"; else fail "$label (missing: $needle)"; fi
}
assert_rc() {
  local expected=$1 actual=$2 label=$3
  if [ "$actual" -eq "$expected" ]; then pass "$label"; else fail "$label (expected rc=$expected, got $actual)"; fi
}

FAKEBIN="$TMP/bin"
mkdir -p "$FAKEBIN"
cat > "$FAKEBIN/syft" <<'SH'
#!/usr/bin/env bash
echo '{"components":[{"name":"fixture","version":"1.0.0"}]}'
SH
cat > "$FAKEBIN/grype" <<'SH'
#!/usr/bin/env bash
exit 0
SH
cat > "$FAKEBIN/trivy" <<'SH'
#!/usr/bin/env bash
echo "Version: 0.77.0"
SH
cat > "$FAKEBIN/osv-scanner" <<'SH'
#!/usr/bin/env bash
echo "osv-scanner version: 2.8.1"
SH
chmod +x "$FAKEBIN/syft" "$FAKEBIN/grype" "$FAKEBIN/trivy" "$FAKEBIN/osv-scanner"

make_fixture() {
  local root="$1" m langs
  mkdir -p "$root/scripts" "$root/.github/workflows"
  cp "$REPO_ROOT/scripts/sca-audit.sh" "$root/scripts/sca-audit.sh"
  cat > "$root/.security-tools.env" <<'ENV'
TRIVY_VERSION=0.77.0
TRIVY_DIGEST=sha256:deadbeef
OSV_VERSION=2.8.1
ENV
  cat > "$root/.github/workflows/trivy.dockerfile" <<'DOCKER'
FROM docker.io/aquasec/trivy:0.77.0@sha256:deadbeef
DOCKER

  for m in backend angular react vue3; do
    mkdir -p "$root/$m/.github/workflows" "$root/$m/scripts"
    printf 'SYFT_VERSION=1.57.2\nGRYPE_VERSION=0.122.1\n' > "$root/$m/.sca-tools.env"
    printf '{}\n' > "$root/$m/.grype.yaml"
    cat > "$root/$m/.github/workflows/sca.yml" <<'YAML'
jobs:
  sbom:
    steps:
      # cat .sca-tools.env >> "$GITHUB_ENV"
      - uses: anchore/sbom-action@dfcb83b97731532d72be422cbc51ee64adb6fd56 # v0.24.4
        with:
          syft-version: v${{ env.SYFT_VERSION }}
      - uses: anchore/scan-action@11983a512817154c80a9db660c1a184be7513ed6 # v7.4.3
        with:
          grype-version: v${{ env.GRYPE_VERSION }}
  security:
    steps:
      - uses: aquasecurity/trivy-action@ed142fd0673e97e23eac54620cfb913e5ce36c25 # v0.36.0
        with:
          version: 'v0.77.0'
      - uses: google/osv-scanner-action/osv-scanner-action@b063649de1d90608953d3544d68935524358a428 # v2.8.1
YAML
    cat > "$root/$m/scripts/security-check.sh" <<'SH'
#!/usr/bin/env bash
. ./.security-tools.env
echo "https://github.com/google/osv-scanner/releases/download/v${OSV_VERSION}/osv-scanner_linux_amd64"
SH
    if [ "$m" = "backend" ]; then
      langs=$'        - language: java-kotlin\n          build-mode: manual\n        - language: actions\n          build-mode: none'
    else
      langs=$'        - language: javascript-typescript\n          build-mode: none\n        - language: actions\n          build-mode: none'
      printf 'CVE_LITE_VERSION=1.50.0\nOSV_VERSION=2.8.1\n' > "$root/$m/.security-tools.env"
      cat > "$root/$m/.github/workflows/security.yml" <<'YAML'
jobs:
  sarif:
    steps:
      - uses: github/codeql-action/upload-sarif@536ab0cf61cdc964bbc218ac93b5274e7c297b2c # v4.39.7
YAML
    fi
    {
      printf 'name: CodeQL\non:\n  schedule:\n    - cron: "24 23 * * 3"\njobs:\n  analyze:\n    strategy:\n      matrix:\n        include:\n'
      printf '%s\n' "$langs"
      cat <<'YAML'
    steps:
      - uses: github/codeql-action/init@536ab0cf61cdc964bbc218ac93b5274e7c297b2c # v4.39.7
      - uses: github/codeql-action/analyze@536ab0cf61cdc964bbc218ac93b5274e7c297b2c # v4.39.7
YAML
    } > "$root/$m/.github/workflows/codeql.yml"
  done
}

run_fixture() {
  local root="$1" out="$2" rc=0
  PATH="$FAKEBIN:$PATH" "$root/scripts/sca-audit.sh" > "$out" 2>&1 || rc=$?
  return "$rc"
}

# --- Happy path: aligned CodeQL and OSV in the four modules ---
FIX="$TMP/fix-ok"
make_fixture "$FIX"
set +e; run_fixture "$FIX" "$TMP/out.log"; rc=$?; set -e
assert_rc 0 "$rc" "aligned fixture passes"
assert_contains "$TMP/out.log" "CodeQL alineado: lenguajes (java-kotlin actions)" "backend languages checked"
assert_contains "$TMP/out.log" "CodeQL alineado: lenguajes (javascript-typescript actions)" "frontend languages checked"
assert_contains "$TMP/out.log" "github/codeql-action v4.39.7 con un único SHA" "single codeql-action version and SHA"
assert_contains "$TMP/out.log" "✅ Auditoría SCA OK en 4 proyecto(s)" "four modules pass"

# --- Alignment-only mode does not require syft/grype ---
FIX="$TMP/fix-alignment-only"
make_fixture "$FIX"
set +e; PATH="/usr/bin:/bin" "$FIX/scripts/sca-audit.sh" --check-alignment > "$TMP/out.log" 2>&1; rc=$?; set -e
assert_rc 0 "$rc" "alignment-only mode passes without syft/grype"
assert_contains "$TMP/out.log" "SBOM/Grype omitidos (--check-alignment)" "alignment-only skips SBOM/Grype"

# --- Missing codeql.yml ---
FIX="$TMP/fix-nocodeql"
make_fixture "$FIX"
rm -f "$FIX/angular/.github/workflows/codeql.yml"
set +e; run_fixture "$FIX" "$TMP/out.log"; rc=$?; set -e
assert_rc 1 "$rc" "missing codeql.yml fails"
assert_contains "$TMP/out.log" "Falta angular/.github/workflows/codeql.yml" "missing codeql.yml message"

# --- Missing expected language in codeql.yml ---
FIX="$TMP/fix-nolang"
make_fixture "$FIX"
sed -i '/language: actions/d' "$FIX/vue3/.github/workflows/codeql.yml"
set +e; run_fixture "$FIX" "$TMP/out.log"; rc=$?; set -e
assert_rc 1 "$rc" "missing actions language fails"
assert_contains "$TMP/out.log" "vue3/codeql.yml no incluye el lenguaje actions" "missing language message"

# --- Two codeql-action SHAs/versions in the same repository ---
FIX="$TMP/fix-twosha"
make_fixture "$FIX"
sed -i 's|upload-sarif@536ab0cf61cdc964bbc218ac93b5274e7c297b2c # v4.39.7|upload-sarif@915412ff23e8b7659517e607487dbeae018f2934 # v4.39.5|' "$FIX/react/.github/workflows/security.yml"
set +e; run_fixture "$FIX" "$TMP/out.log"; rc=$?; set -e
assert_rc 1 "$rc" "two codeql-action SHAs fail"
assert_contains "$TMP/out.log" "react fija github/codeql-action con varios SHA/versiones" "two SHA message"
assert_contains "$TMP/out.log" "versiones [v4.39.5 v4.39.7]" "conflicting versions listed"

# --- Unpinned codeql-action reference ---
FIX="$TMP/fix-unpinned"
make_fixture "$FIX"
sed -i 's|github/codeql-action/analyze@536ab0cf61cdc964bbc218ac93b5274e7c297b2c # v4.39.7|github/codeql-action/analyze@v4|' "$FIX/angular/.github/workflows/codeql.yml"
set +e; run_fixture "$FIX" "$TMP/out.log"; rc=$?; set -e
assert_rc 1 "$rc" "unpinned codeql-action fails"
assert_contains "$TMP/out.log" "sin SHA de 40 y comentario # vX.Y.Z" "unpinned reference message"

# --- Project OSV_VERSION mismatch with the monorepo ---
FIX="$TMP/fix-osvmismatch"
make_fixture "$FIX"
printf 'CVE_LITE_VERSION=1.50.0\nOSV_VERSION=2.7.1\n' > "$FIX/angular/.security-tools.env"
set +e; run_fixture "$FIX" "$TMP/out.log"; rc=$?; set -e
assert_rc 1 "$rc" "project OSV_VERSION mismatch fails"
assert_contains "$TMP/out.log" "OSV_VERSION=2.7.1 en angular/.security-tools.env ≠ 2.8.1" "project OSV mismatch message"

# --- Project .security-tools.env exists but lacks OSV_VERSION ---
FIX="$TMP/fix-noosvkey"
make_fixture "$FIX"
printf 'CVE_LITE_VERSION=1.50.0\n' > "$FIX/react/.security-tools.env"
set +e; run_fixture "$FIX" "$TMP/out.log"; rc=$?; set -e
assert_rc 1 "$rc" "missing OSV_VERSION in project env fails"
assert_contains "$TMP/out.log" ".security-tools.env de react no define OSV_VERSION" "missing OSV_VERSION message"

# --- Stale literal OSV version in security-check.sh ---
FIX="$TMP/fix-stalelit"
make_fixture "$FIX"
printf '# curl -fsSL https://github.com/google/osv-scanner/releases/download/v2.7.1/osv-scanner_linux_amd64\n' >> "$FIX/vue3/scripts/security-check.sh"
set +e; run_fixture "$FIX" "$TMP/out.log"; rc=$?; set -e
assert_rc 1 "$rc" "stale local OSV literal fails"
assert_contains "$TMP/out.log" "Literal OSV v2.7.1 en vue3/scripts/security-check.sh" "stale literal message"

# --- Workflow OSV pin does not match monorepo OSV_VERSION ---
FIX="$TMP/fix-pinmismatch"
make_fixture "$FIX"
sed -i 's|osv-scanner-action@b063649de1d90608953d3544d68935524358a428 # v2.8.1|osv-scanner-action@32d3cd482bdadfb38b186c0ad1b031902d55d932 # v2.7.1|' "$FIX/angular/.github/workflows/sca.yml"
set +e; run_fixture "$FIX" "$TMP/out.log"; rc=$?; set -e
assert_rc 1 "$rc" "workflow OSV pin mismatch fails"
assert_contains "$TMP/out.log" "El pin de osv-scanner-action no es v2.8.1" "pin mismatch message"

# --- Shared security action differs between repositories ---
FIX="$TMP/fix-sharedmismatch"
make_fixture "$FIX"
sed -i 's|aquasecurity/trivy-action@ed142fd0673e97e23eac54620cfb913e5ce36c25 # v0.36.0|aquasecurity/trivy-action@aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa # v0.35.0|' "$FIX/angular/.github/workflows/sca.yml"
set +e; run_fixture "$FIX" "$TMP/out.log"; rc=$?; set -e
assert_rc 1 "$rc" "cross-repo shared action mismatch fails"
assert_contains "$TMP/out.log" "Acción compartida aquasecurity/trivy-action con varias versiones/SHA entre repositorios" "shared action mismatch message"
assert_contains "$TMP/out.log" "angular/.github/workflows/sca.yml: aquasecurity/trivy-action@aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa # v0.35.0" "shared action lists repo, file and version"

# --- Shared security action missing in one repository ---
FIX="$TMP/fix-sharedmissing"
make_fixture "$FIX"
sed -i '/anchore\/sbom-action/d; /syft-version:/d' "$FIX/vue3/.github/workflows/sca.yml"
set +e; run_fixture "$FIX" "$TMP/out.log"; rc=$?; set -e
assert_rc 1 "$rc" "missing shared action in one repo fails"
assert_contains "$TMP/out.log" "vue3 no fija referencias de anchore/sbom-action en .github/workflows" "missing shared action names repo and action"

echo "---"
echo "passed: $PASSES, failed: $FAILS"
[ "$FAILS" -eq 0 ]
