// frontend/static/js/hitos-list.js
// Lógica para la tabla de hitos con DataTables y mapa Leaflet

$(document).ready(function() {
    // ============================================================
    // INICIALIZAR MAPA LEAFLET
    // ============================================================
    let mapaHitos;
    let marcadoresLayer = L.layerGroup();
    
    function inicializarMapa() {
        // Centrar en Venezuela (aprox. Caracas)
        mapaHitos = L.map('mapa-hitos').setView([10.4806, -66.9036], 6);
        
        // Capa base OpenStreetMap
        L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
            attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
            maxZoom: 18
        }).addTo(mapaHitos);
        
        // Añadir capa de marcadores
        marcadoresLayer.addTo(mapaHitos);
        
        // Ajustar tamaño del mapa después de un breve delay
        setTimeout(() => {
            mapaHitos.invalidateSize();
        }, 100);
    }
    
    // Iconos personalizados para marcadores
    const iconoHito = L.icon({
        iconUrl: 'https://unpkg.com/leaflet@1.9.4/dist/images/marker-icon.png',
        iconRetinaUrl: 'https://unpkg.com/leaflet@1.9.4/dist/images/marker-icon-2x.png',
        shadowUrl: 'https://unpkg.com/leaflet@1.9.4/dist/images/marker-shadow.png',
        iconSize: [25, 41],
        iconAnchor: [12, 41],
        popupAnchor: [1, -34],
        shadowSize: [41, 41]
    });
    
    const iconoHitoLibre = L.icon({
        iconUrl: 'https://raw.githubusercontent.com/pointhi/leaflet-color-markers/master/img/marker-icon-2x-green.png',
        iconRetinaUrl: 'https://raw.githubusercontent.com/pointhi/leaflet-color-markers/master/img/marker-icon-2x-green.png',
        shadowUrl: 'https://unpkg.com/leaflet@1.9.4/dist/images/marker-shadow.png',
        iconSize: [25, 41],
        iconAnchor: [12, 41],
        popupAnchor: [1, -34],
        shadowSize: [41, 41]
    });
    
    // Función para actualizar marcadores en el mapa
    function actualizarMarcadores(hitos) {
        if (!mapaHitos) return;
        
        marcadoresLayer.clearLayers();
        let bounds = [];
        
        hitos.forEach(hito => {
            const lat = parseFloat(hito.latitud);
            const lng = parseFloat(hito.longitud);
            
            if (isNaN(lat) || isNaN(lng)) return;
            
            const icono = hito.libre_acceso ? iconoHitoLibre : iconoHito;
            const marcador = L.marker([lat, lng], { icon: icono });
            
            // Popup con información del hito
            let popupContent = `
                <div class="hito-popup">
                    <h6>${escapeHtml(hito.nombre_hito)}</h6>
                    <p class="mb-1 small text-muted">
                        ${escapeHtml(hito.nombre_parroquia)}, ${escapeHtml(hito.nombre_municipio)}, ${escapeHtml(hito.nombre_estado)}
                    </p>
                    <span class="badge ${hito.estado_operativo === 'disponible' ? 'bg-success' : 
                                      hito.estado_operativo === 'en_restauracion' ? 'bg-warning text-dark' : 
                                      hito.estado_operativo === 'clausurado_temporalmente' ? 'bg-danger' : 'bg-secondary'}">
                        ${hito.estado_operativo.replace('_', ' ')}
                    </span>
                    <span class="badge ${hito.libre_acceso ? 'bg-info text-dark ms-1' : 'bg-primary ms-1'}">
                        ${hito.libre_acceso ? 'Libre Acceso' : 'Con Horarios'}
                    </span>
                    <br><br>
                    <small>Coordenadas: ${lat.toFixed(6)}, ${lng.toFixed(6)}</small>
                    <br>
                    <small>Elevación: ${hito.elevacion} m</small>
                    ${hito.categorias && hito.categorias.length > 0 ? 
                        '<br><small>Categorías: ' + hito.categorias.map(c => escapeHtml(c)).join(', ') + '</small>' : ''}
                </div>
            `;
            
            marcador.bindPopup(popupContent);
            marcadoresLayer.addLayer(marcador);
            bounds.push([lat, lng]);
        });
        
        // Ajustar vista del mapa para mostrar todos los marcadores
        if (bounds.length > 0) {
            mapaHitos.fitBounds(bounds, { padding: [50, 50], maxZoom: 10 });
        }
        
        // Actualizar contador en el mapa
        $('#map-count').text(bounds.length + ' hitos en mapa');
    }
    
    // Inicializar mapa
    inicializarMapa();
    
    // ============================================================
    // INICIALIZAR DATATABLES
    // ============================================================
    const tabla = $('#tabla-hitos').DataTable({
        processing: true,
        serverSide: true,
        responsive: true,
        ajax: {
            url: '/api/hitos',
            type: 'GET',
            data: function(d) {
                // Mapear parámetros de DataTables a API
                d.search = d.search.value;
                d.page = Math.floor(d.start / d.length) + 1;
                d.page_size = d.length;
                
                // Ordenamiento
                if (d.order && d.order.length > 0) {
                    const orderCol = d.order[0].column;
                    const columns = ['nombre_hito', 'nombre_parroquia', 'nombre_municipio', 'nombre_estado',
                                    'estado_operativo', 'libre_acceso', 'activo', 'latitud', 'longitud', 'elevacion'];
                    d.order_by = columns[orderCol] || 'nombre_hito';
                    d.order_dir = d.order[0].dir;
                }
                
                // Filtros personalizados
                const estado = $('#filter-estado').val();
                if (estado) d.estado = estado;
                
                const municipio = $('#filter-municipio').val();
                if (municipio) d.municipio = municipio;
                
                const parroquia = $('#filter-parroquia').val();
                if (parroquia) d.parroquia = parroquia;
                
                const estadoOperativo = $('#filter-estado-operativo').val();
                if (estadoOperativo) d.estado_operativo = estadoOperativo;
                
                const libreAcceso = $('#filter-libre-acceso').val();
                if (libreAcceso && libreAcceso !== '') {
                    d.libre_acceso = libreAcceso === 'true';
                }
            },
            dataSrc: function(json) {
                // Actualizar contador
                $('#total-count').text(json.recordsTotal + ' hitos');
                
                // Actualizar marcadores en el mapa
                actualizarMarcadores(json.data);
                
                // Actualizar filtros de delimitación (solo en primera carga)
                if (!window.filtrosCargados) {
                    cargarFiltrosDelimitacion();
                    window.filtrosCargados = true;
                }
                
                return json.data;
            },
            error: function(xhr, error, thrown) {
                console.error('Error cargando hitos:', error, thrown);
                mostrarAlerta('Error al cargar los hitos: ' + xhr.responseText, 'danger');
            }
        },
        columns: [
            { 
                data: 'nombre_hito',
                render: function(data, type, row) {
                    return '<strong>' + escapeHtml(data) + '</strong>';
                }
            },
            { 
                data: null,
                render: function(data, type, row) {
                    return escapeHtml(row.nombre_parroquia + ', ' + row.nombre_municipio + ', ' + row.nombre_estado);
                }
            },
            { 
                data: 'estado_operativo',
                render: function(data, type, row) {
                    const badges = {
                        'disponible': 'bg-success',
                        'en_restauracion': 'bg-warning text-dark',
                        'clausurado_temporalmente': 'bg-danger',
                        'cerrado_permanentemente': 'bg-secondary'
                    };
                    const badgeClass = badges[data] || 'bg-secondary';
                    const label = data.replace('_', ' ').replace(/\b\w/g, l => l.toUpperCase());
                    return '<span class="badge ' + badgeClass + '">' + label + '</span>';
                }
            },
            { 
                data: 'libre_acceso',
                render: function(data, type, row) {
                    if (data) {
                        return '<span class="badge bg-info text-dark"><i class="fas fa-unlock me-1"></i>Libre Acceso</span>';
                    } else {
                        return '<span class="badge bg-primary"><i class="fas fa-clock me-1"></i>Con Horarios</span>';
                    }
                }
            },
            { 
                data: 'estado_conservacion',
                render: function(data, type, row) {
                    const badges = {
                        'excelente': 'bg-success',
                        'bueno': 'bg-info text-dark',
                        'regular': 'bg-warning text-dark',
                        'deficiente': 'bg-danger',
                        'critico': 'bg-dark'
                    };
                    const badgeClass = badges[data] || 'bg-secondary';
                    const label = data.charAt(0).toUpperCase() + data.slice(1);
                    return '<span class="badge ' + badgeClass + '">' + label + '</span>';
                }
            },
            { 
                data: null,
                render: function(data, type, row) {
                    return '<small>' + parseFloat(row.latitud).toFixed(6) + ', ' + parseFloat(row.longitud).toFixed(6) + '</small>';
                }
            },
            { 
                data: 'categorias',
                render: function(data, type, row) {
                    if (!data || data.length === 0) {
                        return '<span class="text-muted">Sin categorías</span>';
                    }
                    return data.map(cat => '<span class="badge bg-light text-dark me-1">' + escapeHtml(cat) + '</span>').join(' ');
                }
            },
            { 
                data: null,
                orderable: false,
                searchable: false,
                className: 'text-center',
                render: function(data, type, row) {
                    const pk = row.nombre_hito + '/' + row.nombre_parroquia + '/' + row.nombre_municipio + '/' + row.nombre_estado;
                    return `
                        <div class="btn-group btn-group-sm">
                            <button type="button" class="btn btn-outline-primary btn-ver" data-pk="${escapeHtml(pk)}" title="Ver detalles">
                                <i class="fas fa-eye"></i>
                            </button>
                            <button type="button" class="btn btn-outline-secondary btn-editar" data-pk="${escapeHtml(pk)}" title="Editar">
                                <i class="fas fa-edit"></i>
                            </button>
                            <button type="button" class="btn btn-outline-danger btn-desactivar" data-pk="${escapeHtml(pk)}" data-nombre="${escapeHtml(row.nombre_hito)}" title="Desactivar">
                                <i class="fas fa-trash"></i>
                            </button>
                        </div>
                    `;
                }
            }
        ],
        language: {
            url: 'https://cdn.datatables.net/plug-ins/1.13.8/i18n/es-ES.json',
            searchPlaceholder: "Buscar por nombre o descripción...",
            loadingRecords: "Cargando...",
            zeroRecords: "No se encontraron hitos",
            emptyTable: "No hay hitos disponibles",
            info: "Mostrando _START_ a _END_ de _TOTAL_ hitos",
            infoEmpty: "Mostrando 0 a 0 de 0 hitos",
            infoFiltered: "(filtrado de _MAX_ hitos totales)",
            paginate: {
                first: "Primero",
                last: "Último",
                next: "Siguiente",
                previous: "Anterior"
            }
        },
        dom: "<'row'<'col-sm-12 col-md-6'l><'col-sm-12 col-md-6'f>>" +
             "<'row'<'col-sm-12'tr>>" +
             "<'row'<'col-sm-12 col-md-5'i><'col-sm-12 col-md-7'p>>" +
             "<'row'<'col-sm-12'B>>",
        buttons: [
            { extend: 'copy', text: '<i class="fas fa-copy me-1"></i>Copiar', className: 'btn btn-sm btn-outline-secondary' },
            { extend: 'csv', text: '<i class="fas fa-file-csv me-1"></i>CSV', className: 'btn btn-sm btn-outline-secondary' },
            { extend: 'excel', text: '<i class="fas fa-file-excel me-1"></i>Excel', className: 'btn btn-sm btn-outline-secondary' },
            { extend: 'pdf', text: '<i class="fas fa-file-pdf me-1"></i>PDF', className: 'btn btn-sm btn-outline-secondary' },
            { extend: 'print', text: '<i class="fas fa-print me-1"></i>Imprimir', className: 'btn btn-sm btn-outline-secondary' }
        ],
        drawCallback: function() {
            // Re-enlazar eventos después de cada redibujado
            enlazarEventosBotones();
            // Asegurar que el mapa se redibuje correctamente
            if (mapaHitos) {
                setTimeout(() => mapaHitos.invalidateSize(), 50);
            }
        }
    });
    
    // ============================================================
    // FILTROS DE DELIMITACIÓN
    // ============================================================
    function cargarFiltrosDelimitacion() {
        $.get('/api/estados', function(data) {
            const $select = $('#filter-estado');
            $select.empty().append('<option value="">Todos</option>');
            data.forEach(e => $select.append('<option value="' + escapeHtml(e.nombre_estado) + '">' + escapeHtml(e.nombre_estado) + '</option>'));
        }).fail(function() {
            console.warn('No se pudieron cargar los estados');
        });
    }
    
    // Cargar municipios al cambiar estado
    $('#filter-estado').on('change', function() {
        const estado = $(this).val();
        const $municipio = $('#filter-municipio');
        const $parroquia = $('#filter-parroquia');
        
        $municipio.empty().append('<option value="">Todos</option>').prop('disabled', !estado);
        $parroquia.empty().append('<option value="">Todas</option>').prop('disabled', true);
        
        if (estado) {
            $.get('/api/municipios', { estado: estado }, function(data) {
                data.forEach(m => $municipio.append('<option value="' + escapeHtml(m.nombre_municipio) + '">' + escapeHtml(m.nombre_municipio) + '</option>'));
            });
        }
        tabla.ajax.reload();
    });
    
    // Cargar parroquias al cambiar municipio
    $('#filter-municipio').on('change', function() {
        const estado = $('#filter-estado').val();
        const municipio = $(this).val();
        const $parroquia = $('#filter-parroquia');
        
        $parroquia.empty().append('<option value="">Todas</option>').prop('disabled', !municipio);
        
        if (municipio && estado) {
            $.get('/api/parroquias', { estado: estado, municipio: municipio }, function(data) {
                data.forEach(p => $parroquia.append('<option value="' + escapeHtml(p.nombre_parroquia) + '">' + escapeHtml(p.nombre_parroquia) + '</option>'));
            });
        }
        tabla.ajax.reload();
    });
    
    // Filtros que recargan la tabla
    $('#filter-parroquia, #filter-estado-operativo, #filter-libre-acceso').on('change', function() {
        tabla.ajax.reload();
    });
    
    // Limpiar filtros
    $('#btn-limpiar-filtros').on('click', function() {
        $('#filter-estado, #filter-municipio, #filter-parroquia, #filter-estado-operativo, #filter-libre-acceso').val('');
        $('#filter-municipio, #filter-parroquia').prop('disabled', true).empty().append('<option value="">Todos</option>');
        tabla.ajax.reload();
    });
    
    // ============================================================
    // EVENTOS DE BOTONES DE ACCIÓN
    // ============================================================
    function enlazarEventosBotones() {
        // Ver detalles
        $('.btn-ver').off('click').on('click', function() {
            const pk = $(this).data('pk');
            verDetalles(pk);
        });
    
        // Editar
        $('.btn-editar').off('click').on('click', function() {
            const pk = $(this).data('pk');
            window.location.href = '/hitos/editar/' + pk;
        });
    
        // Desactivar
        $('.btn-desactivar').off('click').on('click', function() {
            const pk = $(this).data('pk');
            const nombre = $(this).data('nombre');
            confirmarDesactivar(pk, nombre);
        });
    }
    
    // Ver detalles en modal
    function verDetalles(pk) {
        const parts = pk.split('/');
        const url = '/api/hitos/' + parts.join('/');
        
        $('#modal-detalles-content').html('<div class="text-center py-4"><div class="spinner-border"></div><p>Cargando...</p></div>');
        $('#modalDetalles').modal('show');
        
        $.get(url, function(hito) {
            let html = `
                <div class="row">
                    <div class="col-md-6">
                        <h6>${escapeHtml(hito.nombre_hito)}</h6>
                        <p class="text-muted">${escapeHtml(hito.nombre_parroquia)}, ${escapeHtml(hito.nombre_municipio)}, ${escapeHtml(hito.nombre_estado)}</p>
                    </div>
                    <div class="col-md-6 text-md-end">
                        <span class="badge ${hito.activo ? 'bg-success' : 'bg-secondary'}">${hito.activo ? 'Activo' : 'Inactivo'}</span>
                    </div>
                </div>
                <hr>
                <dl class="row">
                    <dt class="col-sm-4">Descripción</dt>
                    <dd class="col-sm-8">${escapeHtml(hito.descripcion || 'Sin descripción')}</dd>
                    
                    <dt class="col-sm-4">Estado Operativo</dt>
                    <dd class="col-sm-8"><span class="badge bg-secondary">${hito.estado_operativo.replace('_', ' ')}</span></dd>
                    
                    <dt class="col-sm-4">Acceso</dt>
                    <dd class="col-sm-8">${hito.libre_acceso ? '<span class="badge bg-info text-dark">Libre Acceso</span>' : '<span class="badge bg-primary">Con Horarios</span>'}</dd>
                    
                    <dt class="col-sm-4">Conservación</dt>
                    <dd class="col-sm-8"><span class="badge bg-secondary">${hito.estado_conservacion}</span></dd>
                    
                    <dt class="col-sm-4">Coordenadas</dt>
                    <dd class="col-sm-8">${parseFloat(hito.latitud).toFixed(6)}, ${parseFloat(hito.longitud).toFixed(6)} (Elev: ${hito.elevacion} m)</dd>
                    
                    <dt class="col-sm-4">Categorías</dt>
                    <dd class="col-sm-8">${hito.categorias.map(c => '<span class="badge bg-light text-dark me-1">' + escapeHtml(c) + '</span>').join(' ') || 'Ninguna'}</dd>
                </dl>
            `;
            
            if (hito.horarios && hito.horarios.length > 0) {
                html += '<h6>Horarios de Visita</h6><ul class="list-group mb-3">';
                hito.horarios.forEach(h => {
                    html += `<li class="list-group-item">${h.dia_semana}: ${h.hora_apertura} - ${h.hora_cierre}</li>`;
                });
                html += '</ul>';
            }
            
            if (hito.anclajes_ra && hito.anclajes_ra.length > 0) {
                html += '<h6>Puntos de Anclaje AR</h6><ul class="list-group">';
                hito.anclajes_ra.forEach(a => {
                    html += `<li class="list-group-item">#${a.nro_anclaje}: ${a.id_recurso_3d} (Radio: ${a.radio_activacion_m}m, Escala: ${a.escala})</li>`;
                });
                html += '</ul>';
            }
            
            $('#modal-detalles-content').html(html);
        }).fail(function(xhr) {
            $('#modal-detalles-content').html('<div class="alert alert-danger">Error al cargar detalles: ' + xhr.responseText + '</div>');
        });
    }
    
    // Confirmar desactivación
    let pkDesactivar = null;
    function confirmarDesactivar(pk, nombre) {
        pkDesactivar = pk;
        $('#modal-hito-nombre').text(nombre);
        $('#modalConfirmarDesactivar').modal('show');
    }
    
    $('#btn-confirmar-desactivar').on('click', function() {
        if (!pkDesactivar) return;
        
        const $btn = $(this);
        $btn.prop('disabled', true).html('<span class="spinner-border spinner-border-sm me-1"></span>Desactivando...');
        
        $.ajax({
            url: '/api/hitos/' + pkDesactivar,
            type: 'DELETE',
            success: function() {
                $('#modalConfirmarDesactivar').modal('hide');
                tabla.ajax.reload();
                mostrarAlerta('Hito desactivado correctamente', 'success');
            },
            error: function(xhr) {
                mostrarAlerta('Error al desactivar: ' + xhr.responseText, 'danger');
            },
            complete: function() {
                $btn.prop('disabled', false).html('<i class="fas fa-trash me-1"></i>Desactivar');
                pkDesactivar = null;
            }
        });
    });
    
    // Función utilitaria para escapar HTML
    function escapeHtml(text) {
        if (text === null || text === undefined) return '';
        const map = {
            '&': '&amp;',
            '<': '&lt;',
            '>': '&gt;',
            '"': '&quot;',
            "'": '&#039;'
        };
        return text.toString().replace(/[&<>"']/g, m => map[m]);
    }
    
    // Mostrar alerta toast
    function mostrarAlerta(mensaje, tipo) {
        const alertHtml = `
            <div class="toast align-items-center text-white bg-${tipo} border-0" role="alert" aria-live="assertive" aria-atomic="true">
                <div class="d-flex">
                    <div class="toast-body">${escapeHtml(mensaje)}</div>
                    <button type="button" class="btn-close btn-close-white me-2 m-auto" data-bs-dismiss="toast"></button>
                </div>
            </div>
        `;
        let $container = $('#toast-container');
        if (!$container.length) {
            $container = $('<div id="toast-container" class="toast-container position-fixed bottom-0 end-0 p-3"></div>');
            $('body').append($container);
        }
        const $toast = $(alertHtml);
        $container.append($toast);
        const toast = new bootstrap.Toast($toast[0], { delay: 3000 });
        toast.show();
        $toast.on('hidden.bs.toast', function() { $(this).remove(); });
    }
});
