# ============================================
# Dockerfile - Microservicio Kubernetes
# Universidad Tecmilenio - Actividad Integradora
# ============================================

# Etapa 1: Builder
FROM python:3.11-slim as builder

WORKDIR /app

# Instalar dependencias del sistema necesarias para compilar
RUN apt-get update && apt-get install -y --no-install-recommends \
    gcc \
    && rm -rf /var/lib/apt/lists/*

# Copiar requirements y instalar dependencias
COPY app/requirements.txt .
RUN pip install --no-cache-dir --user -r requirements.txt

# Etapa 2: Runtime
FROM python:3.11-slim as runtime

# Crear usuario no-root para seguridad
RUN groupadd -r appuser && useradd -r -g appuser appuser

WORKDIR /app

# Copiar dependencias instaladas desde builder
COPY --from=builder /root/.local /root/.local

# Asegurar que los scripts en .local están en PATH
ENV PATH=/root/.local/bin:$PATH

# Copiar código de la aplicación
COPY app/ .

# Variables de entorno por defecto
ENV APP_VERSION=v1 \
    APP_NAME=mi-app-kubernetes \
    ENVIRONMENT=production \
    PORT=5000 \
    FLASK_DEBUG=False

# Exponer puerto
EXPOSE 5000

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:5000/health')" || exit 1

# Comando de inicio con Gunicorn para producción
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", "--threads", "4", "app:app"]

