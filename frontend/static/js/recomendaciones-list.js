// frontend/static/js/recomendaciones-list.js
// Lógica para la página de recomendaciones de rutas

let rutasRecomendadas = [];

$(document).ready(function() {
    cargarInfoVisitante();
    cargarFiltrosDelimitacion();
    cargarRecomendaciones();
    
    // Eventos de filtros
    $('#filter-estado, #filter-municipio, #filter-dificultad').on('change', function() {
        filtrarRecomendaciones();
    });
    
    $('#btn-limpiar-filtros').on('click', function() {
        $('#filter-estado, #filter-municipio, #filter-dificultad').val('');
        $('#filter-municipio').prop('disabled', true).empty().append('<option value="">Todos</option>');
        filtrarRecomendaciones();
    });
    
    $('#btn-actualizar-recomendaciones').on('click', function() {
        const $btn = $(this);
        $btn.prop('disabled', true).html('<span class="spinner-border spinner-border-sm me-1"></span>Actualizando...');
        cargarRecomendaciones().always(function() {
            $btn.prop('disabled', false).html('<i class="fas fa-sync-alt me-1"></i>Actualizar Recomendaciones');
        });
    });
});

// Cargar información del visitante
function cargarInfoVisitante() {
    apiRequest('/auth/me')
        .done(function(data) {
            if (data.identificador && data.rol === 'visitante') {
                const parts = data.identificador.split(':');
                if (parts.length === 2) {
                    // Cargar detalles del visitante (nombre, accesibilidad)
                    apiRequest('/api/visitante/' + parts[0] + '/' + parts[1])
                        .done(function(visitante) {
                            $('#visitante-nombre').text(escapeHtml(visitante.nombres + ' ' + visitante.apellidos));
                            
                            if (visitante.necesidades_accesibilidad && visitante.necesidades_accesibilidad.length > 0) {
                                const necesidades = visitante.necesidades_accesibilidad.map(n => 
                                    '<span class="badge bg-info text-dark me-1">' + escapeHtml(n) + '</span>'
                                ).join(' ');
                                $('#visitante-accesibilidad').html('Necesidades de accesibilidad: ' + necesidades);
                            }
                        })
                        .fail(function() {
                            $('#visitante-nombre').text('Visitante (' + escapeHtml(data.identificador) + ')');
                        });
                }
            }
        })
        .fail(function() {
            $('#visitante-nombre').text('Visitante no identificado');
        });
}

// Cargar filtros de delimitación
function cargarFiltrosDelimitacion() {
    apiRequest('/api/estados')
        .done(function(estados) {
            const $select = $('#filter-estado');
            $select.empty().append('<option value="">Todos</option>');
            estados.forEach(e => $select.append('<option value="' + escapeHtml(e.nombre_estado) + '">' + escapeHtml(e.nombre_estado) + '</option>'));
        })
        .fail(function() {
            console.warn('No se pudieron cargar los estados para filtros');
        });
}

// Cargar municipios al cambiar estado
$('#filter-estado').on('change', function() {
    const estado = $(this).val();
    const $municipio = $('#filter-municipio');
    
    $municipio.empty().append('<option value="">Todos</option>').prop('disabled', !estado);
    
    if (estado) {
        apiRequest('/api/municipios', { data: { estado: estado } })
            .done(function(municipios) {
                municipios.forEach(m => $municipio.append('<option value="' + escapeHtml(m.nombre_municipio) + '">' + escapeHtml(m.nombre_municipio) + '</option>'));
            });
    }
    filtrarRecomendaciones();
});

// Cargar recomendaciones desde la API
function cargarRecomendaciones() {
    return apiRequest('/api/recomendaciones')
        .done(function(data) {
            rutasRecomendadas = data || [];
            renderRecomendaciones(rutasRecomendadas);
        })
        .fail(function(xhr) {
            console.error('Error cargando recomendaciones:', xhr.responseText);
            showToast('Error al cargar recomendaciones: ' + xhr.responseText, 'danger');
            $('#recomendaciones-container').html(`
                <div class="col-12 text-center py-4">
                    <div class="alert alert-danger">
                        <i class="fas fa-exclamation-triangle me-2"></i>
                        Error al cargar recomendaciones: ${escapeHtml(xhr.responseText)}
                    </div>
                </div>
            `);
        });
}

