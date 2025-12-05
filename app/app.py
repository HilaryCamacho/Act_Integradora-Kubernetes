"""
Microservicio principal - Arquitectura Empresarial con Kubernetes
Universidad Tecmilenio - Actividad Integradora
"""

from flask import Flask, jsonify
import os
import socket
from datetime import datetime

app = Flask(__name__)

# Configuración desde variables de entorno
APP_VERSION = os.getenv('APP_VERSION', 'v1')
APP_NAME = os.getenv('APP_NAME', 'mi-app-kubernetes')
ENVIRONMENT = os.getenv('ENVIRONMENT', 'development')

@app.route('/')
def home():
    """Endpoint principal que muestra el estado de la aplicación."""
    return f"App running – {APP_VERSION}"

@app.route('/health')
def health():
    """Endpoint de health check para Kubernetes."""
    return jsonify({
        "status": "healthy",
        "version": APP_VERSION,
        "timestamp": datetime.utcnow().isoformat()
    }), 200

@app.route('/ready')
def ready():
    """Endpoint de readiness para Kubernetes."""
    return jsonify({
        "status": "ready",
        "version": APP_VERSION
    }), 200

@app.route('/info')
def info():
    """Endpoint con información detallada de la aplicación."""
    return jsonify({
        "app_name": APP_NAME,
        "version": APP_VERSION,
        "environment": ENVIRONMENT,
        "hostname": socket.gethostname(),
        "timestamp": datetime.utcnow().isoformat(),
        "message": "Microservicio desplegado con Kubernetes, Helm y CI/CD"
    }), 200

@app.route('/api/v1/status')
def api_status():
    """API endpoint para verificar el estado del servicio."""
    return jsonify({
        "service": APP_NAME,
        "version": APP_VERSION,
        "status": "operational",
        "uptime": "healthy",
        "environment": ENVIRONMENT
    }), 200

if __name__ == '__main__':
    port = int(os.getenv('PORT', 5000))
    debug_mode = os.getenv('FLASK_DEBUG', 'False').lower() == 'true'
    app.run(host='0.0.0.0', port=port, debug=debug_mode)

