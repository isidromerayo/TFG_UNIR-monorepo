#!/bin/bash

# Script para ejecutar análisis de seguridad con Trivy en todos los proyectos

echo "🛡️ Ejecutando análisis de seguridad completo con Trivy..."

# Verificar que estamos en el directorio correcto
if [ ! -f ".gitmodules" ]; then
    echo "❌ Error: Este script debe ejecutarse desde el directorio raíz del monorepo"
    exit 1
fi

# Fuente única de versiones (Trivy/OSV). La usan este script, trivy-container.sh
# y el dockerfile de CI; ver .security-tools.env.
if [ -f .security-tools.env ]; then
    # shellcheck disable=SC1091
    . ./.security-tools.env
fi
: "${TRIVY_VERSION:?TRIVY_VERSION no definido (.security-tools.env)}"
: "${TRIVY_DIGEST:?TRIVY_DIGEST no definido (.security-tools.env)}"
TRIVY_IMAGE="docker.io/aquasec/trivy:${TRIVY_VERSION}@${TRIVY_DIGEST}"

# Verificar si Podman o Docker están disponibles
USE_CONTAINER=false
CONTAINER_CMD=""
# Trivy falla en silencio si no se mira el código de salida: este marcador
# acumula los fallos de cualquier escaneo para reflejarlos al final.
TRIVY_FAILED=0

if command -v podman &> /dev/null; then
    echo "🐙 Podman detectado - usando imagen aquasec/trivy ${TRIVY_VERSION}"
    USE_CONTAINER=true
    CONTAINER_CMD="podman"
    # Descargar la imagen de Trivy
    podman pull "$TRIVY_IMAGE"
elif command -v docker &> /dev/null; then
    echo "🐳 Docker detectado - usando imagen aquasec/trivy ${TRIVY_VERSION}"
    USE_CONTAINER=true
    CONTAINER_CMD="docker"
    # Descargar la imagen de Trivy
    docker pull "$TRIVY_IMAGE"
elif command -v trivy &> /dev/null; then
    echo "🔍 Trivy local detectado"
    USE_CONTAINER=false
else
    echo "❌ Ni Podman, Docker ni Trivy están instalados"
    echo "📦 Opciones (en orden de preferencia):"
    echo "  1. Instalar Podman y usar la imagen aquasec/trivy (recomendado)"
    echo "  2. Instalar Docker y usar la imagen aquasec/trivy"
    echo "  3. Ejecutar: ./scripts/install-trivy.sh"
    echo "  4. Instalar Trivy manualmente: https://aquasecurity.github.io/trivy/"
    exit 1
fi

# Función para ejecutar Trivy
run_trivy() {
    local format=$1
    local output=$2
    local target=$3
    local template_arg=""
    
    if [ "$format" = "template" ]; then
        if [ "$USE_CONTAINER" = true ]; then
            template_arg="--template @contrib/html.tpl"
        else
            # Para Trivy local, usar formato tabla si hay problemas con templates
            echo "⚠️  Template HTML no disponible en Trivy local, usando formato tabla"
            format="table"
            template_arg=""
        fi
    fi
    
    if [ "$USE_CONTAINER" = true ]; then
        # El informe vive en <repo>/security-reports, fuera del directorio del
        # proyecto que se monta en /workspace. Montamos esa carpeta en /reports.
        local out_name
        out_name="$(basename "$output")"
        if ! $CONTAINER_CMD run --rm -v "$(pwd)":/workspace \
            -v "$(pwd)/../security-reports:/reports" \
            -v "$HOME/.m2:/root/.m2:ro" \
            "$TRIVY_IMAGE" fs --offline-scan --format "$format" $template_arg --output "/reports/$out_name" "/workspace/$target"; then
            echo "❌ Trivy falló escaneando $(pwd) ($format)." >&2
            TRIVY_FAILED=1
        fi
    else
        if ! trivy fs --offline-scan --format "$format" $template_arg --output "$output" "$target"; then
            echo "❌ Trivy falló escaneando $(pwd) ($format)." >&2
            TRIVY_FAILED=1
        fi
    fi
}

# Crear directorio para reportes
mkdir -p security-reports
cd security-reports

echo ""
echo "🔍 Análisis de seguridad del Backend (Trivy)..."
echo "==============================================="
cd ../backend
if [ -f "mvnw" ]; then
    echo "📦 Construyendo backend para análisis..."
    ./mvnw clean package -DskipTests > /dev/null 2>&1
    
    echo "🔍 Ejecutando Trivy en el proyecto backend..."
    run_trivy "table" "../security-reports/backend-trivy-report.txt" "."
    run_trivy "template" "../security-reports/backend-trivy-report.html" "."
    
    # Analizar JAR si existe
    if [ -f "target/backend.jar" ]; then
        echo "📦 Analizando JAR del backend..."
        run_trivy "table" "../security-reports/backend-jar-trivy-report.txt" "target/backend.jar"
        run_trivy "template" "../security-reports/backend-jar-trivy-report.html" "target/backend.jar"
    fi
    
    echo "✅ Análisis Trivy del backend completado"
else
    echo "❌ mvnw no encontrado en backend"
fi

