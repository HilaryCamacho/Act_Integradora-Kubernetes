#!/bin/bash
# ============================================
# Script de Configuración de Infraestructura AWS
# Universidad Tecmilenio - Actividad Integradora
# Fase 3: Despliegue Automático en AWS
# ============================================

set -e

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Variables de configuración
AWS_REGION="${AWS_REGION:-us-east-1}"
APP_NAME="mi-app"
S3_BUCKET="${APP_NAME}-deployments-$(date +%s)"
EC2_KEY_NAME="${APP_NAME}-key"
SECURITY_GROUP_NAME="${APP_NAME}-sg"
INSTANCE_TYPE="t2.micro"

echo -e "${BLUE}============================================${NC}"
echo -e "${BLUE}   Configuración de Infraestructura AWS${NC}"
echo -e "${BLUE}   Fase 3 - Actividad Integradora${NC}"
echo -e "${BLUE}============================================${NC}"

# Verificar AWS CLI
if ! command -v aws &> /dev/null; then
    echo -e "${RED}Error: AWS CLI no está instalado${NC}"
    exit 1
fi

# Verificar credenciales
echo -e "\n${YELLOW}[1/8] Verificando credenciales AWS...${NC}"
if aws sts get-caller-identity > /dev/null 2>&1; then
    ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
    echo -e "${GREEN}✓ Conectado a AWS Account: $ACCOUNT_ID${NC}"
else
    echo -e "${RED}Error: No se pudieron verificar las credenciales AWS${NC}"
    echo "Ejecuta: aws configure"
    exit 1
fi

# Crear bucket S3
echo -e "\n${YELLOW}[2/8] Creando bucket S3: $S3_BUCKET...${NC}"
if aws s3 mb "s3://${S3_BUCKET}" --region "$AWS_REGION" 2>/dev/null; then
    echo -e "${GREEN}✓ Bucket S3 creado: $S3_BUCKET${NC}"
else
    echo -e "${YELLOW}⚠ El bucket ya existe o hubo un error${NC}"
fi

# Crear Key Pair
echo -e "\n${YELLOW}[3/8] Creando Key Pair: $EC2_KEY_NAME...${NC}"
if aws ec2 describe-key-pairs --key-names "$EC2_KEY_NAME" --region "$AWS_REGION" > /dev/null 2>&1; then
    echo -e "${YELLOW}⚠ Key pair ya existe${NC}"
else
    aws ec2 create-key-pair \
        --key-name "$EC2_KEY_NAME" \
        --query 'KeyMaterial' \
        --output text \
        --region "$AWS_REGION" > "${EC2_KEY_NAME}.pem"
    chmod 400 "${EC2_KEY_NAME}.pem"
    echo -e "${GREEN}✓ Key pair creado y guardado en ${EC2_KEY_NAME}.pem${NC}"
fi

# Crear Security Group
echo -e "\n${YELLOW}[4/8] Creando Security Group: $SECURITY_GROUP_NAME...${NC}"
VPC_ID=$(aws ec2 describe-vpcs --filters "Name=isDefault,Values=true" --query 'Vpcs[0].VpcId' --output text --region "$AWS_REGION")

SG_ID=$(aws ec2 describe-security-groups \
    --filters "Name=group-name,Values=$SECURITY_GROUP_NAME" \
    --query 'SecurityGroups[0].GroupId' \
    --output text \
    --region "$AWS_REGION" 2>/dev/null || echo "None")

if [ "$SG_ID" == "None" ] || [ -z "$SG_ID" ]; then
    SG_ID=$(aws ec2 create-security-group \
        --group-name "$SECURITY_GROUP_NAME" \
        --description "Security group para $APP_NAME" \
        --vpc-id "$VPC_ID" \
        --query 'GroupId' \
        --output text \
        --region "$AWS_REGION")
    
    # Reglas de entrada
    aws ec2 authorize-security-group-ingress --group-id "$SG_ID" --protocol tcp --port 22 --cidr 0.0.0.0/0 --region "$AWS_REGION" 2>/dev/null || true
    aws ec2 authorize-security-group-ingress --group-id "$SG_ID" --protocol tcp --port 80 --cidr 0.0.0.0/0 --region "$AWS_REGION" 2>/dev/null || true
    aws ec2 authorize-security-group-ingress --group-id "$SG_ID" --protocol tcp --port 5000 --cidr 0.0.0.0/0 --region "$AWS_REGION" 2>/dev/null || true
    
    echo -e "${GREEN}✓ Security Group creado: $SG_ID${NC}"
else
    echo -e "${YELLOW}⚠ Security Group ya existe: $SG_ID${NC}"
fi

# Crear rol IAM para EC2
echo -e "\n${YELLOW}[5/8] Configurando roles IAM...${NC}"