// Filtrar recomendaciones por estado, municipio y dificultad
function filtrarRecomendaciones() {
    const estado = $('#filter-estado').val();
    const municipio = $('#filter-municipio').val();
    const dificultad = $('#filter-dificultad').val();
    
    let filtradas = rutasRecomendadas;
    
    if (estado) {
        filtradas = filtradas.filter(r => r.nombre_estado === estado);
    }
    if (municipio) {
        filtradas = filtradas.filter(r => r.nombre_municipio === municipio);
    }
    if (dificultad) {
        filtradas = filtradas.filter(r => r.nivel_dificultad === dificultad);
    }
    
    renderRecomendaciones(filtradas);
}

// Renderizar tarjetas de recomendaciones
function renderRecomendaciones(rutas) {
    const $container = $('#recomendaciones-container');
    const $noResultados = $('#no-recomendaciones');
    
    $container.empty();
    
    if (!rutas || rutas.length === 0) {
        $container.hide();
        $noResultados.show();
        return;
    }
    
    $container.show();
    $noResultados.hide();
    
    rutas.forEach(ruta => {
        const badgeDificultad = {
            'facil': 'bg-success',
            'moderado': 'bg-warning text-dark',
            'dificil': 'bg-danger',
            'experto': 'bg-dark'
        };
        const badgeClass = badgeDificultad[ruta.nivel_dificultad] || 'bg-secondary';
        const dificultadLabel = ruta.nivel_dificultad.charAt(0).toUpperCase() + ruta.nivel_dificultad.slice(1);
        
        const cardHtml = `
            <div class="col-12 col-md-6 col-lg-4 mb-3">
                <div class="card h-100 ruta-card" data-ruta="${escapeHtml(ruta.nombre_ruta)}">
                    <div class="card-header d-flex justify-content-between align-items-center">
                        <h6 class="mb-0">${escapeHtml(ruta.nombre_ruta)}</h6>
                        <span class="badge ${badgeClass}">${escapeHtml(dificultadLabel)}</span>
                    </div>
                    <div class="card-body">
                        <p class="card-text text-muted small">${escapeHtml(ruta.descripcion || 'Sin descripción')}</p>
                        <div class="row text-center text-muted small mb-2">
                            <div class="col-6">
                                <i class="fas fa-map-marker-alt me-1"></i>
                                ${escapeHtml(ruta.nombre_municipio + ', ' + ruta.nombre_estado)}
                            </div>
                            <div class="col-6">
                                <i class="fas fa-clock me-1"></i>
                                ${escapeHtml(ruta.mejor_horario_inicio || 'No especificado')}
                            </div>
                        </div>
                        ${ruta.hitos_principales && ruta.hitos_principales.length > 0 ? `
                            <div class="mb-2">
                                <small class="text-muted"><strong>Hitos principales:</strong></small>
                                <div class="d-flex flex-wrap gap-1 mt-1">
                                    ${ruta.hitos_principales.slice(0, 3).map(h => '<span class="badge bg-light text-dark">' + escapeHtml(h) + '</span>').join(' ')}
                                    ${ruta.hitos_principales.length > 3 ? '<span class="badge bg-secondary">+' + (ruta.hitos_principales.length - 3) + ' más</span>' : ''}
                                </div>
                            </div>
                        ` : ''}
                    </div>
                    <div class="card-footer bg-transparent">
                        <button class="btn btn-outline-primary w-100 btn-ver-ruta" data-ruta="${escapeHtml(ruta.nombre_ruta)}" data-municipio="${escapeHtml(ruta.nombre_municipio)}" data-estado="${escapeHtml(ruta.nombre_estado)}">
                            <i class="fas fa-route me-1"></i>Ver Detalle
                        </button>
                    </div>
                </div>
            </div>
        `;
        $container.append(cardHtml);
    });
    
    // Enlazar eventos de botones
    $('.btn-ver-ruta').off('click').on('click', function() {
        const nombreRuta = $(this).data('ruta');
        const nombreMunicipio = $(this).data('municipio');
        const nombreEstado = $(this).data('estado');
        
        // Redirigir a la página de detalle de ruta (buscar por nombre)
        window.location.href = '/rutas?buscar=' + encodeURIComponent(nombreRuta);
    });
}