echo ""
echo "🔍 Análisis de seguridad de Angular (Trivy)..."
echo "=============================================="
cd ../angular
if [ -f "package.json" ]; then
    echo "🔍 Ejecutando Trivy en Angular..."
    run_trivy "table" "../security-reports/angular-trivy-report.txt" "."
    run_trivy "template" "../security-reports/angular-trivy-report.html" "."
    
    # También ejecutar npm audit como complemento
    echo "📋 Ejecutando npm audit complementario..."
    npm audit --json > ../security-reports/angular-npm-audit.json 2>/dev/null || true
    echo "✅ Análisis Trivy de Angular completado"
else
    echo "❌ package.json no encontrado en angular"
fi

echo ""
echo "🔍 Análisis de seguridad de React (Trivy)..."
echo "==========================================="
cd ../react
if [ -f "package.json" ]; then
    echo "🔍 Ejecutando Trivy en React..."
    run_trivy "table" "../security-reports/react-trivy-report.txt" "."
    run_trivy "template" "../security-reports/react-trivy-report.html" "."
    
    # También ejecutar npm audit como complemento
    echo "📋 Ejecutando npm audit complementario..."
    npm audit --json > ../security-reports/react-npm-audit.json 2>/dev/null || true
    echo "✅ Análisis Trivy de React completado"
else
    echo "❌ package.json no encontrado en react"
fi

echo ""
echo "🔍 Análisis de seguridad de Vue3 (Trivy)..."
echo "==========================================="
cd ../vue3
if [ -f "package.json" ]; then
    echo "🔍 Ejecutando Trivy en Vue3..."
    run_trivy "table" "../security-reports/vue3-trivy-report.txt" "."
    run_trivy "template" "../security-reports/vue3-trivy-report.html" "."
    
    # También ejecutar npm audit como complemento
    echo "📋 Ejecutando npm audit complementario..."
    npm audit --json > ../security-reports/vue3-npm-audit.json 2>/dev/null || true
    echo "✅ Análisis Trivy de Vue3 completado"
else
    echo "❌ package.json no encontrado en vue3"
fi

cd ..

echo ""
echo "📊 Resumen de Análisis de Seguridad"
echo "==================================="
echo ""
echo "📁 Reportes generados en: ./security-reports/"
ls -la security-reports/ 2>/dev/null || echo "❌ No se generaron reportes"

echo ""
echo "🔍 Para revisar los reportes:"
echo "  📊 Reportes HTML (abrir en navegador):"
echo "    - Backend: security-reports/backend-trivy-report.html"
echo "    - Backend JAR: security-reports/backend-jar-trivy-report.html"
echo "    - Angular: security-reports/angular-trivy-report.html"
echo "    - React: security-reports/react-trivy-report.html"
echo "    - Vue3: security-reports/vue3-trivy-report.html"
echo ""
echo "  📄 Reportes de texto:"
echo "    - Backend: security-reports/backend-trivy-report.txt"
echo "    - Backend JAR: security-reports/backend-jar-trivy-report.txt"
echo "    - Angular: security-reports/angular-trivy-report.txt"
echo "    - React: security-reports/react-trivy-report.txt"
echo "    - Vue3: security-reports/vue3-trivy-report.txt"
echo ""
echo "  📋 Reportes npm audit complementarios:"
echo "    - Angular: security-reports/angular-npm-audit.json"
echo "    - React: security-reports/react-npm-audit.json"
echo "    - Vue3: security-reports/vue3-npm-audit.json"

echo ""
echo "📊 Resumen rápido de vulnerabilidades:"
for file in security-reports/*-trivy-report.txt; do
    if [ -f "$file" ]; then
        project=$(basename "$file" | cut -d'-' -f1)
        echo "  🔍 $project:"
        # Mostrar resumen de vulnerabilidades críticas y altas
        grep -E "(CRITICAL|HIGH)" "$file" | wc -l | xargs -I {} echo "    - Vulnerabilidades CRITICAL/HIGH: {}"
        grep -E "Total:" "$file" | head -1 || echo "    - Análisis completado"
    fi
done

echo ""
echo "⚠️  Recomendaciones:"
echo "  1. Revisar todos los reportes HTML para detalles completos"
echo "  2. Priorizar vulnerabilidades CRITICAL y HIGH"
echo "  3. Actualizar dependencias vulnerables"
echo "  4. Ejecutar este análisis regularmente"
echo "  5. Integrar Trivy en tu pipeline de CI/CD"

echo ""
echo "🔎 Auditoría SCA (Syft + Grype)..."
echo "==================================="
SCA_EXIT=0
if [ -x ./scripts/sca-audit.sh ]; then
    ./scripts/sca-audit.sh || SCA_EXIT=$?
else
    echo "⚠️  scripts/sca-audit.sh no disponible; se omite la auditoría SCA."
fi

echo ""
if [ "$TRIVY_FAILED" -ne 0 ]; then
    echo "❌ Uno o más escaneos de Trivy fallaron (ver arriba)."
fi
if [ "$SCA_EXIT" -ne 0 ] || [ "$TRIVY_FAILED" -ne 0 ]; then
    echo "❌ Análisis de seguridad completado con fallos (ver arriba)."
    exit 1
fi
echo "🎉 Análisis de seguridad completado!"