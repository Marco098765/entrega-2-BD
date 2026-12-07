# tests/conftest.py
# Configuración global de pytest

import sys
from pathlib import Path

# Asegurar que el directorio raíz del proyecto está en el path
ROOT_DIR = Path(__file__).parent.parent
sys.path.insert(0, str(ROOT_DIR))

# Configuración de variables de entorno para tests
import os
os.environ.setdefault("TEST_DATABASE_URL", "postgresql://rutas_user:rutas_password@localhost:5432/rutas_venezuela_test")
os.environ.setdefault("DATABASE_URL", "postgresql://rutas_user:rutas_password@localhost:5432/rutas_venezuela_test")
os.environ.setdefault("SECRET_KEY", "test-secret-key-for-testing")
os.environ.setdefault("JWT_SECRET_KEY", "test-jwt-secret-key-for-testing")
