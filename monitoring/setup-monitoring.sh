#!/bin/bash
# ============================================
# Script de Configuración de Monitoreo
# Universidad Tecmilenio - Actividad Integradora
# Fase 4: Prometheus + Grafana en Minikube
# ============================================

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}============================================${NC}"
echo -e "${BLUE}   Configuración de Monitoreo${NC}"
echo -e "${BLUE}   Prometheus + Grafana en Minikube${NC}"
echo -e "${BLUE}============================================${NC}"

# Verificar que kubectl está configurado
if ! kubectl cluster-info > /dev/null 2>&1; then
    echo -e "${YELLOW}Error: kubectl no está configurado o Minikube no está corriendo${NC}"
    echo "Ejecuta: minikube start"
    exit 1
fi

# Crear namespace de monitoreo
echo -e "\n${YELLOW}[1/5] Creando namespace 'monitoring'...${NC}"
kubectl create namespace monitoring 2>/dev/null || echo "Namespace ya existe"

# Aplicar configuración de Prometheus
echo -e "\n${YELLOW}[2/5] Desplegando Prometheus...${NC}"
kubectl apply -f prometheus-config.yaml
kubectl apply -f prometheus-deployment.yaml

# Aplicar dashboard de Grafana
echo -e "\n${YELLOW}[3/5] Configurando Dashboard...${NC}"
kubectl apply -f grafana-dashboard.yaml

# Aplicar Grafana
echo -e "\n${YELLOW}[4/5] Desplegando Grafana...${NC}"
kubectl apply -f grafana-deployment.yaml

# Esperar a que los pods estén listos
echo -e "\n${YELLOW}[5/5] Esperando a que los pods estén listos...${NC}"
kubectl wait --for=condition=ready pod -l app=prometheus -n monitoring --timeout=120s || true
kubectl wait --for=condition=ready pod -l app=grafana -n monitoring --timeout=120s || true

# Mostrar estado
echo -e "\n${BLUE}============================================${NC}"
echo -e "${GREEN}   ✅ MONITOREO CONFIGURADO${NC}"
echo -e "${BLUE}============================================${NC}"

echo -e "\n📊 ${YELLOW}Estado de los pods:${NC}"
kubectl get pods -n monitoring

echo -e "\n🔗 ${YELLOW}Servicios:${NC}"
kubectl get svc -n monitoring

echo -e "\n${BLUE}============================================${NC}"
echo -e "${YELLOW}ACCESO A LOS SERVICIOS:${NC}"
echo -e "${BLUE}============================================${NC}"

echo -e "\n📈 ${GREEN}Prometheus:${NC}"
echo "   kubectl port-forward svc/prometheus 9090:9090 -n monitoring"
echo "   Accede a: http://localhost:9090"

echo -e "\n📊 ${GREEN}Grafana:${NC}"
echo "   kubectl port-forward svc/grafana 3000:3000 -n monitoring"
echo "   Accede a: http://localhost:3000"
echo "   Usuario: admin"
echo "   Contraseña: admin123"

echo -e "\n${BLUE}============================================${NC}"

