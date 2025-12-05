# 🚀 Arquitectura Empresarial de Microservicios con Kubernetes, Helm y CI/CD en AWS

## Universidad Tecmilenio - Actividad Integradora

**Estudiante:** Hilary Camacho  
**Fecha:** Diciembre 2025

---

## 📋 Tabla de Contenidos

1. [Objetivo General](#-objetivo-general)
2. [Tecnologías Utilizadas](#-tecnologías-utilizadas)
3. [Estructura del Proyecto](#-estructura-del-proyecto)
4. [Fase 1: Docker y Kubernetes Local](#-fase-1--docker-y-kubernetes-local)
5. [Fase 2: Pipeline CI/CD](#-fase-2--pipeline-cicd-con-github-actions)
6. [Fase 3: Despliegue en AWS](#-fase-3--despliegue-automático-en-aws)
7. [Fase 4: Monitoreo](#-fase-4--monitoreo)
8. [Recursos AWS Creados](#-recursos-aws-creados)
9. [Comandos Útiles](#-comandos-útiles)

---

## 🎯 Objetivo General

Implementar un **ecosistema DevOps completo** que abarque todo el ciclo de vida de una aplicación moderna:

✅ Desarrollo de microservicio  
✅ Contenerización con Docker  
✅ Orquestación con Kubernetes  
✅ Empaquetado con Helm  
✅ CI/CD con GitHub Actions  
✅ Despliegue automatizado en AWS  
✅ Monitoreo con Prometheus y Grafana  

---

## 🛠 Tecnologías Utilizadas

| Tecnología | Versión | Uso |
|------------|---------|-----|
| 🐳 Docker | Latest | Contenerización |
| ☸️ Kubernetes/Minikube | v1.34.0 | Orquestación local |
| ⛵ Helm | v4.0.1 | Gestión de paquetes K8s |
| 🐍 Python/Flask | 3.11 | Microservicio backend |
| 🔧 GitHub Actions | v4 | CI/CD Pipelines |
| ☁️ AWS EC2 | t2.micro | Servidor de aplicación |
| ☁️ AWS S3 | - | Almacenamiento de artefactos |
| ☁️ AWS CodeDeploy | - | Despliegue automatizado |
| 📈 Prometheus | v2.47.0 | Recolección de métricas |
| 📊 Grafana | v10.1.0 | Visualización de métricas |

---

## 📁 Estructura del Proyecto

```
Act_Integradora Kubernetes/
│
├── 📂 app/                           # FASE 1.1 - Microservicio
│   ├── app.py                        # Aplicación Flask
│   ├── requirements.txt              # Dependencias Python
│   └── tests/
│       └── test_app.py               # Pruebas unitarias
│
├── 📂 kubernetes/                    # FASE 1.3 - Manifiestos K8s
│   ├── deployment.yaml               # Deployment (2 réplicas, QoS)
│   ├── service.yaml                  # Services (NodePort, ClusterIP)
│   ├── ingress.yaml                  # Ingress Controller
│   ├── configmap.yaml                # Configuración
│   └── namespace.yaml                # Namespace
│
├── 📂 helm/mi-app/                   # FASE 1.4 - Helm Chart
│   ├── Chart.yaml                    # Metadatos del chart
│   ├── values.yaml                   # Valores por defecto
│   ├── values-production.yaml        # Valores producción
│   └── templates/
│       ├── deployment.yaml
│       ├── service.yaml
│       ├── ingress.yaml
│       ├── configmap.yaml
│       ├── serviceaccount.yaml
│       ├── hpa.yaml
│       └── NOTES.txt
│
├── 📂 .github/workflows/             # FASE 2 - CI/CD
│   ├── ci.yml                        # Pipeline de CI
│   └── deploy.yml                    # Pipeline de CD
│
├── 📂 scripts/                       # FASE 3 - CodeDeploy
│   ├── before_install.sh
│   ├── after_install.sh
│   ├── start_app.sh
│   ├── stop_app.sh
│   └── validate_service.sh
│
├── 📂 aws/                           # FASE 3 - Infraestructura
│   ├── setup-infrastructure.sh
│   └── cleanup-infrastructure.sh
│
├── 📂 monitoring/                    # FASE 4 - Monitoreo
│   ├── prometheus-config.yaml
│   ├── prometheus-deployment.yaml
│   ├── grafana-deployment.yaml
│   ├── grafana-dashboard.yaml
│   └── setup-monitoring.sh
│
├── 📂 docs/                          # Documentación
│   ├── FASE3_AWS_DEPLOYMENT.md
│   ├── FASE4_MONITORING.md
│   ├── HELM_UPGRADE_ROLLBACK.md
│   ├── AWS_SETUP.md
│   └── GITHUB_SECRETS_SETUP.md
│
├── Dockerfile                        # FASE 1.2 - Contenerización
├── .dockerignore
├── .gitignore
├── appspec.yml                       # FASE 3 - CodeDeploy config
└── README.md
```

---

## 🐳 Fase 1 – Docker y Kubernetes Local

### 1.1 Microservicio

**Tecnología:** Python 3.11 + Flask

**Endpoints disponibles:**

| Endpoint | Método | Descripción | Respuesta |
|----------|--------|-------------|-----------|
| `/` | GET | Página principal | `App running – v1` |
| `/health` | GET | Health check (liveness) | `{"status": "healthy"}` |
| `/ready` | GET | Readiness probe | `{"status": "ready"}` |
| `/info` | GET | Información de la app | JSON con detalles |
| `/api/v1/status` | GET | Estado del servicio | JSON con estado |

### 1.2 Contenerización con Docker

```bash
# Construir imagen
docker build -t mi-app:v1 .

# Ejecutar contenedor
docker run -d -p 8080:5000 --name mi-app mi-app:v1

# Verificar
curl http://localhost:8080/
```

**Dockerfile:** Multi-stage build con Gunicorn para producción.

### 1.3 Despliegue en Kubernetes (Minikube)

```bash
# Iniciar Minikube
minikube start --driver=qemu2  # Mac Apple Silicon
# o
minikube start --driver=docker  # Linux/Windows

# Cargar imagen
minikube image load mi-app:v1

# Aplicar manifiestos
kubectl apply -f kubernetes/

# Verificar
kubectl get pods
kubectl get services
```

**Recursos creados:**
- Deployment con 2 réplicas
- Service NodePort (puerto 30080)
- Service ClusterIP interno
- Liveness y Readiness probes
- Recursos QoS (requests/limits)

### 1.4 Helm Chart

```bash
# Instalar
helm install mi-app-release ./helm/mi-app

# Verificar
helm list
helm status mi-app-release
```

### 1.5 Actualización y Rollback

```bash
# Upgrade (cambiar réplicas)
helm upgrade mi-app-release ./helm/mi-app --set replicaCount=3

# Ver historial
helm history mi-app-release

# Rollback
helm rollback mi-app-release 1

# Resultado del historial:
# REVISION  STATUS      DESCRIPTION
# 1         superseded  Install complete
# 2         superseded  Upgrade complete
# 3         deployed    Rollback to 1
```

---

## 🔧 Fase 2 – Pipeline CI/CD con GitHub Actions

### 2.1 Pipeline de CI (`.github/workflows/ci.yml`)

**Trigger:** Push a `main` o `develop`

**Jobs:**
1. ✅ **Test & Linting**
   - Checkout código
   - Configurar Python 3.11
   - Instalar dependencias
   - Linting con Flake8
   - Ejecutar pytest

2. ✅ **Build Docker**
   - Build imagen
   - Smoke test del contenedor

3. ✅ **Helm Lint**
   - Validar chart
   - Template preview

4. ✅ **K8s Lint**
   - Validar manifiestos

### 2.2 Pipeline de CD (`.github/workflows/deploy.yml`)

**Trigger:** Push a `main`

**Jobs:**
1. ✅ Ejecutar CI
2. ✅ Configurar credenciales AWS
3. ✅ Crear ZIP con artefactos
4. ✅ Subir a S3
5. ✅ Crear deployment en CodeDeploy
6. ✅ Verificar deployment

**Secretos requeridos en GitHub:**
```
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
AWS_SESSION_TOKEN (AWS Academy)
```

---

## ☁️ Fase 3 – Despliegue Automático en AWS

### 3.1 Arquitectura

```
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│   GitHub    │────▶│   Actions   │────▶│     S3      │
│   (Push)    │     │   (CI/CD)   │     │ (Artifacts) │
└─────────────┘     └─────────────┘     └──────┬──────┘
                                               │
                                               ▼
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│   Usuario   │◀────│     EC2     │◀────│ CodeDeploy  │
│   (HTTP)    │     │   (Docker)  │     │ (Deploy)    │
└─────────────┘     └─────────────┘     └─────────────┘
```

### 3.2 Recursos AWS Creados

| Recurso | Nombre/ID | Descripción |
|---------|-----------|-------------|
| 📦 S3 Bucket | `mi-app-deployments-1764910769` | Artefactos de deployment |
| 🖥️ EC2 Instance | `i-0cfc9276df5b21d95` | Servidor de aplicación |
| 🌐 IP Pública | `18.208.139.127` | Acceso a la aplicación |
| 🔐 Security Group | `sg-028b667aa54f5499a` | Puertos 22, 80, 5000 |
| 🚀 CodeDeploy App | `mi-app-codedeploy` | Aplicación de deployment |
| 📋 Deployment Group | `mi-app-deployment-group` | Grupo de instancias |

### 3.3 AppSpec y Scripts

**appspec.yml** define los hooks del ciclo de vida:

| Hook | Script | Acción |
|------|--------|--------|
| BeforeInstall | `before_install.sh` | Detener app, limpiar |
| AfterInstall | `after_install.sh` | Build Docker image |
| ApplicationStart | `start_app.sh` | Iniciar contenedor |
| ValidateService | `validate_service.sh` | Health check |

### 3.4 Flujo End-to-End

```
1. git push origin main
       ↓
2. GitHub Actions CI
   - Tests ✓
   - Build ✓
       ↓
3. GitHub Actions CD
   - ZIP artefactos
   - Upload S3
   - Trigger CodeDeploy
       ↓
4. CodeDeploy ejecuta hooks
   - Instalar
   - Build Docker
   - Iniciar app
   - Validar
       ↓
5. App disponible en http://18.208.139.127
```

---

## 📊 Fase 4 – Monitoreo

### 4.1 Stack de Monitoreo

| Componente | Puerto | Función |
|------------|--------|---------|
| Prometheus | 9090 | Recolección de métricas |
| Grafana | 3000 | Visualización y dashboards |

### 4.2 Despliegue

```bash
# Desplegar monitoreo
kubectl apply -f monitoring/

# Acceder a Prometheus
kubectl port-forward svc/prometheus 9090:9090 -n monitoring

# Acceder a Grafana
kubectl port-forward svc/grafana 3000:3000 -n monitoring
# Usuario: admin / Contraseña: admin123
```

### 4.3 Paneles del Dashboard

| Panel | Métrica | Query PromQL |
|-------|---------|--------------|
| 📊 CPU por Pod | Uso de CPU | `rate(container_cpu_usage_seconds_total{pod=~"mi-app.*"}[5m])` |
| 💾 Memoria por Pod | Uso de RAM | `container_memory_usage_bytes{pod=~"mi-app.*"}` |
| 🟢 Estado App | UP/DOWN | `up{job="mi-app"}` |
| 📦 Pods Running | Conteo pods | `kube_pod_status_phase{phase="Running"}` |
| 🌐 Requests/s | Throughput | `rate(http_requests_total[5m])` |
| ⏱️ Latencia | Tiempo respuesta | `histogram_quantile(0.95, http_request_duration_seconds)` |

### 4.4 Los Tres Pilares de Observabilidad

| Pilar | Herramienta | Propósito |
|-------|-------------|-----------|
| **Métricas** | Prometheus | Valores numéricos del sistema |
| **Logs** | ELK/Loki | Registros de eventos |
| **Trazas** | Jaeger | Seguimiento de requests |

---

## 📚 Recursos AWS Creados

### Resumen de Infraestructura

```
AWS Account: 706790761255
Region: us-east-1

├── S3
│   └── mi-app-deployments-1764910769 (bucket para artefactos)
│
├── EC2
│   └── mi-app-server (i-0cfc9276df5b21d95)
│       ├── AMI: Amazon Linux 2023
│       ├── Type: t2.micro
│       ├── IP: 18.208.139.127
│       └── Security Group: sg-028b667aa54f5499a
│
├── CodeDeploy
│   ├── Application: mi-app-codedeploy
│   └── Deployment Group: mi-app-deployment-group
│
└── IAM
    └── LabInstanceProfile (rol para EC2)
```

---

## 🔑 Comandos Útiles

### Docker
```bash
docker build -t mi-app:v1 .
docker run -d -p 8080:5000 mi-app:v1
docker logs mi-app
docker stop mi-app && docker rm mi-app
```

### Kubernetes
```bash
kubectl get all
kubectl get pods -l app=mi-app
kubectl logs -l app=mi-app
kubectl describe pod <pod-name>
kubectl port-forward svc/mi-app-release 8080:80
```

### Helm
```bash
helm install mi-app-release ./helm/mi-app
helm upgrade mi-app-release ./helm/mi-app --set replicaCount=3
helm history mi-app-release
helm rollback mi-app-release 1
helm uninstall mi-app-release
```

### Minikube
```bash
minikube start
minikube status
minikube image load mi-app:v1
minikube service mi-app-service --url
minikube stop
```

### AWS CLI
```bash
aws sts get-caller-identity
aws ec2 describe-instances --filters "Name=tag:Name,Values=mi-app-server"
aws s3 ls s3://mi-app-deployments-1764910769/
aws deploy list-deployments --application-name mi-app-codedeploy
```

---

## ✅ Checklist de Entrega

### Fase 1 - Docker y Kubernetes Local
- [x] Microservicio con endpoint `/` respondiendo "App running – v1"
- [x] Dockerfile funcional
- [x] Manifiestos Kubernetes (deployment, service, ingress)
- [x] Helm Chart completo
- [x] Documentación de upgrade y rollback

### Fase 2 - Pipeline CI/CD
- [x] Workflow CI con tests y build
- [x] Workflow CD con deploy a AWS
- [x] Secretos configurados en GitHub

### Fase 3 - Despliegue AWS
- [x] Instancia EC2 con CodeDeploy agent
- [x] Bucket S3 para artefactos
- [x] Aplicación CodeDeploy configurada
- [x] appspec.yml y scripts funcionales

### Fase 4 - Monitoreo
- [x] Prometheus desplegado
- [x] Grafana con dashboard
- [x] Paneles de CPU, Memoria, Estado, Requests, Latencia
- [x] Documentación de observabilidad

---

## 🔗 URLs de Acceso

| Servicio | URL | Credenciales |
|----------|-----|--------------|
| App en AWS | http://18.208.139.127 | - |
| App Local | http://localhost:8080 | - |
| Grafana | http://localhost:3000 | admin / admin123 |
| Prometheus | http://localhost:9090 | - |

---

## 📖 Referencias

- [Documentación de Kubernetes](https://kubernetes.io/docs/)
- [Documentación de Helm](https://helm.sh/docs/)
- [GitHub Actions](https://docs.github.com/en/actions)
- [AWS CodeDeploy](https://docs.aws.amazon.com/codedeploy/)
- [Prometheus](https://prometheus.io/docs/)
- [Grafana](https://grafana.com/docs/)

---

**Universidad Tecmilenio - 2025**  
Arquitectura Empresarial de Microservicios con Kubernetes, Helm y CI/CD en AWS
