#!/bin/bash
# ============================================
# Script: validate_service.sh
# Universidad Tecmilenio - Actividad Integradora
# ============================================
# Valida que la aplicación esté funcionando correctamente

set -e

echo "============================================"
echo "✅ Validating Service"
echo "============================================"

MAX_RETRIES=12
RETRY_INTERVAL=5
HEALTH_URL="http://localhost/health"
HOME_URL="http://localhost/"

# Función para verificar endpoint
check_endpoint() {
    local url=$1
    local name=$2
    
    echo "🔍 Verificando endpoint: $name ($url)"
    
    for i in $(seq 1 $MAX_RETRIES); do
        if curl -sf "$url" > /dev/null 2>&1; then
            echo "✅ $name está respondiendo correctamente"
            return 0
        fi
        echo "⏳ Intento $i/$MAX_RETRIES - Esperando $RETRY_INTERVAL segundos..."
        sleep $RETRY_INTERVAL
    done
    
    echo "❌ $name no respondió después de $MAX_RETRIES intentos"
    return 1
}

# Verificar que el contenedor está corriendo
echo "🐳 Verificando contenedor Docker..."
if ! docker ps | grep -q mi-app; then
    echo "❌ El contenedor mi-app no está corriendo"
    docker logs mi-app || true
    exit 1
fi
echo "✅ Contenedor está corriendo"

# Verificar endpoint principal
check_endpoint "$HOME_URL" "Home Endpoint"

# Verificar health check
check_endpoint "$HEALTH_URL" "Health Check"

# Obtener respuesta del endpoint principal
echo ""
echo "📋 Respuesta del endpoint principal:"
curl -s "$HOME_URL"
echo ""

# Obtener información detallada
echo ""
echo "📊 Información de la aplicación:"
curl -s "http://localhost/info" | python3 -m json.tool 2>/dev/null || curl -s "http://localhost/info"
echo ""

# Mostrar estado del contenedor
echo ""
echo "🐳 Estado del contenedor:"
docker ps --filter name=mi-app --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

echo ""
echo "============================================"
echo "✅ Validación completada exitosamente"
echo "============================================"

