# ☁️ Guía de Configuración de AWS

## Universidad Tecmilenio - Actividad Integradora

Este documento describe paso a paso cómo configurar los servicios de AWS necesarios para el despliegue automatizado con CodeDeploy.

---

## 📋 Índice

1. [Prerequisitos](#prerequisitos)
2. [Configurar S3](#paso-1-configurar-s3)
3. [Configurar IAM](#paso-2-configurar-iam)
4. [Configurar EC2](#paso-3-configurar-ec2)
5. [Configurar CodeDeploy](#paso-4-configurar-codedeploy)
6. [Configurar GitHub Secrets](#paso-5-configurar-github-secrets)
7. [Verificación](#verificación)

---

## 📋 Prerequisitos

- Cuenta de AWS activa (puede ser AWS Academy)
- AWS CLI instalado y configurado
- Acceso a la consola de AWS
- Repositorio en GitHub

---

## 🪣 Paso 1: Configurar S3

### Crear bucket para artefactos

```bash
# Crear bucket (el nombre debe ser único globalmente)
aws s3 mb s3://mi-app-deployments-bucket --region us-east-1

# Verificar creación
aws s3 ls | grep mi-app
```

### Configurar política del bucket (opcional)

```json
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Sid": "AllowCodeDeployAccess",
            "Effect": "Allow",
            "Principal": {
                "Service": "codedeploy.amazonaws.com"
            },
            "Action": [
                "s3:GetObject",
                "s3:GetObjectVersion"
            ],
            "Resource": "arn:aws:s3:::mi-app-deployments-bucket/*"
        }
    ]
}
```

---

## 👤 Paso 2: Configurar IAM

### 2.1 Crear rol para EC2

Este rol permite que la instancia EC2 acceda a S3 y sea gestionada por CodeDeploy.

**Política de confianza:**
```json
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
```

**Crear rol:**
```bash
# Crear rol
aws iam create-role \
    --role-name EC2CodeDeployRole \
    --assume-role-policy-document file://ec2-trust-policy.json

# Adjuntar políticas
aws iam attach-role-policy \
    --role-name EC2CodeDeployRole \
    --policy-arn arn:aws:iam::aws:policy/service-role/AmazonEC2RoleforAWSCodeDeploy

aws iam attach-role-policy \
    --role-name EC2CodeDeployRole \
    --policy-arn arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess

# Crear perfil de instancia
aws iam create-instance-profile --instance-profile-name EC2CodeDeployProfile

aws iam add-role-to-instance-profile \
    --instance-profile-name EC2CodeDeployProfile \
    --role-name EC2CodeDeployRole
```

### 2.2 Crear rol para CodeDeploy

**Política de confianza:**
```json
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
```

**Crear rol:**
```bash
aws iam create-role \
    --role-name CodeDeployServiceRole \
    --assume-role-policy-document file://codedeploy-trust-policy.json

aws iam attach-role-policy \
    --role-name CodeDeployServiceRole \
    --policy-arn arn:aws:iam::aws:policy/service-role/AWSCodeDeployRole
```

---

## 🖥️ Paso 3: Configurar EC2

### 3.1 Crear Security Group

```bash
# Crear security group
aws ec2 create-security-group \
    --group-name mi-app-sg \
    --description "Security group para mi-app"

# Permitir SSH (puerto 22)
aws ec2 authorize-security-group-ingress \
    --group-name mi-app-sg \
    --protocol tcp \
    --port 22 \
    --cidr 0.0.0.0/0

# Permitir HTTP (puerto 80)
aws ec2 authorize-security-group-ingress \
    --group-name mi-app-sg \
    --protocol tcp \
    --port 80 \
    --cidr 0.0.0.0/0

# Permitir puerto de la app (5000)
aws ec2 authorize-security-group-ingress \
    --group-name mi-app-sg \
    --protocol tcp \
    --port 5000 \
    --cidr 0.0.0.0/0
```

### 3.2 Crear Key Pair

```bash
aws ec2 create-key-pair \
    --key-name mi-app-key \
    --query 'KeyMaterial' \
    --output text > mi-app-key.pem

chmod 400 mi-app-key.pem
```

### 3.3 Lanzar Instancia EC2

```bash
# Obtener AMI de Amazon Linux 2 más reciente
AMI_ID=$(aws ec2 describe-images \
    --owners amazon \
    --filters "Name=name,Values=amzn2-ami-hvm-*-x86_64-gp2" \
    --query 'sort_by(Images, &CreationDate)[-1].ImageId' \
    --output text)

# Lanzar instancia
aws ec2 run-instances \
    --image-id $AMI_ID \
    --instance-type t2.micro \
    --key-name mi-app-key \
    --security-groups mi-app-sg \
    --iam-instance-profile Name=EC2CodeDeployProfile \
    --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=mi-app-server}]' \
    --user-data '#!/bin/bash
yum update -y
yum install -y ruby wget docker
cd /home/ec2-user
wget https://aws-codedeploy-us-east-1.s3.us-east-1.amazonaws.com/latest/install
chmod +x ./install
./install auto
systemctl start codedeploy-agent
systemctl enable codedeploy-agent
systemctl start docker
systemctl enable docker
usermod -a -G docker ec2-user'
```

### 3.4 Verificar instancia

```bash
# Obtener IP pública
aws ec2 describe-instances \
    --filters "Name=tag:Name,Values=mi-app-server" \
    --query 'Reservations[].Instances[].PublicIpAddress' \
    --output text

# Conectar por SSH
ssh -i mi-app-key.pem ec2-user@<IP-PUBLICA>

# Verificar CodeDeploy agent
sudo service codedeploy-agent status
```

---

## 🚀 Paso 4: Configurar CodeDeploy

### 4.1 Crear Aplicación

```bash
aws deploy create-application \
    --application-name mi-app-codedeploy \
    --compute-platform Server
```

### 4.2 Crear Deployment Group

```bash
# Obtener ARN del rol de CodeDeploy
ROLE_ARN=$(aws iam get-role \
    --role-name CodeDeployServiceRole \
    --query 'Role.Arn' \
    --output text)

# Crear deployment group
aws deploy create-deployment-group \
    --application-name mi-app-codedeploy \
    --deployment-group-name mi-app-deployment-group \
    --deployment-config-name CodeDeployDefault.OneAtATime \
    --service-role-arn $ROLE_ARN \
    --ec2-tag-filters Key=Name,Value=mi-app-server,Type=KEY_AND_VALUE
```

### 4.3 Verificar configuración

```bash
# Listar aplicaciones
aws deploy list-applications

# Ver detalles de la aplicación
aws deploy get-application --application-name mi-app-codedeploy

# Listar deployment groups
aws deploy list-deployment-groups --application-name mi-app-codedeploy
```

---

## 🔐 Paso 5: Configurar GitHub Secrets

Ir a tu repositorio en GitHub → **Settings** → **Secrets and variables** → **Actions**

### Agregar los siguientes secretos:

| Nombre del Secret | Descripción | Ejemplo |
|-------------------|-------------|---------|
| `AWS_ACCESS_KEY_ID` | ID de clave de acceso | `AKIAIOSFODNN7EXAMPLE` |
| `AWS_SECRET_ACCESS_KEY` | Clave secreta | `wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY` |
| `AWS_SESSION_TOKEN` | Token de sesión (si aplica) | Token largo... |

### Para AWS Academy:

1. Ir a **AWS Academy** → **Learner Lab**
2. Click en **AWS Details**
3. Click en **Show** junto a AWS CLI
4. Copiar las credenciales y agregarlas a GitHub Secrets

**Nota:** Las credenciales de AWS Academy expiran cada 4 horas.

---

## ✅ Verificación

### Verificar S3

```bash
# Subir archivo de prueba
echo "test" > test.txt
aws s3 cp test.txt s3://mi-app-deployments-bucket/

# Listar contenido
aws s3 ls s3://mi-app-deployments-bucket/
```

### Verificar EC2

```bash
# Verificar instancia está corriendo
aws ec2 describe-instances \
    --filters "Name=tag:Name,Values=mi-app-server" \
    --query 'Reservations[].Instances[].State.Name'
```

### Verificar CodeDeploy

```bash
# Verificar aplicación
aws deploy get-application --application-name mi-app-codedeploy

# Verificar deployment group
aws deploy get-deployment-group \
    --application-name mi-app-codedeploy \
    --deployment-group-name mi-app-deployment-group
```

### Deployment manual de prueba

```bash
# Crear ZIP de prueba
cd /path/to/proyecto
zip -r app-test.zip app/ scripts/ appspec.yml Dockerfile

# Subir a S3
aws s3 cp app-test.zip s3://mi-app-deployments-bucket/deployments/

# Crear deployment
aws deploy create-deployment \
    --application-name mi-app-codedeploy \
    --deployment-group-name mi-app-deployment-group \
    --s3-location bucket=mi-app-deployments-bucket,key=deployments/app-test.zip,bundleType=zip

# Ver estado
aws deploy get-deployment --deployment-id <DEPLOYMENT-ID>
```

---

## 🔧 Troubleshooting

### Error: "The deployment failed because no instances were found"

```bash
# Verificar que la instancia tiene el tag correcto
aws ec2 describe-instances \
    --filters "Name=tag:Name,Values=mi-app-server" \
    --query 'Reservations[].Instances[].Tags'

# Verificar que CodeDeploy agent está corriendo
ssh -i mi-app-key.pem ec2-user@<IP>
sudo service codedeploy-agent status
```

### Error: "The IAM role does not give permission"

```bash
# Verificar políticas del rol EC2
aws iam list-attached-role-policies --role-name EC2CodeDeployRole

# Verificar políticas del rol CodeDeploy
aws iam list-attached-role-policies --role-name CodeDeployServiceRole
```

### Error: "Failed to download application"

```bash
# Verificar acceso a S3 desde la instancia
ssh -i mi-app-key.pem ec2-user@<IP>
aws s3 ls s3://mi-app-deployments-bucket/
```

---

## 📊 Resumen de Recursos AWS Creados

| Recurso | Nombre | Propósito |
|---------|--------|-----------|
| S3 Bucket | `mi-app-deployments-bucket` | Almacena artefactos de deployment |
| IAM Role | `EC2CodeDeployRole` | Permisos para instancia EC2 |
| IAM Role | `CodeDeployServiceRole` | Permisos para CodeDeploy |
| Security Group | `mi-app-sg` | Reglas de firewall |
| EC2 Instance | `mi-app-server` | Servidor de aplicación |
| CodeDeploy App | `mi-app-codedeploy` | Aplicación de deployment |
| Deployment Group | `mi-app-deployment-group` | Grupo de instancias |

---

## 🧹 Limpieza (cuando termines)

```bash
# Eliminar deployment group
aws deploy delete-deployment-group \
    --application-name mi-app-codedeploy \
    --deployment-group-name mi-app-deployment-group

# Eliminar aplicación
aws deploy delete-application --application-name mi-app-codedeploy

# Terminar instancia EC2
aws ec2 terminate-instances --instance-ids <INSTANCE-ID>

# Eliminar bucket S3
aws s3 rb s3://mi-app-deployments-bucket --force

# Eliminar security group
aws ec2 delete-security-group --group-name mi-app-sg

# Eliminar key pair
aws ec2 delete-key-pair --key-name mi-app-key
rm mi-app-key.pem

# Eliminar roles IAM
aws iam remove-role-from-instance-profile \
    --instance-profile-name EC2CodeDeployProfile \
    --role-name EC2CodeDeployRole
aws iam delete-instance-profile --instance-profile-name EC2CodeDeployProfile
aws iam detach-role-policy --role-name EC2CodeDeployRole \
    --policy-arn arn:aws:iam::aws:policy/service-role/AmazonEC2RoleforAWSCodeDeploy
aws iam detach-role-policy --role-name EC2CodeDeployRole \
    --policy-arn arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess
aws iam delete-role --role-name EC2CodeDeployRole
```

