// frontend/static/js/wallet-list.js
// Lógica para la página de wallet digital

$(document).ready(function() {
    cargarWallet();
    
    // Auto-refresh cada 30 segundos
    setInterval(cargarWallet, 30000);
});

// Cargar wallet completa
function cargarWallet() {
    apiRequest('/api/wallet')
        .done(function(data) {
            renderCredenciales(data.credenciales || []);
            renderExperiencias(data.experiencias_promocionales || []);
            actualizarResumen(data.credenciales || [], data.experiencias_promocionales || []);
        })
        .fail(function(xhr) {
            console.error('Error cargando wallet:', xhr.responseText);
            showToast('Error al cargar wallet: ' + xhr.responseText, 'danger');
        });
}

// Actualizar tarjetas de resumen
function actualizarResumen(credenciales, experiencias) {
    $('#credenciales-activas').text(credenciales.length);
    $('#experiencias-vigentes').text(experiencias.length);
    $('#count-credenciales').text(credenciales.length + ' credencial' + (credenciales.length !== 1 ? 'es' : ''));
    $('#count-experiencias').text(experiencias.length + ' experiencia' + (experiencias.length !== 1 ? 's' : ''));
    
    // Calcular descuentos totales
    let totalDescuento = 0;
    experiencias.forEach(exp => {
        if (exp.precio_total && exp.porcentaje_descuento) {
            totalDescuento += (exp.precio_total * exp.porcentaje_descuento) / 100;
        }
    });
    $('#total-ahorro').text('$' + formatNumber(totalDescuento, 2));
    
    // Contar experiencias por vencer en 7 días
    const hoy = new Date();
    const en7Dias = new Date(hoy.getTime() + 7 * 24 * 60 * 60 * 1000);
    let proximasVencer = 0;
    experiencias.forEach(exp => {
        if (exp.fecha_vencimiento) {
            const venc = new Date(exp.fecha_vencimiento);
            if (venc <= en7Dias && venc >= hoy) {
                proximasVencer++;
            }
        }
    });
    $('#proximas-vencer').text(proximasVencer);
}

// Renderizar tabla de credenciales
function renderCredenciales(credenciales) {
    const $tbody = $('#credenciales-tbody');
    const $empty = $('#credenciales-empty');
    
    $tbody.empty();
    
    if (!credenciales || credenciales.length === 0) {
        $empty.show();
        return;
    }
    
    $empty.hide();
    
    credenciales.forEach(cred => {
        const fechaProg = cred.fecha_hora_programada ? new Date(cred.fecha_hora_programada).toLocaleDateString('es-VE', { 
            year: 'numeric', month: 'short', day: 'numeric', hour: '2-digit', minute: '2-digit' 
        }) : 'N/A';
        
        let lugar = 'N/A';
        if (cred.hito_id) {
            lugar = '<i class="fas fa-landmark me-1 text-primary"></i>' + escapeHtml(cred.nombre_parroquia_hito + ', ' + cred.nombre_municipio_hito);
        } else if (cred.rif_comercio) {
            lugar = '<i class="fas fa-store me-1 text-success"></i>Canje en comercio';
        }
        
        const rowHtml = `
            <tr>
                <td><code class="text-monospace">${escapeHtml(cred.codigo_verificacion)}</code></td>
                <td>${lugar}</td>
                <td>${fechaProg}</td>
                <td>$${formatNumber(cred.monto, 2)}</td>
                <td>${cred.beneficiarios}</td>
                <td class="text-center">
                    <div class="btn-group btn-group-sm">
                        <button class="btn btn-outline-primary btn-ver-credencial" 
                                data-codigo="${escapeHtml(cred.codigo_verificacion)}"
                                title="Ver detalles">
                            <i class="fas fa-eye"></i>
                        </button>
                        <button class="btn btn-outline-success btn-usar-credencial" 
                                data-codigo="${escapeHtml(cred.codigo_verificacion)}"
                                title="Usar/Canjear">
                            <i class="fas fa-qrcode"></i>
                        </button>
                    </div>
                </td>
            </tr>
        `;
        $tbody.append(rowHtml);
    });
    
    // Enlazar eventos
    $('.btn-ver-credencial').off('click').on('click', function() {
        const codigo = $(this).data('codigo');
        verDetalleCredencial(codigo);
    });
    
    $('.btn-usar-credencial').off('click').on('click', function() {
        const codigo = $(this).data('codigo');
        verQRCanje(codigo);
    });
}

