#!/bin/bash
# ============================================
# Script de Limpieza de Infraestructura AWS
# Universidad Tecmilenio - Actividad Integradora
# ============================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

AWS_REGION="${AWS_REGION:-us-east-1}"

echo -e "${YELLOW}============================================${NC}"
echo -e "${YELLOW}   Limpieza de Infraestructura AWS${NC}"
echo -e "${YELLOW}============================================${NC}"

# Leer configuración si existe
if [ -f "aws-config.txt" ]; then
    source aws-config.txt
    echo -e "${GREEN}Configuración cargada desde aws-config.txt${NC}"
fi

echo -e "\n${RED}⚠️  ADVERTENCIA: Esto eliminará todos los recursos AWS${NC}"
read -p "¿Estás seguro? (y/N): " confirm
if [[ $confirm != [yY] ]]; then
    echo "Cancelado."
    exit 0
fi

# Eliminar Deployment Group
echo -e "\n${YELLOW}Eliminando Deployment Group...${NC}"
aws deploy delete-deployment-group \
    --application-name mi-app-codedeploy \
    --deployment-group-name mi-app-deployment-group \
    --region "$AWS_REGION" 2>/dev/null || echo "No encontrado"

# Eliminar Aplicación CodeDeploy
echo -e "${YELLOW}Eliminando Aplicación CodeDeploy...${NC}"
aws deploy delete-application \
    --application-name mi-app-codedeploy \
    --region "$AWS_REGION" 2>/dev/null || echo "No encontrada"

# Terminar instancia EC2
echo -e "${YELLOW}Terminando instancia EC2...${NC}"
INSTANCE_ID=$(aws ec2 describe-instances \
    --filters "Name=tag:Name,Values=mi-app-server" "Name=instance-state-name,Values=running,pending,stopped" \
    --query 'Reservations[0].Instances[0].InstanceId' \
    --output text \
    --region "$AWS_REGION" 2>/dev/null || echo "None")

if [ "$INSTANCE_ID" != "None" ] && [ -n "$INSTANCE_ID" ]; then
    aws ec2 terminate-instances --instance-ids "$INSTANCE_ID" --region "$AWS_REGION"
    echo "Esperando terminación..."
    aws ec2 wait instance-terminated --instance-ids "$INSTANCE_ID" --region "$AWS_REGION" || true
fi

# Eliminar bucket S3
echo -e "${YELLOW}Eliminando bucket S3...${NC}"
if [ -n "$S3_BUCKET" ]; then
    aws s3 rb "s3://${S3_BUCKET}" --force --region "$AWS_REGION" 2>/dev/null || echo "No encontrado"
fi

# Eliminar Security Group (esperar un momento)
sleep 5
echo -e "${YELLOW}Eliminando Security Group...${NC}"
aws ec2 delete-security-group --group-name mi-app-sg --region "$AWS_REGION" 2>/dev/null || echo "No encontrado"

# Eliminar Key Pair
echo -e "${YELLOW}Eliminando Key Pair...${NC}"
aws ec2 delete-key-pair --key-name mi-app-key --region "$AWS_REGION" 2>/dev/null || echo "No encontrado"
rm -f mi-app-key.pem

# Eliminar roles IAM
echo -e "${YELLOW}Eliminando roles IAM...${NC}"
aws iam remove-role-from-instance-profile \
    --instance-profile-name EC2CodeDeployProfile \
    --role-name EC2CodeDeployRole 2>/dev/null || true
aws iam delete-instance-profile --instance-profile-name EC2CodeDeployProfile 2>/dev/null || true

aws iam detach-role-policy \
    --role-name EC2CodeDeployRole \
    --policy-arn arn:aws:iam::aws:policy/service-role/AmazonEC2RoleforAWSCodeDeploy 2>/dev/null || true
aws iam detach-role-policy \
    --role-name EC2CodeDeployRole \
    --policy-arn arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess 2>/dev/null || true
aws iam delete-role --role-name EC2CodeDeployRole 2>/dev/null || true

aws iam detach-role-policy \
    --role-name CodeDeployServiceRole \
    --policy-arn arn:aws:iam::aws:policy/service-role/AWSCodeDeployRole 2>/dev/null || true
aws iam delete-role --role-name CodeDeployServiceRole 2>/dev/null || true

rm -f aws-config.txt

echo -e "\n${GREEN}============================================${NC}"
echo -e "${GREEN}   ✅ Limpieza completada${NC}"
echo -e "${GREEN}============================================${NC}"

