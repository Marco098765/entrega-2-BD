// frontend/static/js/rutas-list.js
// Lógica para la tabla de rutas con DataTables

$(document).ready(function() {
    // Inicializar DataTables
    const tabla = $('#tabla-rutas').DataTable({
        processing: true,
        serverSide: true,
        responsive: true,
        ajax: {
            url: '/api/rutas',
            type: 'GET',
            data: function(d) {
                // Mapear parámetros de DataTables a API
                d.search = d.search.value;
                d.page = Math.floor(d.start / d.length) + 1;
                d.page_size = d.length;
                
                // Ordenamiento
                if (d.order && d.order.length > 0) {
                    const orderCol = d.order[0].column;
                    const columns = ['nombre', 'tipo', 'duracion_min', 'nivel_dificultad', 'activo'];
                    d.order_by = columns[orderCol] || 'nombre';
                    d.order_dir = d.order[0].dir;
                }
                
                // Filtros personalizados
                const tipo = $('#filter-tipo').val();
                if (tipo) d.tipo = tipo;
                
                const nivel = $('#filter-nivel').val();
                if (nivel) d.nivel_dificultad = nivel;
                
                const activoVal = $('#filter-activo').val();
                if (activoVal !== '') {
                    d.activo = activoVal === 'true';
                }
            },
            dataSrc: function(json) {
                // Actualizar contador
                $('#total-count').text(json.recordsTotal + ' rutas');
                return json.data;
            },
            error: function(xhr, error, thrown) {
                console.error('Error cargando rutas:', error, thrown);
                mostrarAlerta('Error al cargar las rutas: ' + xhr.responseText, 'danger');
                // Ocultar spinner de procesamiento si existe
                $('#tabla-rutas_processing').hide();
            }
        },
        columns: [
            { 
                data: 'nombre',
                render: function(data, type, row) {
                    return '<strong>' + escapeHtml(data) + '</strong>';
                }
            },
            { 
                data: 'tipo',
                render: function(data, type, row) {
                    const labels = {
                        'fija': 'Fija',
                        'dinamica': 'Dinámica'
                    };
                    return '<span class="badge bg-primary">' + (labels[data] || data) + '</span>';
                }
            },
            { 
                data: 'duracion_min',
                className: 'text-center',
                render: function(data, type, row) {
                    return data + ' min';
                }
            },
            { 
                data: 'nivel_dificultad',
                render: function(data, type, row) {
                    const badges = {
                        'baja': 'bg-success',
                        'media': 'bg-warning text-dark',
                        'alta': 'bg-danger'
                    };
                    const badgeClass = badges[data] || 'bg-secondary';
                    return '<span class="badge ' + badgeClass + '">' + data.charAt(0).toUpperCase() + data.slice(1) + '</span>';
                }
            },
            { 
                data: 'pasos_count',
                className: 'text-center',
                render: function(data, type, row) {
                    return '<span class="badge bg-info">' + data + ' pasos</span>';
                }
            },
            { 
                data: 'activo',
                className: 'text-center',
                render: function(data, type, row) {
                    return data 
                        ? '<span class="badge bg-success"><i class="fas fa-check-circle me-1"></i>Activa</span>'
                        : '<span class="badge bg-secondary"><i class="fas fa-times-circle me-1"></i>Inactiva</span>';
                }
            },
            { 
                data: null,
                orderable: false,
                searchable: false,
                className: 'text-center',
                render: function(data, type, row) {
                    return `
                        <div class="btn-group btn-group-sm">
                            <button type="button" class="btn btn-outline-primary btn-ver" data-id="${row.id}" title="Ver detalles">
                                <i class="fas fa-eye"></i>
                            </button>
                            <button type="button" class="btn btn-outline-secondary btn-editar" data-id="${row.id}" title="Editar">
                                <i class="fas fa-edit"></i>
                            </button>
                            <button type="button" class="btn btn-outline-danger btn-desactivar" data-id="${row.id}" data-nombre="${escapeHtml(row.nombre)}" title="Desactivar">
                                <i class="fas fa-trash"></i>
                            </button>
                        </div>
                    `;
                }
            }
        ],
        language: {
            url: 'https://cdn.datatables.net/plug-ins/1.13.8/i18n/es-ES.json',
            searchPlaceholder: "Buscar por nombre...",
            loadingRecords: "Cargando...",
            zeroRecords: "No se encontraron rutas",
            emptyTable: "No hay rutas disponibles",
            info: "Mostrando _START_ a _END_ de _TOTAL_ rutas",
            infoEmpty: "Mostrando 0 a 0 de 0 rutas",
            infoFiltered: "(filtrado de _MAX_ rutas totales)",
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
    
    // Filtros que recargan la tabla
    $('#filter-tipo, #filter-nivel, #filter-activo').on('change', function() {
        tabla.ajax.reload();
    });
    
    // Limpiar filtros
    $('#btn-limpiar-filtros').on('click', function() {
        $('#filter-tipo, #filter-nivel, #filter-activo').val('');
        tabla.ajax.reload();
    });
    
    // Enlazar eventos de botones de acción
    function enlazarEventosBotones() {
        // Ver detalles
        $('.btn-ver').off('click').on('click', function() {
            const id = $(this).data('id');
            verDetalles(id);
        });
    
        // Editar
        $('.btn-editar').off('click').on('click', function() {
            const id = $(this).data('id');
            window.location.href = '/rutas/editar/' + id;
        });
    
        // Desactivar
        $('.btn-desactivar').off('click').on('click', function() {
            const id = $(this).data('id');
            const nombre = $(this).data('nombre');
            confirmarDesactivar(id, nombre);
        });
    }
    
    // Ver detalles en modal
    function verDetalles(id) {
        const url = '/api/rutas/' + id;
        
        $('#modal-detalles-content').html('<div class="text-center py-4"><div class="spinner-border"></div><p>Cargando...</p></div>');
        $('#modalDetalles').modal('show');
        
        $.get(url, function(ruta) {
            let pasosHtml = '';
            if (ruta.pasos && ruta.pasos.length > 0) {
                pasosHtml = '<h6>Pasos de la Ruta</h6><ul class="list-group mb-3">';
                ruta.pasos.forEach(paso => {
                    pasosHtml += `<li class="list-group-item d-flex justify-content-between align-items-center">
                        ${escapeHtml(paso.nombre_hito)} 
                        <span class="badge bg-primary rounded-pill">Orden: ${paso.nro_orden}</span>
                    </li>`;
                });
                pasosHtml += '</ul>';
            }
            
            let guiasHtml = '';
            if (ruta.guias && ruta.guias.length > 0) {
                guiasHtml = '<h6>Guías Adscritos</h6><ul class="list-group mb-3">';
                ruta.guias.forEach(guia => {
                    guiasHtml += `<li class="list-group-item">${escapeHtml(guia.nombre_completo)} <small class="text-muted">(${guia.especialidad || 'Sin especialidad'})</small></li>`;
                });
                guiasHtml += '</ul>';
            }
            
            let html = `
                <div class="row">
                    <div class="col-md-6">
                        <h6>${escapeHtml(ruta.nombre)}</h6>
                        <p class="text-muted">ID: ${ruta.id}</p>
                    </div>
                    <div class="col-md-6 text-md-end">
                        <span class="badge ${ruta.activo ? 'bg-success' : 'bg-secondary'}">${ruta.activo ? 'Activa' : 'Inactiva'}</span>
                        <span class="badge bg-primary ms-1">${ruta.tipo === 'fija' ? 'Fija' : 'Dinámica'}</span>
                    </div>
                </div>
                <hr>
                <dl class="row">
                    <dt class="col-sm-4">Descripción</dt>
                    <dd class="col-sm-8">${escapeHtml(ruta.descripcion || 'Sin descripción')}</dd>
                    
                    <dt class="col-sm-4">Duración</dt>
                    <dd class="col-sm-8">${ruta.duracion_min} minutos</dd>
                    
                    <dt class="col-sm-4">Dificultad</dt>
                    <dd class="col-sm-8"><span class="badge bg-secondary">${ruta.nivel_dificultad}</span></dd>
                    
                    <dt class="col-sm-4">Número de Pasos</dt>
                    <dd class="col-sm-8">${ruta.pasos_count}</dd>
                </dl>
                ${pasosHtml}
                ${guiasHtml}
            `;
            
            $('#modal-detalles-content').html(html);
        }).fail(function(xhr) {
            $('#modal-detalles-content').html('<div class="alert alert-danger">Error al cargar detalles: ' + xhr.responseText + '</div>');
        });
    }
    
    // Confirmar desactivación
    let idDesactivar = null;
    function confirmarDesactivar(id, nombre) {
        idDesactivar = id;
        $('#modal-ruta-nombre').text(nombre);
        $('#modalConfirmarDesactivar').modal('show');
    }
    
    $('#btn-confirmar-desactivar').on('click', function() {
        if (!idDesactivar) return;
        
        const $btn = $(this);
        $btn.prop('disabled', true).html('<span class="spinner-border spinner-border-sm me-1"></span>Desactivando...');
        
        $.ajax({
            url: '/api/rutas/' + idDesactivar,
            type: 'DELETE',
            success: function() {
                $('#modalConfirmarDesactivar').modal('hide');
                tabla.ajax.reload();
                mostrarAlerta('Ruta desactivada correctamente', 'success');
            },
            error: function(xhr) {
                mostrarAlerta('Error al desactivar: ' + xhr.responseText, 'danger');
            },
            complete: function() {
                $btn.prop('disabled', false).html('<i class="fas fa-trash me-1"></i>Desactivar');
                idDesactivar = null;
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