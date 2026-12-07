# app/utils/pdf.py
# Utilidad para generación de PDFs con WeasyPrint

import os
from typing import Optional
from fastapi.responses import StreamingResponse
from weasyprint import HTML
from io import BytesIO
from fastapi.templating import Jinja2Templates


# Configurar templates para PDF (misma carpeta que frontend)
templates = Jinja2Templates(directory="frontend/templates")


def generar_pdf(
    template_name: str,
    context: dict,
    filename: str,
    base_url: Optional[str] = None
) -> StreamingResponse:
    """
    Genera un PDF a partir de un template Jinja2 y lo devuelve como StreamingResponse.
    
    Args:
        template_name: Nombre del template (ej: "reportes/pdf_afluencia.html")
        context: Diccionario con variables para el template
        filename: Nombre del archivo PDF a descargar
        base_url: URL base para resolver rutas relativas (CSS, imágenes)
    
    Returns:
        StreamingResponse con Content-Type application/pdf
    """
    # Renderizar template HTML
    template = templates.get_template(template_name)
    html_content = template.render(context)
    
    # Configurar base_url para que WeasyPrint encuentre CSS/imágenes
    if base_url is None:
        base_url = os.path.abspath("frontend/templates")
    
    # Generar PDF
    pdf_bytes = HTML(string=html_content, base_url=base_url).write_pdf()
    
    # Devolver como respuesta streaming
    return StreamingResponse(
        BytesIO(pdf_bytes),
        media_type="application/pdf",
        headers={"Content-Disposition": f"attachment; filename={filename}"}
    )


def generar_pdf_desde_html(
    html_content: str,
    filename: str,
    base_url: Optional[str] = None
) -> StreamingResponse:
    """
    Genera un PDF directamente desde una cadena HTML.
    """
    if base_url is None:
        base_url = os.path.abspath("frontend/templates")
    
    pdf_bytes = HTML(string=html_content, base_url=base_url).write_pdf()
    
    return StreamingResponse(
        BytesIO(pdf_bytes),
        media_type="application/pdf",
        headers={"Content-Disposition": f"attachment; filename={filename}"}
    )
