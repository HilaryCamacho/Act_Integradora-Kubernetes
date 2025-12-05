# 🚀 Fase 3: Despliegue Automático en AWS

## Universidad Tecmilenio - Actividad Integradora

---

## 📋 Índice

1. [Arquitectura de Despliegue](#arquitectura-de-despliegue)
2. [Preparación de Infraestructura](#31-preparación-de-infraestructura)
3. [AppSpec y Scripts](#32-appspec-y-scripts)
4. [Flujo End-to-End](#33-flujo-end-to-end)
5. [Verificación](#verificación)

---

## 🏗️ Arquitectura de Despliegue

```
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│   GitHub Repo   │────▶│  GitHub Actions │────▶│    AWS S3       │
│   (Push code)   │     │  (CI/CD Pipeline)│     │  (Artifacts)    │
└─────────────────┘     └─────────────────┘     └────────┬────────┘
                                                          │
                                                          ▼
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│   Usuario       │◀────│   EC2 Instance  │◀────│  AWS CodeDeploy │
│   (Acceso App)  │     │   (Docker App)  │     │  (Deployment)   │
└─────────────────┘     └─────────────────┘     └─────────────────┘
```

---

## 3.1 Preparación de Infraestructura

### Recursos AWS Necesarios

| Recurso | Nombre | Propósito |
|---------|--------|-----------|
| S3 Bucket | `mi-app-deployments-xxx` | Almacenar artefactos ZIP |
| EC2 Instance | `mi-app-server` | Servidor de aplicación |
| IAM Role | `EC2CodeDeployRole` | Permisos para EC2 |
| IAM Role | `CodeDeployServiceRole` | Permisos para CodeDeploy |
| Security Group | `mi-app-sg` | Firewall (puertos 22, 80, 5000) |
| CodeDeploy App | `mi-app-codedeploy` | Aplicación de deployment |
| Deployment Group | `mi-app-deployment-group` | Grupo de instancias |

### Opción 1: Script Automatizado

```bash
cd aws/
chmod +x setup-infrastructure.sh
./setup-infrastructure.sh
```

### Opción 2: Configuración Manual

#### Paso 1: Crear Bucket S3

```bash
aws s3 mb s3://mi-app-deployments-bucket --region us-east-1
```

#### Paso 2: Crear Security Group

```bash
# Crear security group
SG_ID=$(aws ec2 create-security-group \
    --group-name mi-app-sg \
    --description "Security group para mi-app" \
    --query 'GroupId' --output text)

# Abrir puertos
aws ec2 authorize-security-group-ingress --group-id $SG_ID --protocol tcp --port 22 --cidr 0.0.0.0/0
aws ec2 authorize-security-group-ingress --group-id $SG_ID --protocol tcp --port 80 --cidr 0.0.0.0/0
aws ec2 authorize-security-group-ingress --group-id $SG_ID --protocol tcp --port 5000 --cidr 0.0.0.0/0
```

#### Paso 3: Crear Roles IAM

```bash
# Rol para EC2
aws iam create-role --role-name EC2CodeDeployRole \
    --assume-role-policy-document file://ec2-trust-policy.json

aws iam attach-role-policy --role-name EC2CodeDeployRole \
    --policy-arn arn:aws:iam::aws:policy/service-role/AmazonEC2RoleforAWSCodeDeploy

# Rol para CodeDeploy
aws iam create-role --role-name CodeDeployServiceRole \
    --assume-role-policy-document file://codedeploy-trust-policy.json

aws iam attach-role-policy --role-name CodeDeployServiceRole \
    --policy-arn arn:aws:iam::aws:policy/service-role/AWSCodeDeployRole
```

#### Paso 4: Lanzar EC2 con User Data

```bash
aws ec2 run-instances \
    --image-id ami-0abcdef1234567890 \
    --instance-type t2.micro \
    --key-name mi-app-key \
    --security-group-ids $SG_ID \
    --iam-instance-profile Name=EC2CodeDeployProfile \
    --user-data file://ec2-user-data.sh \
    --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=mi-app-server}]'
```

#### Paso 5: Crear Aplicación CodeDeploy

```bash
aws deploy create-application \
    --application-name mi-app-codedeploy \
    --compute-platform Server

aws deploy create-deployment-group \
    --application-name mi-app-codedeploy \
    --deployment-group-name mi-app-deployment-group \
    --service-role-arn arn:aws:iam::ACCOUNT:role/CodeDeployServiceRole \
    --ec2-tag-filters Key=Name,Value=mi-app-server,Type=KEY_AND_VALUE
```

---

## 3.2 AppSpec y Scripts

### Archivo appspec.yml

El archivo `appspec.yml` en la raíz del proyecto define:

```yaml
version: 0.0
os: linux

files:
  - source: /
    destination: /opt/mi-app

hooks:
  BeforeInstall:
    - location: scripts/before_install.sh
      timeout: 300
  AfterInstall:
    - location: scripts/after_install.sh
      timeout: 300
  ApplicationStart:
    - location: scripts/start_app.sh
      timeout: 300
  ValidateService:
    - location: scripts/validate_service.sh
      timeout: 300
```

### Scripts de Deployment

| Script | Hook | Propósito |
|--------|------|-----------|
| `before_install.sh` | BeforeInstall | Detener app existente, limpiar |
| `after_install.sh` | AfterInstall | Construir imagen Docker |
| `start_app.sh` | ApplicationStart | Iniciar contenedor |
| `validate_service.sh` | ValidateService | Verificar health check |

---

## 3.3 Flujo End-to-End

### Diagrama de Flujo

```
1. Developer hace PUSH a main
          │
          ▼
2. GitHub Actions dispara CI
   ├── Checkout código
   ├── Instalar dependencias
   ├── Ejecutar tests (pytest)
   └── Build imagen Docker
          │
          ▼
3. Si CI exitoso → Dispara CD
   ├── Configurar credenciales AWS
   ├── Crear ZIP con artefactos
   ├── Subir ZIP a S3
   └── Crear deployment en CodeDeploy
          │
          ▼
4. CodeDeploy ejecuta deployment
   ├── BeforeInstall: Preparar ambiente
   ├── Install: Copiar archivos
   ├── AfterInstall: Build Docker
   ├── ApplicationStart: Iniciar app
   └── ValidateService: Health check
          │
          ▼
5. App disponible en EC2
   http://<EC2-IP>:80/
```

### Configurar GitHub Secrets

Agregar en **Settings → Secrets → Actions**:

```
AWS_ACCESS_KEY_ID=AKIA...
AWS_SECRET_ACCESS_KEY=...
AWS_SESSION_TOKEN=...  (solo AWS Academy)
```

### Trigger del Pipeline

```bash
# Cualquier push a main dispara el flujo completo
git add .
git commit -m "Deploy: nueva versión"
git push origin main
```

---

## ✅ Verificación

### Verificar CodeDeploy Agent en EC2

```bash
ssh -i mi-app-key.pem ec2-user@<IP>
sudo service codedeploy-agent status
```

### Verificar Deployment

```bash
# Ver deployments recientes
aws deploy list-deployments \
    --application-name mi-app-codedeploy \
    --deployment-group-name mi-app-deployment-group

# Ver estado de un deployment específico
aws deploy get-deployment --deployment-id d-XXXXXXXXX
```

### Verificar Aplicación

```bash
# Desde tu máquina
curl http://<EC2-IP>/
curl http://<EC2-IP>/health
curl http://<EC2-IP>/info
```

---

## 🧹 Limpieza

```bash
cd aws/
chmod +x cleanup-infrastructure.sh
./cleanup-infrastructure.sh
```

