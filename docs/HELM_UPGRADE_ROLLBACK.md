# 🔄 Guía de Actualización y Rollback con Helm

## Universidad Tecmilenio - Actividad Integradora

Este documento describe el proceso de actualización y rollback utilizando Helm como gestor de paquetes para Kubernetes.

---

## 📋 Índice

1. [Conceptos Básicos](#conceptos-básicos)
2. [Proceso de Actualización](#proceso-de-actualización)
3. [Proceso de Rollback](#proceso-de-rollback)
4. [Casos de Uso Comunes](#casos-de-uso-comunes)
5. [Evidencias y Resultados](#evidencias-y-resultados)

---

## 📚 Conceptos Básicos

### ¿Qué es un Release de Helm?

Un **release** es una instancia de un chart corriendo en un cluster de Kubernetes. Cada vez que instalas un chart, se crea un nuevo release. Helm mantiene un historial de todas las revisiones de cada release.

### ¿Qué es una Revisión?

Cada vez que realizas una instalación o actualización de un release, Helm crea una nueva **revisión**. Esto permite:
- Mantener historial de cambios
- Realizar rollback a versiones anteriores
- Auditar cambios en el tiempo

---

## ⬆️ Proceso de Actualización

### Paso 1: Verificar estado actual

```bash
# Ver releases instalados
helm list

# Ver estado del release
helm status mi-app-release

# Ver historial de revisiones
helm history mi-app-release
```

**Ejemplo de salida de `helm history`:**
```
REVISION    UPDATED                     STATUS      CHART           APP VERSION     DESCRIPTION
1           Thu Dec  5 10:00:00 2024    deployed    mi-app-1.0.0    1.0.0           Install complete
```

### Paso 2: Realizar la actualización

#### Actualizar número de réplicas

```bash
helm upgrade mi-app-release ./helm/mi-app --set replicaCount=3
```

#### Actualizar versión de imagen

```bash
helm upgrade mi-app-release ./helm/mi-app --set image.tag=v2
```

#### Actualizar múltiples valores

```bash
helm upgrade mi-app-release ./helm/mi-app \
  --set replicaCount=3 \
  --set image.tag=v2 \
  --set app.environment=staging
```

#### Actualizar usando archivo de valores

```bash
helm upgrade mi-app-release ./helm/mi-app -f values-production.yaml
```

### Paso 3: Verificar actualización

```bash
# Ver historial actualizado
helm history mi-app-release

# Ver pods
kubectl get pods -l app.kubernetes.io/instance=mi-app-release

# Ver estado detallado
helm status mi-app-release
```

**Ejemplo de salida después de upgrade:**
```
REVISION    UPDATED                     STATUS      CHART           APP VERSION     DESCRIPTION
1           Thu Dec  5 10:00:00 2024    superseded  mi-app-1.0.0    1.0.0           Install complete
2           Thu Dec  5 11:00:00 2024    deployed    mi-app-1.0.0    1.0.0           Upgrade complete
```

---

## ⏪ Proceso de Rollback

### Cuándo hacer Rollback

- La nueva versión tiene bugs críticos
- La aplicación no responde correctamente
- Problemas de rendimiento después del upgrade
- Cambios de configuración incorrectos

### Paso 1: Identificar revisión objetivo

```bash
# Ver historial de revisiones
helm history mi-app-release
```

### Paso 2: Ejecutar Rollback

#### Rollback a la revisión anterior

```bash
helm rollback mi-app-release
```

#### Rollback a una revisión específica

```bash
# Rollback a revisión 1
helm rollback mi-app-release 1
```

### Paso 3: Verificar Rollback

```bash
# Ver historial (nota la nueva revisión)
helm history mi-app-release

# Verificar pods
kubectl get pods -l app.kubernetes.io/instance=mi-app-release

# Verificar que la aplicación funciona
kubectl logs -l app.kubernetes.io/instance=mi-app-release
```

**Ejemplo de salida después de rollback:**
```
REVISION    UPDATED                     STATUS      CHART           APP VERSION     DESCRIPTION
1           Thu Dec  5 10:00:00 2024    superseded  mi-app-1.0.0    1.0.0           Install complete
2           Thu Dec  5 11:00:00 2024    superseded  mi-app-1.0.0    1.0.0           Upgrade complete
3           Thu Dec  5 12:00:00 2024    deployed    mi-app-1.0.0    1.0.0           Rollback to 1
```

---

## 🎯 Casos de Uso Comunes

### Caso 1: Actualizar versión de la aplicación

```bash
# Estado inicial: imagen v1, 2 réplicas
# Objetivo: actualizar a v2

# Paso 1: Actualizar imagen
helm upgrade mi-app-release ./helm/mi-app --set image.tag=v2

# Paso 2: Verificar
kubectl get pods
# Output: Pods recreándose con nueva versión

# Paso 3: Probar aplicación
curl http://<MINIKUBE-IP>:30080/
# Debería mostrar: "App running – v2"
```

### Caso 2: Escalar horizontalmente

```bash
# Estado inicial: 2 réplicas
# Objetivo: escalar a 5 réplicas

helm upgrade mi-app-release ./helm/mi-app --set replicaCount=5

# Verificar
kubectl get pods -l app.kubernetes.io/instance=mi-app-release
# Output: 5 pods running
```

### Caso 3: Rollback por error

```bash
# Situación: versión v2 tiene bugs, necesitamos volver a v1

# Paso 1: Verificar historial
helm history mi-app-release
# Identificamos que v1 era revisión 1

# Paso 2: Rollback
helm rollback mi-app-release 1

# Paso 3: Verificar
curl http://<MINIKUBE-IP>:30080/
# Debería mostrar: "App running – v1"
```

---

## 📸 Evidencias y Resultados

### Evidencia 1: Instalación inicial

```bash
$ helm install mi-app-release ./helm/mi-app
NAME: mi-app-release
LAST DEPLOYED: Thu Dec  5 10:00:00 2024
NAMESPACE: default
STATUS: deployed
REVISION: 1
```

### Evidencia 2: Upgrade exitoso

```bash
$ helm upgrade mi-app-release ./helm/mi-app --set replicaCount=3
Release "mi-app-release" has been upgraded. Happy Helming!
NAME: mi-app-release
LAST DEPLOYED: Thu Dec  5 11:00:00 2024
NAMESPACE: default
STATUS: deployed
REVISION: 2
```

### Evidencia 3: Historial de revisiones

```bash
$ helm history mi-app-release
REVISION    UPDATED                     STATUS      CHART           APP VERSION     DESCRIPTION
1           Thu Dec  5 10:00:00 2024    superseded  mi-app-1.0.0    1.0.0           Install complete
2           Thu Dec  5 11:00:00 2024    deployed    mi-app-1.0.0    1.0.0           Upgrade complete
```

### Evidencia 4: Rollback exitoso

```bash
$ helm rollback mi-app-release 1
Rollback was a success! Happy Helming!

$ helm history mi-app-release
REVISION    UPDATED                     STATUS      CHART           APP VERSION     DESCRIPTION
1           Thu Dec  5 10:00:00 2024    superseded  mi-app-1.0.0    1.0.0           Install complete
2           Thu Dec  5 11:00:00 2024    superseded  mi-app-1.0.0    1.0.0           Upgrade complete
3           Thu Dec  5 12:00:00 2024    deployed    mi-app-1.0.0    1.0.0           Rollback to 1
```

---

## 🔑 Comandos Clave Resumidos

| Acción | Comando |
|--------|---------|
| Instalar chart | `helm install mi-app-release ./helm/mi-app` |
| Actualizar release | `helm upgrade mi-app-release ./helm/mi-app --set key=value` |
| Ver historial | `helm history mi-app-release` |
| Rollback simple | `helm rollback mi-app-release` |
| Rollback específico | `helm rollback mi-app-release <revision>` |
| Ver estado | `helm status mi-app-release` |
| Desinstalar | `helm uninstall mi-app-release` |

---

## ⚠️ Mejores Prácticas

1. **Siempre verificar el historial antes de hacer rollback**
2. **Documentar los cambios realizados en cada upgrade**
3. **Probar los upgrades en un ambiente de staging primero**
4. **Mantener backups de los valores de configuración**
5. **Usar `--dry-run` para previsualizar cambios**

```bash
# Preview de un upgrade sin aplicarlo
helm upgrade mi-app-release ./helm/mi-app --set replicaCount=5 --dry-run
```

---

## 📖 Referencias

- [Documentación oficial de Helm](https://helm.sh/docs/)
- [Helm Upgrade](https://helm.sh/docs/helm/helm_upgrade/)
- [Helm Rollback](https://helm.sh/docs/helm/helm_rollback/)

