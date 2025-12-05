#!/bin/bash
# ============================================
# Script: stop_app.sh
# Universidad Tecmilenio - Actividad Integradora
# ============================================
# Detiene la aplicación (útil para rollback)

set -e

echo "============================================"
echo "🛑 Stopping Application"
echo "============================================"

# Detener servicio systemd
if systemctl is-active --quiet mi-app; then
    echo "🔄 Deteniendo servicio mi-app..."
    systemctl stop mi-app
fi

# Detener contenedor Docker
if docker ps -q -f name=mi-app | grep -q .; then
    echo "🐳 Deteniendo contenedor Docker..."
    docker stop mi-app
    docker rm mi-app
fi

echo "✅ Aplicación detenida"

