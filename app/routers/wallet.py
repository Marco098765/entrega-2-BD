# app/routers/wallet.py
# Endpoints para la billetera digital (Wallet).
# Módulo 010 - Valor Agregado (T-04)

from fastapi import APIRouter, Depends, HTTPException, Request
from psycopg2.extensions import connection

from app.schemas.gamificacion import WalletResponse
from app.services.wallet_service import WalletService
from app.db import get_db

router = APIRouter(prefix="/api/wallet", tags=["wallet"])


def get_wallet_service(db: connection = Depends(get_db)) -> WalletService:
    """Dependency injection del servicio de wallet."""
    return WalletService(db)


@router.get("", response_model=WalletResponse, summary="Obtener wallet del visitante autenticado")
def get_wallet(
    request: Request,
    service: WalletService = Depends(get_wallet_service)
):
    """
    Obtiene la wallet unificada del visitante logueado:
    - Credenciales en estado 'emitido' (boletos vigentes)
    - Experiencias promocionales vigentes (fecha_vencimiento >= hoy)
    """
    # Obtener visitante de la sesión
    tipo_documento = request.session.get("visitante_tipo_documento")
    numero_documento = request.session.get("visitante_numero_documento")
    
    if not tipo_documento or not numero_documento:
        raise HTTPException(status_code=401, detail="No autenticado como visitante")
    
    wallet = service.get_wallet(tipo_documento, numero_documento)
    return wallet
