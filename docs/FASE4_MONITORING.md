# 📊 Fase 4: Monitoreo y Observabilidad

## Universidad Tecmilenio - Actividad Integradora

---

## 📋 Índice

1. [Conceptos de Observabilidad](#conceptos-de-observabilidad)
2. [Configuración de Prometheus + Grafana](#41-configuración-de-monitoreo)
3. [Paneles y Métricas](#42-paneles-y-métricas)
4. [Importancia en DevOps](#importancia-en-devops)

---

## 🔭 Conceptos de Observabilidad

La **observabilidad** en DevOps se basa en tres pilares fundamentales:

### Los Tres Pilares

```
┌─────────────────────────────────────────────────────────────┐
│                    OBSERVABILIDAD                           │
├─────────────────┬─────────────────┬─────────────────────────┤
│    MÉTRICAS     │      LOGS       │        TRAZAS           │
│   (Prometheus)  │  (ELK/Loki)     │    (Jaeger/Zipkin)      │
├─────────────────┼─────────────────┼─────────────────────────┤
│ • CPU           │ • Errores       │ • Request flow          │
│ • Memoria       │ • Eventos       │ • Latencia por servicio │
│ • Requests/s    │ • Debug info    │ • Dependencias          │
│ • Latencia      │ • Audit trail   │ • Bottlenecks           │
└─────────────────┴─────────────────┴─────────────────────────┘
```

### 📈 Métricas

Las métricas son **valores numéricos** que representan el estado del sistema en un momento dado.

**Tipos de métricas:**
- **Counter**: Valores que solo incrementan (ej: total de requests)
- **Gauge**: Valores que suben y bajan (ej: uso de memoria)
- **Histogram**: Distribución de valores (ej: latencia de requests)
- **Summary**: Similar a histogram con percentiles

**Ejemplos:**
```
# Counter
http_requests_total{method="GET", endpoint="/"} 1234

# Gauge
process_memory_bytes 52428800

# Histogram
http_request_duration_seconds_bucket{le="0.1"} 500
```

### 📝 Logs

Los logs son **registros textuales** de eventos que ocurren en el sistema.

**Niveles de log:**
- **DEBUG**: Información detallada para desarrollo
- **INFO**: Eventos normales de operación
- **WARN**: Situaciones anormales no críticas
- **ERROR**: Errores que afectan funcionalidad
- **FATAL**: Errores críticos que detienen el sistema

**Ejemplo estructurado:**
```json
{
  "timestamp": "2024-12-05T10:30:00Z",
  "level": "INFO",
  "service": "mi-app",
  "message": "Request processed",
  "request_id": "abc-123",
  "duration_ms": 45,
  "status_code": 200
}
```

### 🔗 Trazas (Tracing)

Las trazas permiten **seguir el flujo** de una request a través de múltiples servicios.

**Componentes:**
- **Trace**: Representa el viaje completo de una request
- **Span**: Representa una operación dentro del trace
- **Context**: Información propagada entre servicios

```
Trace ID: abc-123-xyz
├── Span 1: API Gateway (10ms)
│   └── Span 2: Auth Service (5ms)
├── Span 3: mi-app (25ms)
│   ├── Span 4: Database Query (15ms)
│   └── Span 5: Cache Lookup (2ms)
└── Span 6: Response (3ms)
Total: 60ms
```

---

## 4.1 Configuración de Monitoreo

### Opción A: Prometheus + Grafana en Minikube ✅

#### Desplegar Monitoreo

```bash
cd monitoring/
chmod +x setup-monitoring.sh
./setup-monitoring.sh
```

#### Acceder a los Servicios

```bash
# Prometheus (métricas)
kubectl port-forward svc/prometheus 9090:9090 -n monitoring
# Acceder: http://localhost:9090

# Grafana (dashboards)
kubectl port-forward svc/grafana 3000:3000 -n monitoring
# Acceder: http://localhost:3000
# Usuario: admin
# Contraseña: admin123
```

### Arquitectura de Monitoreo

```
┌─────────────────────────────────────────────────────────────┐
│                     MINIKUBE CLUSTER                         │
├─────────────────────────────────────────────────────────────┤
│  ┌─────────────┐    scrape     ┌─────────────────────────┐  │
│  │  mi-app     │◀──────────────│      Prometheus         │  │
│  │  (pods)     │    /metrics   │   (recolecta métricas)  │  │
│  └─────────────┘               └───────────┬─────────────┘  │
│                                            │                │
│                                            │ query          │
│                                            ▼                │
│                                ┌─────────────────────────┐  │
│                                │       Grafana           │  │
│                                │   (visualización)       │  │
│                                └─────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

---

## 4.2 Paneles y Métricas

### Dashboard Implementado

El dashboard `mi-app-dashboard.json` incluye los siguientes paneles:

#### Panel 1: 📊 Uso de CPU por Pod

**Query Prometheus:**
```promql
sum(rate(container_cpu_usage_seconds_total{namespace="default",pod=~"mi-app.*"}[5m])) by (pod) * 100
```

**Propósito:** Monitorear el consumo de CPU de cada pod de la aplicación para detectar:
- Pods con alto consumo que necesitan más recursos
- Picos de uso durante alta carga
- Pods que no están procesando (posible problema)

#### Panel 2: 💾 Uso de Memoria por Pod

**Query Prometheus:**
```promql
sum(container_memory_usage_bytes{namespace="default",pod=~"mi-app.*"}) by (pod)
```

**Propósito:** Monitorear el consumo de memoria para:
- Detectar memory leaks
- Planificar recursos adecuados
- Identificar pods con OOM (Out of Memory)

#### Panel 3: 🟢 Estado de la Aplicación

**Query Prometheus:**
```promql
up{job="mi-app"}
```

**Propósito:** Indicador simple UP/DOWN que muestra:
- 1 = Aplicación respondiendo
- 0 = Aplicación no disponible

#### Panel 4: 📦 Pods Running

**Query Prometheus:**
```promql
count(kube_pod_status_phase{namespace="default",pod=~"mi-app.*",phase="Running"})
```

**Propósito:** Contador de pods activos para:
- Verificar que el número esperado de réplicas está corriendo
- Detectar pods caídos rápidamente

#### Panel 5: 🌐 Peticiones por Segundo

**Query Prometheus:**
```promql
sum(rate(nginx_ingress_controller_requests{namespace="default",service=~"mi-app.*"}[5m])) by (service)
```

**Propósito:** Medir el throughput para:
- Entender patrones de tráfico
- Detectar picos o caídas anormales
- Planificar capacidad

#### Panel 6: ⏱️ Latencia de Respuesta

**Query Prometheus:**
```promql
histogram_quantile(0.95, sum(rate(nginx_ingress_controller_request_duration_seconds_bucket{namespace="default",service=~"mi-app.*"}[5m])) by (le, service)) * 1000
```

**Propósito:** Medir tiempos de respuesta (p95) para:
- Garantizar SLAs de rendimiento
- Detectar degradación de servicio
- Identificar endpoints lentos

---

## 🎯 Importancia en DevOps

### ¿Por qué es crítico el monitoreo?

#### 1. **Detección Temprana de Problemas**

```
Sin monitoreo:
  Usuario reporta → Equipo investiga → Diagnóstico → Solución
  Tiempo: HORAS

Con monitoreo:
  Alerta automática → Dashboard → Diagnóstico rápido → Solución
  Tiempo: MINUTOS
```

#### 2. **Toma de Decisiones Basada en Datos**

| Pregunta | Sin Datos | Con Métricas |
|----------|-----------|--------------|
| ¿Necesitamos más pods? | "Creo que sí" | "CPU al 85%, escalar a 5 pods" |
| ¿El deploy fue exitoso? | "Parece que sí" | "Latencia estable, 0 errores" |
| ¿Qué causó el incidente? | "No sabemos" | "Spike de memoria a las 14:32" |

#### 3. **Mejora Continua**

```
┌─────────────────────────────────────────────────┐
│              CICLO DE MEJORA                    │
│                                                 │
│    Medir ──▶ Analizar ──▶ Mejorar ──▶ Medir    │
│      │                                   │      │
│      └───────────────────────────────────┘      │
└─────────────────────────────────────────────────┘
```

### Métricas Clave (Golden Signals)

Google define 4 señales doradas para monitorear cualquier servicio:

| Signal | Descripción | Métrica |
|--------|-------------|---------|
| **Latency** | Tiempo de respuesta | p50, p95, p99 |
| **Traffic** | Demanda del sistema | requests/second |
| **Errors** | Tasa de fallos | error_rate % |
| **Saturation** | Qué tan "lleno" está | CPU%, Memory% |

### Alertas Recomendadas

```yaml
# Ejemplo de reglas de alerta
groups:
  - name: mi-app-alerts
    rules:
      - alert: HighCPU
        expr: cpu_usage > 80
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "CPU alto en {{ $labels.pod }}"

      - alert: AppDown
        expr: up{job="mi-app"} == 0
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "Aplicación no responde"

      - alert: HighLatency
        expr: http_request_duration_seconds > 2
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "Latencia elevada"
```

---

## 📚 Resumen

### Componentes Implementados

| Componente | Archivo | Puerto |
|------------|---------|--------|
| Prometheus | `prometheus-deployment.yaml` | 9090 |
| Grafana | `grafana-deployment.yaml` | 3000 |
| Dashboard | `grafana-dashboard.yaml` | - |
| Config | `prometheus-config.yaml` | - |

### Paneles del Dashboard

| # | Panel | Métrica |
|---|-------|---------|
| 1 | CPU por Pod | container_cpu_usage_seconds_total |
| 2 | Memoria por Pod | container_memory_usage_bytes |
| 3 | Estado App | up{job="mi-app"} |
| 4 | Pods Running | kube_pod_status_phase |
| 5 | Requests/s | nginx_ingress_controller_requests |
| 6 | Latencia | request_duration_seconds |

### Comandos Útiles

```bash
# Desplegar monitoreo
kubectl apply -f monitoring/

# Ver pods de monitoreo
kubectl get pods -n monitoring

# Port-forward Prometheus
kubectl port-forward svc/prometheus 9090:9090 -n monitoring

# Port-forward Grafana
kubectl port-forward svc/grafana 3000:3000 -n monitoring

# Ver métricas en Prometheus
curl http://localhost:9090/api/v1/query?query=up
```

