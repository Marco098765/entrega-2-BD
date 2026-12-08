// frontend/static/js/paradas-list.js
// Lógica para la tabla de paradas con DataTables

$(document).ready(function() {
    // Inicializar DataTables
    const tabla = $('#tabla-paradas').DataTable({
        processing: true,
        serverSide: true,
        responsive: true,
        ajax: {
            url: '/api/paradas',
            type: 'GET',
            data: function(d) {
                // Mapear parámetros de DataTables a API
                d.search = d.search.value;
                d.page = Math.floor(d.start / d.length) + 1;
                d.page_size = d.length;
                
                // Ordenamiento
                if (d.order && d.order.length > 0) {
                    const orderCol = d.order[0].column;
                    const columns = ['codigo_oficial', 'nombre', 'modalidad', 'tarifa_basica', 'via_id',
                                     'estado_disponibilidad', 'nivel_accesibilidad', 'activo', 'latitud', 'longitud', 'elevacion'];
                    d.order_by = columns[orderCol] || 'nombre';
                    d.order_dir = d.order[0].dir;
                }
                
                // Filtros personalizados
                const modalidad = $('#filter-modalidad').val();
                if (modalidad) d.modalidad = modalidad;
                
                const estadoDisponibilidad = $('#filter-estado-operativo').val();
                if (estadoDisponibilidad) d.estado_disponibilidad = estadoDisponibilidad;
                
                const nivelAccesibilidad = $('#filter-accesible').val();
                if (nivelAccesibilidad) d.nivel_accesibilidad = nivelAccesibilidad;
            },
            dataSrc: function(json) {
                // Actualizar contador
                $('#total-count').text(json.recordsTotal + ' paradas');
                return json.data;
            },
            error: function(xhr, error, thrown) {
                console.error('Error cargando paradas:', error, thrown);
                mostrarAlerta('Error al cargar las paradas: ' + xhr.responseText, 'danger');
                // Ocultar spinner de procesamiento
                $('#tabla-paradas_processing').hide();
            }
        },
        columns: [
            { 
                data: 'codigo_oficial',
                render: function(data, type, row) {
                    return '<code class="fw-bold">' + escapeHtml(data) + '</code>';
                }
            },
            { 
                data: 'nombre',
                render: function(data, type, row) {
                    return '<strong>' + escapeHtml(data) + '</strong>';
                }
            },
            { 
                data: 'modalidad',
                render: function(data, type, row) {
                    const labels = {
                        'metro': 'Metro',
                        'autobus_urbano': 'Autobús Urbano',
                        'autobus_interurbano': 'Autobús Interurbano',
                        'embarcader': 'Embarcadero',
                        'teleferico': 'Teleférico'
                    };
                    return '<span class="badge bg-primary">' + (labels[data] || data) + '</span>';
                }
            },
            { 
                data: 'tarifa_basica',
                render: function(data, type, row) {
                    return 'Bs. ' + parseFloat(data).toFixed(2);
                }
            },
            { 
                data: null,
                render: function(data, type, row) {
                    return escapeHtml(row.via ? (row.via.nombre_via + ' (Tramo ' + row.via.nro_tramo + ')') : 'Sin vía');
                }
            },
            { 
                data: 'nivel_accesibilidad',
                className: 'text-center',
                render: function(data, type, row) {
                    const accesible = data === 'total' || data === 'parcial';
                    return accesible 
                        ? '<span class="badge bg-success"><i class="fas fa-wheelchair me-1"></i>Sí</span>'
                        : '<span class="badge bg-secondary"><i class="fas fa-times me-1"></i>No</span>';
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
                            <button type="button" class="btn btn-outline-primary btn-ver" data-id="${row.cod_terminal}" title="Ver detalles">
                                <i class="fas fa-eye"></i>
                            </button>
                            <button type="button" class="btn btn-outline-secondary btn-editar" data-id="${row.cod_terminal}" title="Editar">
                                <i class="fas fa-edit"></i>
                            </button>
                            <button type="button" class="btn btn-outline-danger btn-desactivar" data-id="${row.cod_terminal}" data-nombre="${escapeHtml(row.nombre)}" title="Desactivar">
                                <i class="fas fa-trash"></i>
                            </button>
                        </div>
                    `;
                }
            }
        ],
        language: {
            url: 'https://cdn.datatables.net/plug-ins/1.13.8/i18n/es-ES.json',
            searchPlaceholder: "Buscar por código o nombre...",
            loadingRecords: "Cargando...",
            zeroRecords: "No se encontraron paradas",
            emptyTable: "No hay paradas disponibles",
            info: "Mostrando _START_ a _END_ de _TOTAL_ paradas",
            infoEmpty: "Mostrando 0 a 0 de 0 paradas",
            infoFiltered: "(filtrado de _MAX_ paradas totales)",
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
    $('#filter-modalidad, #filter-estado-operativo, #filter-accesible').on('change', function() {
        tabla.ajax.reload();
    });
    
    // Limpiar filtros
    $('#btn-limpiar-filtros').on('click', function() {
        $('#filter-modalidad, #filter-estado-operativo, #filter-accesible').val('');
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
            window.location.href = '/paradas/editar/' + id;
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
        const url = '/api/paradas/' + id;
        
        $('#modal-detalles-content').html('<div class="text-center py-4"><div class="spinner-border"></div><p>Cargando...</p></div>');
        $('#modalDetalles').modal('show');
        
        $.get(url, function(parada) {
            let equipamientoHtml = 'Sin equipamiento';
            if (parada.equipamiento) {
                const eq = parada.equipamiento;
                const items = [];
                if (eq.tiene_techo) items.push('<i class="fas fa-umbrella-beach me-1 text-success"></i>Techo');
                if (eq.tiene_iluminacion) items.push('<i class="fas fa-lightbulb me-1 text-success"></i>Iluminación');
                if (eq.tiene_taquilla) items.push('<i class="fas fa-ticket-alt me-1 text-success"></i>Taquilla');
                if (eq.tiene_vigilancia) items.push('<i class="fas fa-shield-alt me-1 text-success"></i>Vigilancia');
                if (eq.tiene_estacionamiento) items.push('<i class="fas fa-parking me-1 text-success"></i>Estacionamiento');
                if (eq.tiene_resguardo_bicicletas) items.push('<i class="fas fa-bicycle me-1 text-success"></i>Bicicletero');
                equipamientoHtml = items.length > 0 ? items.join('<br>') : 'Sin equipamiento';
            }
            
            let html = `
                <div class="row">
                    <div class="col-md-6">
                        <h6>${escapeHtml(parada.nombre)}</h6>
                        <p class="text-muted"><code>${escapeHtml(parada.codigo_oficial)}</code></p>
                    </div>
                    <div class="col-md-6 text-md-end">
                        <span class="badge ${parada.activo ? 'bg-success' : 'bg-secondary'}">${parada.activo ? 'Activa' : 'Inactiva'}</span>
                    </div>
                </div>
                <hr>
                <dl class="row">
                    <dt class="col-sm-4">Modalidad</dt>
                    <dd class="col-sm-8"><span class="badge bg-primary">${escapeHtml(parada.modalidad)}</span></dd>
                    
                    <dt class="col-sm-4">Estado Operativo</dt>
                    <dd class="col-sm-8"><span class="badge bg-secondary">${escapeHtml(parada.estado_disponibilidad)}</span></dd>
                    
                    <dt class="col-sm-4">Tarifa Básica</dt>
                    <dd class="col-sm-8">Bs. ${parseFloat(parada.tarifa_basica).toFixed(2)}</dd>
                    
                    <dt class="col-sm-4">Frecuencia</dt>
                    <dd class="col-sm-8">${parada.frecuencia_paso_min} min</dd>
                    
                    <dt class="col-sm-4">Aforo Máximo</dt>
                    <dd class="col-sm-8">${parada.aforo_maximo} personas</dd>
                    
                    <dt class="col-sm-4">Accesibilidad</dt>
                    <dd class="col-sm-8">${parada.nivel_accesibilidad === 'total' || parada.nivel_accesibilidad === 'parcial' ? '<span class="badge bg-success">Sí</span>' : '<span class="badge bg-secondary">No</span>'}</dd>
                    
                    <dt class="col-sm-4">Coordenadas</dt>
                    <dd class="col-sm-8">${parseFloat(parada.latitud).toFixed(6)}, ${parseFloat(parada.longitud).toFixed(6)} (Elev: ${parada.elevacion} m)</dd>
                    
                    <dt class="col-sm-4">Horario</dt>
                    <dd class="col-sm-8">${parada.hora_apertura} - ${parada.hora_cierre}</dd>
                    
                    <dt class="col-sm-4">Vía Asociada</dt>
                    <dd class="col-sm-8">${parada.via ? escapeHtml(parada.via.nombre_via + ' (Tramo ' + parada.via.nro_tramo + ')') : 'N/A'}</dd>
                    
                    <dt class="col-sm-4">Equipamiento</dt>
                    <dd class="col-sm-8">${equipamientoHtml}</dd>
                </dl>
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
        $('#modal-parada-nombre').text(nombre);
        $('#modalConfirmarDesactivar').modal('show');
    }
    
    $('#btn-confirmar-desactivar').on('click', function() {
        if (!idDesactivar) return;
        
        const $btn = $(this);
        $btn.prop('disabled', true).html('<span class="spinner-border spinner-border-sm me-1"></span>Desactivando...');
        
        $.ajax({
            url: '/api/paradas/' + idDesactivar,
            type: 'DELETE',
            success: function() {
                $('#modalConfirmarDesactivar').modal('hide');
                tabla.ajax.reload();
                mostrarAlerta('Parada desactivada correctamente', 'success');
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