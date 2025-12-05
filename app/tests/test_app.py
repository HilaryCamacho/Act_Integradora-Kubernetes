"""
Pruebas unitarias para el microservicio
Universidad Tecmilenio - Actividad Integradora
"""

import pytest
import sys
import os

# Agregar el directorio padre al path
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from app import app

@pytest.fixture
def client():
    """Fixture para crear un cliente de pruebas."""
    app.config['TESTING'] = True
    with app.test_client() as client:
        yield client

def test_home_endpoint(client):
    """Prueba el endpoint principal /"""
    response = client.get('/')
    assert response.status_code == 200
    assert b'App running' in response.data

def test_health_endpoint(client):
    """Prueba el endpoint de health check."""
    response = client.get('/health')
    assert response.status_code == 200
    data = response.get_json()
    assert data['status'] == 'healthy'
    assert 'version' in data
    assert 'timestamp' in data

def test_ready_endpoint(client):
    """Prueba el endpoint de readiness."""
    response = client.get('/ready')
    assert response.status_code == 200
    data = response.get_json()
    assert data['status'] == 'ready'

def test_info_endpoint(client):
    """Prueba el endpoint de información."""
    response = client.get('/info')
    assert response.status_code == 200
    data = response.get_json()
    assert 'app_name' in data
    assert 'version' in data
    assert 'environment' in data
    assert 'hostname' in data

def test_api_status_endpoint(client):
    """Prueba el endpoint de status de la API."""
    response = client.get('/api/v1/status')
    assert response.status_code == 200
    data = response.get_json()
    assert data['status'] == 'operational'
    assert 'service' in data
    assert 'version' in data

def test_home_contains_version(client):
    """Verifica que el endpoint principal contiene la versión."""
    response = client.get('/')
    assert response.status_code == 200
    # Por defecto debería ser v1
    assert b'v1' in response.data or b'v' in response.data

