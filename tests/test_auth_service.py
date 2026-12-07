"""
Tests para el servicio de autenticación (Módulo 007 - Actores y Autenticación).
Tests unitarios para hash_password y verify_password.
"""
import pytest

from app.services.auth_service import hash_password, verify_password


def test_hash_password_returns_string():
    """Test que hash_password retorna un string no vacío."""
    password = "mi_contraseña_segura123"
    hashed = hash_password(password)
    
    assert isinstance(hashed, str)
    assert len(hashed) > 0
    assert hashed != password  # No debe ser el password en texto plano


def test_hash_password_different_each_time():
    """Test que el hash es diferente cada vez (usa salt aleatorio)."""
    password = "mi_contraseña_segura123"
    hashed1 = hash_password(password)
    hashed2 = hash_password(password)
    
    assert hashed1 != hashed2  # bcrypt usa salt aleatorio


def test_verify_password_correct():
    """Test que verify_password retorna True para contraseña correcta."""
    password = "mi_contraseña_segura123"
    hashed = hash_password(password)
    
    assert verify_password(password, hashed) is True


def test_verify_password_incorrect():
    """Test que verify_password retorna False para contraseña incorrecta."""
    password = "mi_contraseña_segura123"
    wrong_password = "otra_contraseña"
    hashed = hash_password(password)
    
    assert verify_password(wrong_password, hashed) is False


def test_verify_password_empty_string():
    """Test que verify_password maneja string vacío."""
    hashed = hash_password("password")
    
    assert verify_password("", hashed) is False


def test_hash_password_special_characters():
    """Test que hash_password funciona con caracteres especiales."""
    password = "pässwörd!@#$%^&*()_+{}|:<>?[]\\;',./"
    hashed = hash_password(password)
    
    assert verify_password(password, hashed) is True


def test_hash_password_unicode():
    """Test que hash_password funciona con Unicode."""
    password = "contraseña_español_中文_🔐"
    hashed = hash_password(password)
    
    assert verify_password(password, hashed) is True


def test_verify_password_with_invalid_hash():
    """Test que verify_password retorna False para hash inválido."""
    assert verify_password("password", "not_a_valid_hash") is False
    assert verify_password("password", "") is False
    assert verify_password("password", "invalid") is False


def test_hash_password_consistent_algorithm():
    """Test que el hash usa bcrypt (empieza con $2b$)."""
    password = "test"
    hashed = hash_password(password)
    
    assert hashed.startswith("$2b$")  # bcrypt identifier