# Trust policy para EC2
cat > /tmp/ec2-trust-policy.json << 'EOF'
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Principal": {
                "Service": "ec2.amazonaws.com"
            },
            "Action": "sts:AssumeRole"
        }
    ]
}
EOF

# Crear rol EC2
if ! aws iam get-role --role-name EC2CodeDeployRole > /dev/null 2>&1; then
    aws iam create-role \
        --role-name EC2CodeDeployRole \
        --assume-role-policy-document file:///tmp/ec2-trust-policy.json > /dev/null
    
    aws iam attach-role-policy \
        --role-name EC2CodeDeployRole \
        --policy-arn arn:aws:iam::aws:policy/service-role/AmazonEC2RoleforAWSCodeDeploy
    
    aws iam attach-role-policy \
        --role-name EC2CodeDeployRole \
        --policy-arn arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess
    
    echo -e "${GREEN}✓ Rol EC2CodeDeployRole creado${NC}"
else
    echo -e "${YELLOW}⚠ Rol EC2CodeDeployRole ya existe${NC}"
fi

# Crear instance profile
if ! aws iam get-instance-profile --instance-profile-name EC2CodeDeployProfile > /dev/null 2>&1; then
    aws iam create-instance-profile --instance-profile-name EC2CodeDeployProfile > /dev/null
    aws iam add-role-to-instance-profile \
        --instance-profile-name EC2CodeDeployProfile \
        --role-name EC2CodeDeployRole
    sleep 10  # Esperar a que el perfil esté disponible
    echo -e "${GREEN}✓ Instance Profile creado${NC}"
else
    echo -e "${YELLOW}⚠ Instance Profile ya existe${NC}"
fi

# Trust policy para CodeDeploy
cat > /tmp/codedeploy-trust-policy.json << 'EOF'
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Principal": {
                "Service": "codedeploy.amazonaws.com"
            },
            "Action": "sts:AssumeRole"
        }
    ]
}
EOF

# Crear rol CodeDeploy
if ! aws iam get-role --role-name CodeDeployServiceRole > /dev/null 2>&1; then
    aws iam create-role \
        --role-name CodeDeployServiceRole \
        --assume-role-policy-document file:///tmp/codedeploy-trust-policy.json > /dev/null
    
    aws iam attach-role-policy \
        --role-name CodeDeployServiceRole \
        --policy-arn arn:aws:iam::aws:policy/service-role/AWSCodeDeployRole
    
    echo -e "${GREEN}✓ Rol CodeDeployServiceRole creado${NC}"
else
    echo -e "${YELLOW}⚠ Rol CodeDeployServiceRole ya existe${NC}"
fi

# Lanzar instancia EC2
echo -e "\n${YELLOW}[6/8] Lanzando instancia EC2...${NC}"

# Obtener AMI de Amazon Linux 2023
AMI_ID=$(aws ec2 describe-images \
    --owners amazon \
    --filters "Name=name,Values=al2023-ami-2023*-x86_64" "Name=state,Values=available" \
    --query 'sort_by(Images, &CreationDate)[-1].ImageId' \
    --output text \
    --region "$AWS_REGION")

echo "Usando AMI: $AMI_ID"

# User data script para instalar CodeDeploy agent y Docker
USER_DATA=$(cat << 'USERDATA'
#!/bin/bash
yum update -y
yum install -y ruby wget docker

# Instalar CodeDeploy Agent
cd /home/ec2-user
wget https://aws-codedeploy-us-east-1.s3.us-east-1.amazonaws.com/latest/install
chmod +x ./install
./install auto
systemctl start codedeploy-agent
systemctl enable codedeploy-agent

# Configurar Docker
systemctl start docker
systemctl enable docker
usermod -a -G docker ec2-user

# Crear directorio de la aplicación
mkdir -p /opt/mi-app
chown ec2-user:ec2-user /opt/mi-app
USERDATA
)

# Verificar si ya existe una instancia con el nombre
EXISTING_INSTANCE=$(aws ec2 describe-instances \
    --filters "Name=tag:Name,Values=${APP_NAME}-server" "Name=instance-state-name,Values=running,pending" \
    --query 'Reservations[0].Instances[0].InstanceId' \
    --output text \
    --region "$AWS_REGION" 2>/dev/null || echo "None")

if [ "$EXISTING_INSTANCE" != "None" ] && [ -n "$EXISTING_INSTANCE" ]; then
    INSTANCE_ID=$EXISTING_INSTANCE
    echo -e "${YELLOW}⚠ Instancia ya existe: $INSTANCE_ID${NC}"
else
    INSTANCE_ID=$(aws ec2 run-instances \
        --image-id "$AMI_ID" \
        --instance-type "$INSTANCE_TYPE" \
        --key-name "$EC2_KEY_NAME" \
        --security-group-ids "$SG_ID" \
        --iam-instance-profile Name=EC2CodeDeployProfile \
        --user-data "$USER_DATA" \
        --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=${APP_NAME}-server}]" \
        --query 'Instances[0].InstanceId' \
        --output text \
        --region "$AWS_REGION")
    
    echo -e "${GREEN}✓ Instancia EC2 lanzada: $INSTANCE_ID${NC}"
    echo "Esperando a que la instancia esté lista..."
    aws ec2 wait instance-running --instance-ids "$INSTANCE_ID" --region "$AWS_REGION"
