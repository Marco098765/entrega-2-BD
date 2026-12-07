"""Tests para los esquemas Pydantic de Parada de Transporte."""
import pytest
from datetime import time
from decimal import Decimal
from pydantic import ValidationError

from app.schemas.parada import (
    ParadaCreate, ParadaUpdate, ParadaResponse, EquipamientoBase, EquipamientoCreate,
    ModalidadTransporte, EstadoOperativoParada
)


class TestParadaSchemas:
    """Tests para los esquemas de parada transporte."""

    def test_parada_create_valido(self):
        """Test creación válida de parada."""
        parada = ParadaCreate(
            codigo_oficial="P-001",
            nombre="Estación Metro Test",
            modalidad="metro",
            tarifa_basica=Decimal("0.50"),
            accesible=True,
            lat=Decimal("10.500000"),
            long=Decimal("-66.900000"),
            elev=Decimal("850.00"),
            hora_apertura=time(5, 0),
            hora_cierre=time(23, 0),
            estado_operativo="activa",
            frecuencia=4,
            aforo_maximo=500,
            via_id=1
        )
        assert parada.codigo_oficial == "P-001"
        assert parada.tarifa_basica == Decimal("0.50")
        assert parada.accesible is True

    def test_parada_create_tarifa_negativa_falla(self):
        """Test que tarifa negativa falla validación."""
        with pytest.raises(ValidationError) as exc_info:
            ParadaCreate(
                codigo_oficial="P-002",
                nombre="Test",
                modalidad="autobus_urbano",
                tarifa_basica=Decimal("-0.50"),  # Tarifa negativa
                accesible=True,
                lat=Decimal("10.500000"),
                long=Decimal("-66.900000"),
                elev=Decimal("850.00"),
                hora_apertura=time(5, 0),
                hora_cierre=time(21, 0),
                estado_operativo="activa",
                frecuencia=10,
                aforo_maximo=40,
                via_id=1
            )
        assert "tarifa_basica" in str(exc_info.value)

    def test_parada_create_aforo_cero_falla(self):
        """Test que aforo cero falla validación."""
        with pytest.raises(ValidationError) as exc_info:
            ParadaCreate(
                codigo_oficial="P-003",
                nombre="Test",
                modalidad="autobus_urbano",
                tarifa_basica=Decimal("0.30"),
                accesible=True,
                lat=Decimal("10.500000"),
                long=Decimal("-66.900000"),
                elev=Decimal("850.00"),
                hora_apertura=time(6, 0),
                hora_cierre=time(21, 0),
                estado_operativo="activa",
                frecuencia=10,
                aforo_maximo=0,  # Aforo cero
                via_id=1
            )
        assert "aforo_maximo" in str(exc_info.value)

    def test_parada_create_frecuencia_cero_falla(self):
        """Test que frecuencia cero falla validación."""
        with pytest.raises(ValidationError) as exc_info:
            ParadaCreate(
                codigo_oficial="P-004",
                nombre="Test",
                modalidad="autobus_urbano",
                tarifa_basica=Decimal("0.30"),
                accesible=True,
                lat=Decimal("10.500000"),
                long=Decimal("-66.900000"),
                elev=Decimal("850.00"),
                hora_apertura=time(6, 0),
                hora_cierre=time(21, 0),
                estado_operativo="activa",
                frecuencia=0,  # Frecuencia cero
                aforo_maximo=40,
                via_id=1
            )
        assert "frecuencia" in str(exc_info.value)

    def test_parada_create_estado_operativo_invalido_falla(self):
        """Test que estado_operativo inválido falla validación."""
        with pytest.raises(ValidationError) as exc_info:
            ParadaCreate(
                codigo_oficial="P-005",
                nombre="Test",
                modalidad="autobus_urbano",
                tarifa_basica=Decimal("0.30"),
                accesible=True,
                lat=Decimal("10.500000"),
                long=Decimal("-66.900000"),
                elev=Decimal("850.00"),
                hora_apertura=time(6, 0),
                hora_cierre=time(21, 0),
                estado_operativo="estado_invalido",  # Estado inválido
                frecuencia=10,
                aforo_maximo=40,
                via_id=1
            )
        assert "estado_operativo" in str(exc_info.value)

    def test_parada_create_modalidad_invalida_falla(self):
        """Test que modalidad inválida falla validación."""
        with pytest.raises(ValidationError) as exc_info:
            ParadaCreate(
                codigo_oficial="P-006",
                nombre="Test",
                modalidad="modalidad_invalida",  # Modalidad inválida
                tarifa_basica=Decimal("0.30"),
                accesible=True,
                lat=Decimal("10.500000"),
                long=Decimal("-66.900000"),
                elev=Decimal("850.00"),
                hora_apertura=time(6, 0),
                hora_cierre=time(21, 0),
                estado_operativo="activa",
                frecuencia=10,
                aforo_maximo=40,
                via_id=1
            )
        assert "modalidad" in str(exc_info.value)

    def test_parada_create_sin_via_id_falla(self):
        """Test que falta via_id falla validación."""
        with pytest.raises(ValidationError) as exc_info:
            ParadaCreate(
                codigo_oficial="P-007",
                nombre="Test",
                modalidad="autobus_urbano",
                tarifa_basica=Decimal("0.30"),
                accesible=True,
                lat=Decimal("10.500000"),
                long=Decimal("-66.900000"),
                elev=Decimal("850.00"),
                hora_apertura=time(6, 0),
                hora_cierre=time(21, 0),
                estado_operativo="activa",
                frecuencia=10,
                aforo_maximo=40
                # via_id faltante
            )
        assert "via_id" in str(exc_info.value)

    def test_parada_update_parcial_valido(self):
        """Test actualización parcial válida."""
        update = ParadaUpdate(
            nombre="Nuevo Nombre",
            tarifa_basica=Decimal("0.60")
        )
        assert update.nombre == "Nuevo Nombre"
        assert update.tarifa_basica == Decimal("0.60")


