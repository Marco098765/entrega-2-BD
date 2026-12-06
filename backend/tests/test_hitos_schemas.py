# backend/tests/test_hitos_schemas.py
# Tests unitarios para los esquemas Pydantic de Hito

import pytest
from decimal import Decimal
from datetime import time
from pydantic import ValidationError

from app.schemas.hito import (
    HitoCreate, HitoUpdate, HitoResponse,
    HorarioVisitaCreate, HorarioVisitaResponse,
    AnclajeRACreate, AnclajeRAResponse,
    HitoCercanoParams, HitoCercanoResponse
)


class TestHitoSchemas:
    """Tests para validación de esquemas de Hito."""

    def test_hito_create_valido(self):
        """Test creación de hito válido con todos los campos."""
        data = {
            "nombre_hito": "Parque Nacional",
            "nombre_parroquia": "Petare",
            "nombre_municipio": "Sucre",
            "nombre_estado": "Miranda",
            "descripcion": "Un parque hermoso",
            "estado_operativo": "disponible",
            "libre_acceso": True,
            "estado_conservacion": "bueno",
            "latitud": Decimal("10.4806"),
            "longitud": Decimal("-66.9036"),
            "elevacion": Decimal("100.0"),
            "categorias": ["Natural", "Recreativo"],
            "horarios": None
        }
        hito = HitoCreate(**data)
        assert hito.nombre_hito == "Parque Nacional"
        assert hito.libre_acceso is True
        assert len(hito.categorias) == 2

    def test_hito_create_sin_categorias_falla(self):
        """Test que crear hito sin categorías falla (RN-05)."""
        data = {
            "nombre_hito": "Parque Sin Categorias",
            "nombre_parroquia": "Petare",
            "nombre_municipio": "Sucre",
            "nombre_estado": "Miranda",
            "estado_operativo": "disponible",
            "libre_acceso": True,
            "estado_conservacion": "bueno",
            "latitud": Decimal("10.4806"),
            "longitud": Decimal("-66.9036"),
            "elevacion": Decimal("100.0"),
            "categorias": [],  # Vacío - debe fallar
        }
        with pytest.raises(ValidationError) as exc:
            HitoCreate(**data)
        assert "categorias" in str(exc.value).lower()

    def test_hito_create_estado_operativo_invalido_falla(self):
        """Test que estado_operativo inválido falla."""
        data = {
            "nombre_hito": "Test",
            "nombre_parroquia": "Petare",
            "nombre_municipio": "Sucre",
            "nombre_estado": "Miranda",
            "estado_operativo": "inexistente",  # Inválido
            "libre_acceso": True,
            "estado_conservacion": "bueno",
            "latitud": Decimal("10.4806"),
            "longitud": Decimal("-66.9036"),
            "elevacion": Decimal("100.0"),
            "categorias": ["Natural"],
        }
        with pytest.raises(ValidationError) as exc:
            HitoCreate(**data)
        assert "estado_operativo" in str(exc.value)

    def test_hito_create_coordenadas_fuera_rango_falla(self):
        """Test que latitud/longitud fuera de rango falla."""
        data = {
            "nombre_hito": "Test",
            "nombre_parroquia": "Petare",
            "nombre_municipio": "Sucre",
            "nombre_estado": "Miranda",
            "estado_operativo": "disponible",
            "libre_acceso": True,
            "estado_conservacion": "bueno",
            "latitud": Decimal("95.0"),  # Fuera de rango [-90, 90]
            "longitud": Decimal("-66.9036"),
            "elevacion": Decimal("100.0"),
            "categorias": ["Natural"],
        }
        with pytest.raises(ValidationError) as exc:
            HitoCreate(**data)
        assert "latitud" in str(exc.value).lower()

    def test_hito_update_parcial_valido(self):
        """Test actualización parcial de hito."""
        data = {
            "descripcion": "Nueva descripción",
            "estado_operativo": "en_restauracion",
        }
        update = HitoUpdate(**data)
        assert update.descripcion == "Nueva descripción"
        assert update.estado_operativo == "en_restauracion"
        assert update.libre_acceso is None  # No proporcionado

    def test_hito_update_cambio_libre_acceso(self):
        """Test actualización de libre_acceso."""
        update = HitoUpdate(libre_acceso=False)
        assert update.libre_acceso is False


