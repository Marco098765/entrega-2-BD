# tests/test_rutas_schemas.py
# Tests unitarios de esquemas Pydantic para Rutas Turísticas (Módulo 003)

import pytest
from decimal import Decimal
from datetime import time

from app.schemas.ruta import (
    RutaCreate, RutaUpdate, RutaResponse, PasoCreate, PasoResponse,
    RutaListResponse
)
from pydantic import ValidationError


def test_paso_create_valido_hito():
    """Un paso válido con hito_id se acepta."""
    paso = PasoCreate(nro_orden=1, hito_id=10, parada_id=None)
    assert paso.nro_orden == 1
    assert paso.hito_id == 10
    assert paso.parada_id is None


def test_paso_create_valido_parada():
    """Un paso válido con parada_id se acepta."""
    paso = PasoCreate(nro_orden=2, hito_id=None, parada_id=20)
    assert paso.nro_orden == 2
    assert paso.hito_id is None
    assert paso.parada_id == 20


def test_paso_create_sin_hito_ni_parada_falla():
    """Un paso sin hito_id ni parada_id debe fallar (XOR)."""
    with pytest.raises(ValidationError):
        PasoCreate(nro_orden=1, hito_id=None, parada_id=None)


def test_paso_create_con_hito_y_parada_falla():
    """Un paso con ambos (hito_id y parada_id) debe fallar (XOR)."""
    with pytest.raises(ValidationError):
        PasoCreate(nro_orden=1, hito_id=10, parada_id=20)


def test_paso_create_orden_cero_falla():
    """nro_orden debe ser >= 1."""
    with pytest.raises(ValidationError):
        PasoCreate(nro_orden=0, hito_id=10, parada_id=None)


def test_ruta_create_valida():
    """Una ruta con 2 pasos válidos se acepta."""
    ruta = RutaCreate(
        nombre="Ruta del Cacao",
        municipio_origen_id=1,
        tipo="fija",
        duracion_estimada=180,
        mejor_horario=time(8, 0),
        nivel_dificultad="media",
        pasos=[
            PasoCreate(nro_orden=1, hito_id=10, parada_id=None),
            PasoCreate(nro_orden=2, hito_id=None, parada_id=20),
        ]
    )
    assert ruta.nombre == "Ruta del Cacao"
    assert ruta.tipo == "fija"
    assert len(ruta.pasos) == 2


def test_ruta_create_solo_un_paso_falla():
    """Una ruta con menos de 2 pasos debe fallar (min_length=2)."""
    with pytest.raises(ValidationError):
        RutaCreate(
            nombre="Ruta Invalida",
            municipio_origen_id=1,
            tipo="fija",
            duracion_estimada=180,
            mejor_horario=time(8, 0),
            nivel_dificultad="media",
            pasos=[PasoCreate(nro_orden=1, hito_id=10, parada_id=None)]
        )


def test_ruta_create_sin_pasos_falla():
    """Una ruta sin pasos debe fallar."""
    with pytest.raises(ValidationError):
        RutaCreate(
            nombre="Ruta Sin Pasos",
            municipio_origen_id=1,
            tipo="fija",
            duracion_estimada=180,
            mejor_horario=time(8, 0),
            nivel_dificultad="media",
            pasos=[]
        )


def test_ruta_create_tipo_invalido_falla():
    """tipo debe ser 'fija' o 'dinamica'."""
    with pytest.raises(ValidationError):
        RutaCreate(
            nombre="Ruta",
            municipio_origen_id=1,
            tipo="invalida",
            duracion_estimada=180,
            mejor_horario=time(8, 0),
            nivel_dificultad="media",
            pasos=[
                PasoCreate(nro_orden=1, hito_id=10, parada_id=None),
                PasoCreate(nro_orden=2, hito_id=None, parada_id=20),
            ]
        )


def test_ruta_create_nivel_invalido_falla():
    """nivel_dificultad debe ser 'baja', 'media' o 'alta'."""
    with pytest.raises(ValidationError):
        RutaCreate(
            nombre="Ruta",
            municipio_origen_id=1,
            tipo="fija",
            duracion_estimada=180,
            mejor_horario=time(8, 0),
            nivel_dificultad="extremo",
            pasos=[
                PasoCreate(nro_orden=1, hito_id=10, parada_id=None),
                PasoCreate(nro_orden=2, hito_id=None, parada_id=20),
            ]
        )


def test_ruta_create_duracion_cero_falla():
    """duracion_estimada debe ser > 0."""
    with pytest.raises(ValidationError):
        RutaCreate(
            nombre="Ruta",
            municipio_origen_id=1,
            tipo="fija",
            duracion_estimada=0,
            mejor_horario=time(8, 0),
            nivel_dificultad="media",
            pasos=[
                PasoCreate(nro_orden=1, hito_id=10, parada_id=None),
                PasoCreate(nro_orden=2, hito_id=None, parada_id=20),
            ]
        )


def test_ruta_update_parcial():
    """RutaUpdate acepta campos parciales."""
    upd = RutaUpdate(nombre="Nuevo Nombre")
    assert upd.nombre == "Nuevo Nombre"
    assert upd.tipo is None


def test_ruta_update_pasos_reemplazo():
    """RutaUpdate puede incluir pasos para reemplazo."""
    upd = RutaUpdate(
        pasos=[
            PasoCreate(nro_orden=1, hito_id=10, parada_id=None),
            PasoCreate(nro_orden=2, hito_id=None, parada_id=20),
        ]
    )
    assert len(upd.pasos) == 2


def test_ruta_response_from_attributes():
    """RutaResponse construye desde atributos (from_attributes)."""
    data = {
        "id": 1,
        "nombre": "Ruta X",
        "municipio_origen_id": 1,
        "tipo": "fija",
        "duracion_estimada": 180,
        "mejor_horario": time(8, 0),
        "nivel_dificultad": "media",
        "activo": True,
        "pasos": [],
    }
    ruta = RutaResponse.model_validate(data)
    assert ruta.id == 1
    assert ruta.nombre == "Ruta X"
    assert ruta.activo is True


def test_ruta_list_response():
    """RutaListResponse construye correctamente."""
    resp = RutaListResponse(
        data=[],
        recordsTotal=0,
        recordsFiltered=0,
        page=1,
        page_size=20,
        total_pages=0,
    )
    assert resp.page == 1
    assert resp.total_pages == 0