// Renderizar experiencias promocionales como tarjetas
function renderExperiencias(experiencias) {
    const $container = $('#experiencias-container');
    const $empty = $('#experiencias-empty');
    
    $container.empty();
    
    if (!experiencias || experiencias.length === 0) {
        $empty.show();
        return;
    }
    
    $empty.hide();
    
    experiencias.forEach(exp => {
        const fechaVenc = exp.fecha_vencimiento ? new Date(exp.fecha_vencimiento) : null;
        const hoy = new Date();
        const diasRestantes = fechaVenc ? Math.ceil((fechaVenc - hoy) / (1000 * 60 * 60 * 24)) : 0;
        const porVencer = diasRestantes <= 7 && diasRestantes >= 0;
        const vencida = diasRestantes < 0;
        
        let badgeVencimiento = '';
        if (vencida) {
            badgeVencimiento = '<span class="badge bg-danger"><i class="fas fa-times-circle me-1"></i>Vencida</span>';
        } else if (porVencer) {
            badgeVencimiento = '<span class="badge bg-warning text-dark"><i class="fas fa-clock me-1"></i>Vence en ' + diasRestantes + ' día' + (diasRestantes !== 1 ? 's' : '') + '</span>';
        } else {
            badgeVencimiento = '<span class="badge bg-success"><i class="fas fa-check-circle me-1"></i>Vigente</span>';
        }
        
        const precioConDescuento = exp.precio_total && exp.porcentaje_descuento ? 
            exp.precio_total * (1 - exp.porcentaje_descuento / 100) : exp.precio_total;
        
        const cardHtml = `
            <div class="col-12 col-md-6 col-lg-4 mb-3">
                <div class="card h-100 experiencia-card ${vencida ? 'border-danger' : (porVencer ? 'border-warning' : '')}">
                    <div class="card-header d-flex justify-content-between align-items-center ${vencida ? 'bg-danger text-white' : (porVencer ? 'bg-warning text-dark' : 'bg-success text-white')}">
                        <h6 class="mb-0">${escapeHtml(exp.titulo)}</h6>
                        ${badgeVencimiento}
                    </div>
                    <div class="card-body">
                        <p class="card-text text-muted small">${escapeHtml(exp.descripcion || 'Sin descripción')}</p>
                        <div class="row text-center mb-2">
                            <div class="col-6">
                                <small class="text-muted">Precio Original</small>
                                <div class="text-decoration-line-through text-muted">$${formatNumber(exp.precio_total || 0, 2)}</div>
                            </div>
                            <div class="col-6">
                                <small class="text-muted">Con Descuento</small>
                                <div class="fw-bold text-success">$${formatNumber(precioConDescuento || 0, 2)}</div>
                            </div>
                        </div>
                        <div class="mb-2">
                            <small class="text-muted"><i class="fas fa-percent me-1"></i>${formatNumber(exp.porcentaje_descuento || 0, 1)}% descuento</small>
                        </div>
                        <div class="mb-2">
                            <small class="text-muted"><i class="fas fa-calendar me-1"></i>Vence: ${fechaVenc ? fechaVenc.toLocaleDateString('es-VE') : 'N/A'}</small>
                        </div>
                        ${exp.nombre_ruta ? '<div class="mb-2"><small class="text-muted"><i class="fas fa-route me-1"></i>Ruta: ' + escapeHtml(exp.nombre_ruta) + '</small></div>' : ''}
                        <div class="d-grid">
                            <button class="btn btn-outline-primary btn-sm btn-ver-experiencia" 
                                    data-titulo="${escapeHtml(exp.titulo)}"
                                    data-fecha-activacion="${exp.fecha_activacion || ''}"
                                    title="Ver detalles">
                                <i class="fas fa-info-circle me-1"></i>Ver Detalles
                            </button>
                        </div>
                    </div>
                </div>
            </div>
        `;
        $container.append(cardHtml);
    });
    
    // Enlazar eventos
    $('.btn-ver-experiencia').off('click').on('click', function() {
        const titulo = $(this).data('titulo');
        const fechaActivacion = $(this).data('fecha-activacion');
        verDetalleExperiencia(titulo, fechaActivacion);
    });
}

