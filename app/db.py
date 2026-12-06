# backend/app/db.py
# Conexión a base de datos PostgreSQL

import os
from contextlib import contextmanager
from psycopg2 import pool
from psycopg2.extensions import connection

# Pool de conexiones global
_db_pool: pool.SimpleConnectionPool = None


def init_db_pool():
    """Inicializa el pool de conexiones a la base de datos."""
    global _db_pool
    database_url = os.getenv("DATABASE_URL")
    if not database_url:
        raise RuntimeError("DATABASE_URL no configurado en variables de entorno")
    
    _db_pool = pool.SimpleConnectionPool(
        minconn=1,
        maxconn=10,
        dsn=database_url
    )


def close_db_pool():
    """Cierra el pool de conexiones."""
    global _db_pool
    if _db_pool:
        _db_pool.closeall()
        _db_pool = None


@contextmanager
def get_db_connection() -> connection:
    """Obtiene una conexión del pool (context manager)."""
    if _db_pool is None:
        init_db_pool()
    
    conn = _db_pool.getconn()
    try:
        yield conn
    finally:
        _db_pool.putconn(conn)


# Dependency para FastAPI
def get_db() -> connection:
    """Dependency de FastAPI para inyectar conexión a BD."""
    with get_db_connection() as conn:
        yield conn