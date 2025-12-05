#!/bin/bash
# ============================================
# Script: before_install.sh
# Universidad Tecmilenio - Actividad Integradora
# ============================================
# Se ejecuta antes de instalar los archivos nuevos

set -e

echo "============================================"
echo "🔧 Before Install - Preparando ambiente"
echo "============================================"

# Detener la aplicación si está corriendo
echo "📦 Deteniendo aplicación existente..."
if systemctl is-active --quiet mi-app; then
    systemctl stop mi-app || true
fi

# Detener contenedor Docker si existe
if docker ps -q -f name=mi-app 2>/dev/null | grep -q .; then
    echo "🐳 Deteniendo contenedor Docker existente..."
    docker stop mi-app || true
    docker rm mi-app || true
fi

# Limpiar directorio de instalación anterior
if [ -d "/opt/mi-app" ]; then
    echo "🗑️ Limpiando instalación anterior..."
    rm -rf /opt/mi-app/*
fi

# Crear directorio si no existe
mkdir -p /opt/mi-app

# Verificar Docker está instalado
if ! command -v docker &> /dev/null; then
    echo "🐳 Instalando Docker..."
    yum update -y
    yum install -y docker
    systemctl start docker
    systemctl enable docker
    usermod -a -G docker ec2-user
fi

# Asegurar que Docker está corriendo
systemctl start docker || true

echo "✅ Before Install completado"