// Ver detalle de credencial en modal
function verDetalleCredencial(codigo) {
    apiRequest('/api/credenciales/' + codigo)
        .done(function(cred) {
            const fechaProg = cred.fecha_hora_programada ? new Date(cred.fecha_hora_programada).toLocaleString('es-VE') : 'N/A';
            const fechaCanje = cred.fecha_hora_canje ? new Date(cred.fecha_hora_canje).toLocaleString('es-VE') : 'No canjeada';
            
            let html = `
                <dl class="row">
                    <dt class="col-sm-4">Código de Verificación</dt>
                    <dd class="col-sm-8"><code>${escapeHtml(cred.codigo_verificacion)}</code></dd>
                    
                    <dt class="col-sm-4">Estado</dt>
                    <dd class="col-sm-8"><span class="badge bg-${cred.estado === 'emitido' ? 'success' : (cred.estado === 'canjeado' ? 'primary' : 'secondary')}">${escapeHtml(cred.estado)}</span></dd>
                    
                    <dt class="col-sm-4">Fecha Programada</dt>
                    <dd class="col-sm-8">${fechaProg}</dd>
                    
                    <dt class="col-sm-4">Fecha de Canje</dt>
                    <dd class="col-sm-8">${fechaCanje}</dd>
                    
                    <dt class="col-sm-4">Monto</dt>
                    <dd class="col-sm-8">$${formatNumber(cred.monto, 2)}</dd>
                    
                    <dt class="col-sm-4">Beneficiarios</dt>
                    <dd class="col-sm-8">${cred.beneficiarios}</dd>
            `;
            
            if (cred.hito_id) {
                html += `
                    <dt class="col-sm-4">Hito Asociado</dt>
                    <dd class="col-sm-8">${escapeHtml(cred.hito_id)} (${escapeHtml(cred.nombre_parroquia_hito + ', ' + cred.nombre_municipio_hito + ', ' + cred.nombre_estado_hito)})</dd>
                `;
            }
            
            if (cred.rif_comercio) {
                html += `
                    <dt class="col-sm-4">Comercio (Canje)</dt>
                    <dd class="col-sm-8">${escapeHtml(cred.rif_comercio)}</dd>
                `;
            }
            
            if (cred.nro_rtn_guia) {
                html += `
                    <dt class="col-sm-4">Guía Asociado</dt>
                    <dd class="col-sm-8">${escapeHtml(cred.nro_rtn_guia)} - ${escapeHtml(cred.codigo_licencia_guia)}</dd>
                `;
            }
            
            html += '</dl>';
            
            $('#modal-credencial-content').html(html);
            $('#modalCredencial').modal('show');
        })
        .fail(function(xhr) {
            showToast('Error al cargar detalles de credencial', 'danger');
        });
}

