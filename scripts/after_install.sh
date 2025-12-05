#!/bin/bash
# ============================================
# Script: after_install.sh
# Universidad Tecmilenio - Actividad Integradora
# ============================================
# Se ejecuta después de copiar los archivos

set -e

echo "============================================"
echo "📦 After Install - Configurando aplicación"
echo "============================================"

APP_DIR="/opt/mi-app"
cd $APP_DIR

# Leer versión del deployment
VERSION=$(cat VERSION 2>/dev/null || echo "unknown")
DEPLOY_TIME=$(cat DEPLOY_TIME 2>/dev/null || echo "unknown")

echo "📋 Versión: $VERSION"
echo "📋 Tiempo de despliegue: $DEPLOY_TIME"

# Establecer permisos correctos
echo "🔐 Estableciendo permisos..."
chown -R ec2-user:ec2-user $APP_DIR
chmod -R 755 $APP_DIR/scripts

# Construir imagen Docker
echo "🐳 Construyendo imagen Docker..."
docker build -t mi-app:$VERSION -t mi-app:latest .

# Verificar que la imagen se construyó
if docker images | grep -q mi-app; then
    echo "✅ Imagen Docker construida exitosamente"
    docker images | grep mi-app
else
    echo "❌ Error construyendo imagen Docker"
    exit 1
fi

# Crear archivo de servicio systemd para la aplicación
echo "📝 Creando servicio systemd..."
cat > /etc/systemd/system/mi-app.service << EOF
[Unit]
Description=Mi App Kubernetes - Microservicio
After=docker.service
Requires=docker.service

[Service]
Type=simple
Restart=always
RestartSec=10
ExecStartPre=-/usr/bin/docker stop mi-app
ExecStartPre=-/usr/bin/docker rm mi-app
ExecStart=/usr/bin/docker run --name mi-app -p 80:5000 \
    -e APP_VERSION=$VERSION \
    -e ENVIRONMENT=production \
    mi-app:latest
ExecStop=/usr/bin/docker stop mi-app

[Install]
WantedBy=multi-user.target
EOF

# Recargar systemd
systemctl daemon-reload

echo "✅ After Install completado"

