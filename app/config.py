# backend/app/config.py
# Configuración de la aplicación

import os


class Settings:
    """Configuración de la aplicación desde variables de entorno."""
    
    # Clave secreta para sesiones y firmas
    # En producción: usar variable de entorno SECRET_KEY
    SECRET_KEY: str = os.getenv("SECRET_KEY", "dev-secret-key-change-in-production-min-32-chars")
    
    # Clave para JWT (si se usa en el futuro)
    JWT_SECRET_KEY: str = os.getenv("JWT_SECRET_KEY", "dev-jwt-secret-key-change-in-production")
    
    # Base de datos
    DATABASE_URL: str = os.getenv("DATABASE_URL", "postgresql://rutas_user:rutas_password@localhost:5432/rutas_venezuela")
    
    # Entorno
    APP_ENV: str = os.getenv("APP_ENV", "development")


settings = Settings()

# Para compatibilidad con código existente
SECRET_KEY = settings.SECRET_KEY
JWT_SECRET_KEY = settings.JWT_SECRET_KEY
DATABASE_URL = settings.DATABASE_URL
APP_ENV = settings.APP_ENV