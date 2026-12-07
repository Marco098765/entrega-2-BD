# backend/app/services/auth_service.py
# Servicio de autenticación: hashing y verificación de contraseñas

from passlib.hash import bcrypt


def hash_password(password: str) -> str:
    """
    Hashea una contraseña usando bcrypt.
    
    Args:
        password: Contraseña en texto plano
        
    Returns:
        Hash bcrypt de la contraseña
    """
    if not password:
        raise ValueError("La contraseña no puede estar vacía")
    return bcrypt.hash(password)


def verify_password(password: str, password_hash: str) -> bool:
    """
    Verifica una contraseña contra su hash.
    
    Args:
        password: Contraseña en texto plano a verificar
        password_hash: Hash bcrypt almacenado en la BD
        
    Returns:
        True si la contraseña coincide, False en caso contrario
    """
    if not password or not password_hash:
        return False
    try:
        return bcrypt.verify(password, password_hash)
    except Exception:
        # Si el hash es inválido o hay cualquier error, retornar False
        return False