class TestHorarioVisitaSchemas:
    """Tests para horarios de visita."""

    def test_horario_valido(self):
        """Test horario válido."""
        hor = HorarioVisitaCreate(dia_semana="lunes", hora_apertura=time(8, 0), hora_cierre=time(18, 0))
        assert hor.dia_semana == "lunes"
        assert hor.hora_apertura == time(8, 0)
        assert hor.hora_cierre == time(18, 0)

    def test_horario_cierre_menor_apertura_falla(self):
        """Test que hora_cierre <= hora_apertura falla."""
        with pytest.raises(ValidationError) as exc:
            HorarioVisitaCreate(dia_semana="lunes", hora_apertura=time(18, 0), hora_cierre=time(8, 0))
        assert "hora_cierre" in str(exc.value)

    def test_dia_semana_invalido_falla(self):
        """Test día de semana inválido falla."""
        with pytest.raises(ValidationError) as exc:
            HorarioVisitaCreate(dia_semana="funday", hora_apertura=time(8, 0), hora_cierre=time(18, 0))
        assert "dia_semana" in str(exc.value)


class TestAnclajeRASchemas:
    """Tests para puntos de anclaje AR."""

    def test_anclaje_valido(self):
        """Test anclaje AR válido."""
        data = {
            "nro_anclaje": 1,
            "latitud": Decimal("10.4806"),
            "longitud": Decimal("-66.9036"),
            "altitud": Decimal("100.0"),
            "azimut": Decimal("45.0"),
            "inclinacion": Decimal("10.0"),
            "rotacion": Decimal("0.0"),
            "id_recurso_3d": "modelo_001",
            "radio_activacion_m": Decimal("5.0"),
            "escala": Decimal("1.0")
        }
        anclaje = AnclajeRACreate(**data)
        assert anclaje.nro_anclaje == 1
        assert anclaje.radio_activacion_m == Decimal("5.0")

    def test_anclaje_radio_cero_falla(self):
        """Test que radio_activacion_m <= 0 falla."""
        data = {
            "nro_anclaje": 1,
            "latitud": Decimal("10.4806"),
            "longitud": Decimal("-66.9036"),
            "altitud": Decimal("100.0"),
            "azimut": Decimal("45.0"),
            "inclinacion": Decimal("10.0"),
            "rotacion": Decimal("0.0"),
            "id_recurso_3d": "modelo_001",
            "radio_activacion_m": Decimal("0"),  # Debe ser > 0
            "escala": Decimal("1.0")
        }
        with pytest.raises(ValidationError) as exc:
            AnclajeRACreate(**data)
        assert "radio_activacion_m" in str(exc.value)

    def test_anclaje_escala_cero_falla(self):
        """Test que escala <= 0 falla."""
        data = {
            "nro_anclaje": 1,
            "latitud": Decimal("10.4806"),
            "longitud": Decimal("-66.9036"),
            "altitud": Decimal("100.0"),
            "azimut": Decimal("45.0"),
            "inclinacion": Decimal("10.0"),
            "rotacion": Decimal("0.0"),
            "id_recurso_3d": "modelo_001",
            "radio_activacion_m": Decimal("5.0"),
            "escala": Decimal("0")  # Debe ser > 0
        }
        with pytest.raises(ValidationError) as exc:
            AnclajeRACreate(**data)
        assert "escala" in str(exc.value)


class TestHitoCercanoSchemas:
    """Tests para parámetros de búsqueda Haversine."""

    def test_params_validos(self):
        """Test parámetros válidos para búsqueda cercana."""
        params = HitoCercanoParams(
            latitud=Decimal("10.4806"),
            longitud=Decimal("-66.9036"),
            elevacion=Decimal("100.0"),
            radio=Decimal("5000")
        )
        assert params.radio == Decimal("5000")

    def test_radio_cero_falla(self):
        """Test que radio <= 0 falla."""
        with pytest.raises(ValidationError) as exc:
            HitoCercanoParams(
                latitud=Decimal("10.4806"),
                longitud=Decimal("-66.9036"),
                elevacion=Decimal("100.0"),
                radio=Decimal("0")
            )
        assert "radio" in str(exc.value)

    def test_coordenadas_invalidas_falla(self):
        """Test coordenadas fuera de rango fallan."""
        with pytest.raises(ValidationError) as exc:
            HitoCercanoParams(
                latitud=Decimal("100.0"),  # Fuera de rango
                longitud=Decimal("-66.9036"),
                elevacion=Decimal("100.0"),
                radio=Decimal("5000")
            )
        assert "latitud" in str(exc.value).lower()