// Ver QR para canje
function verQRCanje(codigo) {
    // Generar QR code usando una librería o redirigir al validador
    const urlValidador = window.location.origin + '/credenciales/validador?codigo=' + encodeURIComponent(codigo);
    
    const html = `
        <div class="text-center">
            <p class="mb-3">Escanea este código QR para canjear la credencial:</p>
            <div id="qr-code" class="mb-3"></div>
            <p class="text-muted small">${escapeHtml(codigo)}</p>
            <div class="mt-3">
                <a href="${escapeHtml(urlValidador)}" target="_blank" class="btn btn-primary">
                    <i class="fas fa-external-link-alt me-1"></i>Abrir Validador
                </a>
            </div>
        </div>
    `;
    
    $('#modal-credencial-content').html(html);
    $('#modalCredencial').modal('show');
    
    // Generar QR code si la librería está disponible
    if (typeof QRCode !== 'undefined') {
        new QRCode(document.getElementById('qr-code'), {
            text: urlValidador,
            width: 200,
            height: 200,
            colorDark: '#000000',
            colorLight: '#ffffff',
            correctLevel: QRCode.CorrectLevel.H
        });
    } else {
        // Fallback: mostrar imagen de placeholder
        $('#qr-code').html('<div class="bg-light d-inline-block p-4 rounded"><i class="fas fa-qrcode fa-5x text-muted"></i><br><small class="text-muted">QR Code no disponible</small></div>');
    }
}

// Ver detalle de experiencia en modal
function verDetalleExperiencia(titulo, fechaActivacion) {
    apiRequest('/api/experiencias/' + encodeURIComponent(titulo) + '/' + encodeURIComponent(fechaActivacion))
        .done(function(exp) {
            const fechaAct = exp.fecha_activacion ? new Date(exp.fecha_activacion).toLocaleDateString('es-VE') : 'N/A';
            const fechaVenc = exp.fecha_vencimiento ? new Date(exp.fecha_vencimiento).toLocaleDateString('es-VE') : 'N/A';
            const precioConDesc = exp.precio_total && exp.porcentaje_descuento ? 
                exp.precio_total * (1 - exp.porcentaje_descuento / 100) : exp.precio_total;
            
            let html = `
                <dl class="row">
                    <dt class="col-sm-4">Título</dt>
                    <dd class="col-sm-8">${escapeHtml(exp.titulo)}</dd>
                    
                    <dt class="col-sm-4">Descripción</dt>
                    <dd class="col-sm-8">${escapeHtml(exp.descripcion || 'Sin descripción')}</dd>
                    
                    <dt class="col-sm-4">Fecha Activación</dt>
                    <dd class="col-sm-8">${fechaAct}</dd>
                    
                    <dt class="col-sm-4">Fecha Vencimiento</dt>
                    <dd class="col-sm-8">${fechaVenc}</dd>
                    
                    <dt class="col-sm-4">Precio Original</dt>
                    <dd class="col-sm-8">$${formatNumber(exp.precio_total, 2)}</dd>
                    
                    <dt class="col-sm-4">Descuento</dt>
                    <dd class="col-sm-8">${formatNumber(exp.porcentaje_descuento, 1)}%</dd>
                    
                    <dt class="col-sm-4">Precio Final</dt>
                    <dd class="col-sm-8"><strong class="text-success">$${formatNumber(precioConDesc, 2)}</strong></dd>
                    
                    <dt class="col-sm-4">Cupo Máximo</dt>
                    <dd class="col-sm-8">${exp.cupo_maximo}</dd>
            `;
            
            if (exp.codigo_promocional) {
                html += `
                    <dt class="col-sm-4">Código Promocional</dt>
                    <dd class="col-sm-8"><code>${escapeHtml(exp.codigo_promocional)}</code></dd>
                `;
            }
            
            if (exp.nombre_ruta) {
                html += `
                    <dt class="col-sm-4">Ruta Asociada</dt>
                    <dd class="col-sm-8">${escapeHtml(exp.nombre_ruta)} (${escapeHtml(exp.nombre_municipio + ', ' + exp.nombre_estado)})</dd>
                `;
            }
            
            if (exp.rif_comercio) {
                html += `
                    <dt class="col-sm-4">Comercio</dt>
                    <dd class="col-sm-8">${escapeHtml(exp.rif_comercio)}</dd>
                `;
            }
            
            html += '</dl>';
            
            $('#modal-experiencia-content').html(html);
            $('#modalExperiencia').modal('show');
        })
        .fail(function(xhr) {
            showToast('Error al cargar detalles de experiencia', 'danger');
        });
}