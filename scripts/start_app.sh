#!/bin/bash
# ============================================
# Script: start_app.sh
# Universidad Tecmilenio - Actividad Integradora
# ============================================
# Inicia la aplicación

set -e

echo "============================================"
echo "🚀 Starting Application"
echo "============================================"

# Iniciar servicio
echo "🔄 Iniciando servicio mi-app..."
systemctl start mi-app
systemctl enable mi-app

# Esperar a que el contenedor inicie
echo "⏳ Esperando a que la aplicación inicie..."
sleep 10

# Verificar que el contenedor está corriendo
if docker ps | grep -q mi-app; then
    echo "✅ Contenedor mi-app está corriendo"
    docker ps | grep mi-app
else
    echo "❌ Error: Contenedor no está corriendo"
    docker logs mi-app || true
    exit 1
fi

# Mostrar logs iniciales
echo "📋 Logs iniciales de la aplicación:"
docker logs --tail 20 mi-app

echo "✅ Application Start completado"

