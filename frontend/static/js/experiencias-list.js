// frontend/static/js/experiencias-list.js
// Lógica para la tabla de experiencias promocionales con DataTables

$(document).ready(function() {
    // Inicializar DataTables
    const tabla = $('#tabla-experiencias').DataTable({
        processing: true,
        serverSide: true,
        responsive: true,
        ajax: {
            url: '/api/experiencias',
            type: 'GET',
            data: function(d) {
                // Mapear parámetros de DataTables a API
                d.search = d.search.value;
                d.page = Math.floor(d.start / d.length) + 1;
                d.page_size = d.length;
                
                // Ordenamiento
                if (d.order && d.order.length > 0) {
                    const orderCol = d.order[0].column;
                    const columns = ['titulo', 'fecha_activacion', 'fecha_vencimiento', 'precio_total',
                                    'cupo_maximo', 'porcentaje_descuento', 'codigo_promocional',
                                    'rif_comercio', 'nombre_ruta', 'nombre_municipio', 'nombre_estado'];
                    d.order_by = columns[orderCol] || 'titulo';
                    d.order_dir = d.order[0].dir;
                }
                
                // Filtros personalizados
                const estado = $('#filter-estado').val();
                if (estado) d.estado = estado;
                
                const municipio = $('#filter-municipio').val();
                if (municipio) d.municipio = municipio;
                
                const tipo = $('#filter-tipo').val();
                if (tipo) d.tipo = tipo;
            },
            dataSrc: function(json) {
                // Actualizar contador
                $('#total-count').text(json.recordsTotal + ' experiencias');
                
                // Actualizar filtros de delimitación (solo en primera carga)
                if (!window.filtrosCargados) {
                    cargarFiltrosDelimitacion();
                    window.filtrosCargados = true;
                }
                
                return json.data;
            },
            error: function(xhr, error, thrown) {
                console.error('Error cargando experiencias:', error, thrown);
                mostrarAlerta('Error al cargar las experiencias: ' + xhr.responseText, 'danger');
            }
        },
        columns: [
            { 
                data: 'titulo',
                render: function(data, type, row) {
                    return '<strong>' + escapeHtml(data) + '</strong>';
                }
            },
            { 
                data: 'fecha_activacion',
                render: function(data, type, row) {
                    if (!data) return '';
                    const fecha = new Date(data);
                    return fecha.toLocaleDateString('es-ES');
                }
            },
            { 
                data: 'fecha_vencimiento',
                render: function(data, type, row) {
                    if (!data) return '';
                    const fecha = new Date(data);
                    return fecha.toLocaleDateString('es-ES');
                }
            },
            { 
                data: 'precio_total',
                render: function(data, type, row) {
                    return '$' + parseFloat(data).toFixed(2);
                }
            },
            { 
                data: 'cupo_maximo',
                render: function(data, type, row) {
                    return '<span class="badge bg-secondary">' + data + '</span>';
                }
            },
            { 
                data: 'porcentaje_descuento',
                render: function(data, type, row) {
                    const pct = parseFloat(data);
                    const badgeClass = pct >= 20 ? 'bg-success' : (pct >= 10 ? 'bg-warning text-dark' : 'bg-info text-dark');
                    return '<span class="badge ' + badgeClass + '">' + pct.toFixed(2) + '%</span>';
                }
            },
            { 
                data: 'codigo_promocional',
                render: function(data, type, row) {
                    if (!data) return '<span class="text-muted">Sin código</span>';
                    return '<code>' + escapeHtml(data) + '</code>';
                }
            },
            { 
                data: null,
                render: function(data, type, row) {
                    if (row.rif_comercio) {
                        return '<span class="badge bg-primary"><i class="fas fa-store me-1"></i>Comercio</span><br><small class="text-muted">' + escapeHtml(row.rif_comercio) + '</small>';
                    } else if (row.nro_rtn_guia) {
                        return '<span class="badge bg-success"><i class="fas fa-user me-1"></i>Guía</span><br><small class="text-muted">RTN: ' + escapeHtml(row.nro_rtn_guia) + '</small>';
                    }
                    return '<span class="text-muted">Sin proveedor</span>';
                }
            },
            { 
                data: null,
                render: function(data, type, row) {
                    return escapeHtml(row.nombre_ruta + ', ' + row.nombre_municipio + ', ' + row.nombre_estado);
                }
            },
            { 
                data: null,
                orderable: false,
                searchable: false,
                className: 'text-center',
                render: function(data, type, row) {
                    const pk = row.titulo + '/' + row.fecha_activacion;
                    return `
                        <div class="btn-group btn-group-sm">
                            <button type="button" class="btn btn-outline-primary btn-ver" data-pk="${escapeHtml(pk)}" title="Ver detalles">
                                <i class="fas fa-eye"></i>
                            </button>
                            <button type="button" class="btn btn-outline-secondary btn-editar" data-pk="${escapeHtml(pk)}" title="Editar">
                                <i class="fas fa-edit"></i>
                            </button>
                            <button type="button" class="btn btn-outline-danger btn-eliminar" data-pk="${escapeHtml(pk)}" data-titulo="${escapeHtml(row.titulo)}" title="Eliminar">
                                <i class="fas fa-trash"></i>
                            </button>
                        </div>
                    `;
                }
            }
        ],
        language: {
            url: 'https://cdn.datatables.net/plug-ins/1.13.8/i18n/es-ES.json',
            searchPlaceholder: "Buscar por título o descripción...",
            loadingRecords: "Cargando...",
            zeroRecords: "No se encontraron experiencias",
            emptyTable: "No hay experiencias disponibles",
            info: "Mostrando _START_ a _END_ de _TOTAL_ experiencias",
            infoEmpty: "Mostrando 0 a 0 de 0 experiencias",
            infoFiltered: "(filtrado de _MAX_ experiencias totales)",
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
        }
    });

    // Cargar filtros de delimitación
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
        
        $municipio.empty().append('<option value="">Todos</option>').prop('disabled', !estado);
        
        if (estado) {
            $.get('/api/municipios', { estado: estado }, function(data) {
                data.forEach(m => $municipio.append('<option value="' + escapeHtml(m.nombre_municipio) + '">' + escapeHtml(m.nombre_municipio) + '</option>'));
            });
        }
        tabla.ajax.reload();
    });

    // Filtro de tipo (comercio/guía) que recarga la tabla
    $('#filter-tipo').on('change', function() {
        tabla.ajax.reload();
    });

    // Filtro de municipio que recarga la tabla
    $('#filter-municipio').on('change', function() {
        tabla.ajax.reload();
    });

    // Limpiar filtros
    $('#btn-limpiar-filtros').on('click', function() {
        $('#filter-estado, #filter-municipio, #filter-tipo').val('');
        $('#filter-municipio').prop('disabled', true).empty().append('<option value="">Todos</option>');
        tabla.ajax.reload();
    });

    // Enlazar eventos de botones de acción
    function enlazarEventosBotones() {
        // Ver detalles
        $('.btn-ver').off('click').on('click', function() {
            const pk = $(this).data('pk');
            verDetalles(pk);
        });

        // Editar
        $('.btn-editar').off('click').on('click', function() {
            const pk = $(this).data('pk');
            window.location.href = '/experiencias/editar/' + pk;
        });

        // Eliminar
        $('.btn-eliminar').off('click').on('click', function() {
            const pk = $(this).data('pk');
            const titulo = $(this).data('titulo');
            confirmarEliminar(pk, titulo);
        });
    }

    // Ver detalles en modal
    function verDetalles(pk) {
        const parts = pk.split('/');
        const url = '/api/experiencias/' + parts.join('/');
        
        $('#modal-detalles-content').html('<div class="text-center py-4"><div class="spinner-border"></div><p>Cargando...</p></div>');
        $('#modalDetalles').modal('show');
        
        $.get(url, function(exp) {
            const tipoProveedor = exp.rif_comercio ? 'Comercio (RIF: ' + escapeHtml(exp.rif_comercio) + ')' : 
                                 (exp.nro_rtn_guia ? 'Guía (RTN: ' + escapeHtml(exp.nro_rtn_guia) + ', Licencia: ' + escapeHtml(exp.codigo_licencia_guia) + ')' : 'Sin proveedor');
            
            let html = `
                <div class="row mb-3">
                    <div class="col-md-6">
                        <h6>${escapeHtml(exp.titulo)}</h6>
                        <p class="text-muted">${escapeHtml(exp.nombre_ruta)}, ${escapeHtml(exp.nombre_municipio)}, ${escapeHtml(exp.nombre_estado)}</p>
                    </div>
                    <div class="col-md-6 text-md-end">
                        <span class="badge bg-primary">${escapeHtml(exp.codigo_promocional || 'Sin código')}</span>
                    </div>
                </div>
                <hr>
                <dl class="row">
                    <dt class="col-sm-4">Descripción</dt>
                    <dd class="col-sm-8">${escapeHtml(exp.descripcion || 'Sin descripción')}</dd>
                    
                    <dt class="col-sm-4">Fecha Activación</dt>
                    <dd class="col-sm-8">${new Date(exp.fecha_activacion).toLocaleDateString('es-ES')}</dd>
                    
                    <dt class="col-sm-4">Fecha Vencimiento</dt>
                    <dd class="col-sm-8">${new Date(exp.fecha_vencimiento).toLocaleDateString('es-ES')}</dd>
                    
                    <dt class="col-sm-4">Precio Total</dt>
                    <dd class="col-sm-8">$${parseFloat(exp.precio_total).toFixed(2)}</dd>
                    
                    <dt class="col-sm-4">Cupo Máximo</dt>
                    <dd class="col-sm-8">${exp.cupo_maximo}</dd>
                    
                    <dt class="col-sm-4">% Descuento</dt>
                    <dd class="col-sm-8">${parseFloat(exp.porcentaje_descuento).toFixed(2)}%</dd>
                    
                    <dt class="col-sm-4">Proveedor</dt>
                    <dd class="col-sm-8">${tipoProveedor}</dd>
                    
                    <dt class="col-sm-4">Ruta</dt>
                    <dd class="col-sm-8">${escapeHtml(exp.nombre_ruta)}, ${escapeHtml(exp.nombre_municipio)}, ${escapeHtml(exp.nombre_estado)}</dd>
                </dl>
            `;
            
            $('#modal-detalles-content').html(html);
        }).fail(function(xhr) {
            $('#modal-detalles-content').html('<div class="alert alert-danger">Error al cargar detalles: ' + xhr.responseText + '</div>');
        });
    }

    // Confirmar eliminación
    let pkEliminar = null;
    function confirmarEliminar(pk, titulo) {
        pkEliminar = pk;
        $('#modal-experiencia-titulo').text(titulo);
        $('#modalConfirmarEliminar').modal('show');
    }

    $('#btn-confirmar-eliminar').on('click', function() {
        if (!pkEliminar) return;
        
        const $btn = $(this);
        $btn.prop('disabled', true).html('<span class="spinner-border spinner-border-sm me-1"></span>Eliminando...');
        
        // Parsear PK para enviar a la API
        const parts = pkEliminar.split('/');
        const titulo = parts[0];
        const fecha_activacion = parts[1];
        
        $.ajax({
            url: '/api/experiencias/' + titulo + '/' + fecha_activacion,
            type: 'DELETE',
            success: function() {
                $('#modalConfirmarEliminar').modal('hide');
                tabla.ajax.reload();
                mostrarAlerta('Experiencia eliminada correctamente', 'success');
            },
            error: function(xhr) {
                mostrarAlerta('Error al eliminar: ' + xhr.responseText, 'danger');
            },
            complete: function() {
                $btn.prop('disabled', false).html('<i class="fas fa-trash me-1"></i>Eliminar');
                pkEliminar = null;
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