class TestEquipamientoParadaSchemas:
    """Tests para los esquemas de equipamiento de parada."""

    def test_equipamiento_create_con_valores(self):
        """Test creación válida de equipamiento."""
        equip = EquipamientoCreate(
            tiene_techo=True,
            tiene_iluminacion=True,
            tiene_taquilla=False,
            tiene_vigilancia=True,
            tiene_estacionamiento=False,
            tiene_bicicletero=True
        )
        assert equip.tiene_techo is True
        assert equip.tiene_bicicletero is True


class TestParadaCoordenadas:
    """Tests para validaciones de coordenadas."""

    def test_latitud_valida(self):
        """Test latitud en rango válido."""
        parada = ParadaCreate(
            codigo_oficial="P-008",
            nombre="Test",
            modalidad="autobus_urbano",
            tarifa_basica=Decimal("0.30"),
            accesible=True,
            lat=Decimal("45.0"),  # Válido
            long=Decimal("-66.900000"),
            elev=Decimal("850.00"),
            hora_apertura=time(6, 0),
            hora_cierre=time(21, 0),
            estado_operativo="activa",
            frecuencia=10,
            aforo_maximo=40,
            via_id=1
        )
        assert parada.lat == Decimal("45.0")

    def test_latitud_invalida_falla(self):
        """Test latitud fuera de rango falla."""
        with pytest.raises(ValidationError):
            ParadaCreate(
                codigo_oficial="P-009",
                nombre="Test",
                modalidad="autobus_urbano",
                tarifa_basica=Decimal("0.30"),
                accesible=True,
                lat=Decimal("100.0"),  # Inválido (> 90)
                long=Decimal("-66.900000"),
                elev=Decimal("850.00"),
                hora_apertura=time(6, 0),
                hora_cierre=time(21, 0),
                estado_operativo="activa",
                frecuencia=10,
                aforo_maximo=40,
                via_id=1
            )