fi

# Obtener IP pública
PUBLIC_IP=$(aws ec2 describe-instances \
    --instance-ids "$INSTANCE_ID" \
    --query 'Reservations[0].Instances[0].PublicIpAddress' \
    --output text \
    --region "$AWS_REGION")

echo -e "${GREEN}✓ IP Pública: $PUBLIC_IP${NC}"

# Crear aplicación CodeDeploy
echo -e "\n${YELLOW}[7/8] Configurando CodeDeploy...${NC}"

if ! aws deploy get-application --application-name "${APP_NAME}-codedeploy" --region "$AWS_REGION" > /dev/null 2>&1; then
    aws deploy create-application \
        --application-name "${APP_NAME}-codedeploy" \
        --compute-platform Server \
        --region "$AWS_REGION"
    echo -e "${GREEN}✓ Aplicación CodeDeploy creada${NC}"
else
    echo -e "${YELLOW}⚠ Aplicación CodeDeploy ya existe${NC}"
fi

# Crear Deployment Group
CODEDEPLOY_ROLE_ARN=$(aws iam get-role --role-name CodeDeployServiceRole --query 'Role.Arn' --output text)

if ! aws deploy get-deployment-group \
    --application-name "${APP_NAME}-codedeploy" \
    --deployment-group-name "${APP_NAME}-deployment-group" \
    --region "$AWS_REGION" > /dev/null 2>&1; then
    
    aws deploy create-deployment-group \
        --application-name "${APP_NAME}-codedeploy" \
        --deployment-group-name "${APP_NAME}-deployment-group" \
        --service-role-arn "$CODEDEPLOY_ROLE_ARN" \
        --ec2-tag-filters Key=Name,Value=${APP_NAME}-server,Type=KEY_AND_VALUE \
        --deployment-config-name CodeDeployDefault.OneAtATime \
        --region "$AWS_REGION"
    echo -e "${GREEN}✓ Deployment Group creado${NC}"
else
    echo -e "${YELLOW}⚠ Deployment Group ya existe${NC}"
fi

# Resumen
echo -e "\n${BLUE}============================================${NC}"
echo -e "${GREEN}   ✅ INFRAESTRUCTURA CONFIGURADA${NC}"
echo -e "${BLUE}============================================${NC}"
echo ""
echo -e "📦 ${YELLOW}Bucket S3:${NC} $S3_BUCKET"
echo -e "🖥️  ${YELLOW}Instance ID:${NC} $INSTANCE_ID"
echo -e "🌐 ${YELLOW}IP Pública:${NC} $PUBLIC_IP"
echo -e "🔐 ${YELLOW}Security Group:${NC} $SG_ID"
echo -e "🚀 ${YELLOW}CodeDeploy App:${NC} ${APP_NAME}-codedeploy"
echo -e "📋 ${YELLOW}Deployment Group:${NC} ${APP_NAME}-deployment-group"
echo ""
echo -e "${BLUE}============================================${NC}"
echo -e "${YELLOW}PRÓXIMOS PASOS:${NC}"
echo -e "${BLUE}============================================${NC}"
echo ""
echo "1. Espera 2-3 minutos para que el CodeDeploy agent inicie"
echo ""
echo "2. Configura los secretos en GitHub:"
echo "   - AWS_ACCESS_KEY_ID"
echo "   - AWS_SECRET_ACCESS_KEY"
echo "   - AWS_SESSION_TOKEN (si usas AWS Academy)"
echo ""
echo "3. Actualiza las variables en .github/workflows/deploy.yml:"
echo "   - S3_BUCKET: $S3_BUCKET"
echo ""
echo "4. Conecta a la instancia:"
echo "   ssh -i ${EC2_KEY_NAME}.pem ec2-user@$PUBLIC_IP"
echo ""
echo "5. Verifica el agente CodeDeploy:"
echo "   sudo service codedeploy-agent status"
echo ""

# Guardar configuración
cat > aws-config.txt << EOF
# Configuración AWS generada
AWS_REGION=$AWS_REGION
S3_BUCKET=$S3_BUCKET
INSTANCE_ID=$INSTANCE_ID
PUBLIC_IP=$PUBLIC_IP
SECURITY_GROUP_ID=$SG_ID
KEY_NAME=$EC2_KEY_NAME
CODEDEPLOY_APP=${APP_NAME}-codedeploy
DEPLOYMENT_GROUP=${APP_NAME}-deployment-group
EOF

echo -e "${GREEN}Configuración guardada en aws-config.txt${NC}"

