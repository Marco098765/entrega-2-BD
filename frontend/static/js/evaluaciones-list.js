// frontend/static/js/evaluaciones-list.js
// Lógica para la tabla de evaluaciones con DataTables

$(document).ready(function() {
    // Inicializar DataTables
    const tabla = $('#tabla-evaluaciones').DataTable({
        processing: true,
        serverSide: true,
        responsive: true,
        ajax: {
            url: '/api/evaluaciones',
            type: 'GET',
            data: function(d) {
                // Mapear parámetros de DataTables a API
                d.search = d.search.value;
                d.pagina = Math.floor(d.start / d.length) + 1;
                d.tamanio = d.length;

                // Ordenamiento
                if (d.order && d.order.length > 0) {
                    const orderCol = d.order[0].column;
                    const columns = ['codigo_resena', 'calificacion', 'indice_seguridad', 'visitante_tipo_documento', 'hito_nombre', 'fecha_emision', 'verificado'];
                    d.order_by = columns[orderCol] || 'fecha_emision';
                    d.order_dir = d.order[0].dir;
                }

                // Filtros personalizados
                const calificacion = $('#filter-calificacion').val();
                if (calificacion !== '') {
                    d.calificacion_minima = parseInt(calificacion);
                }
                const verificadoVal = $('#filter-verificado').val();
                if (verificadoVal !== '') {
                    d.verificado = verificadoVal === 'true';
                }
                const buscar = $('#filter-buscar').val();
                if (buscar) {
                    d.buscar = buscar;
                }
            },
            dataSrc: function(json) {
                // La API devuelve {total: X, evaluaciones: [...]}
                $('#total-count').text(json.total + ' evaluaciones');
                return json.evaluaciones;
            },
            error: function(xhr, error, thrown) {
                console.error('Error cargando evaluaciones:', error, thrown);
                mostrarAlerta('Error al cargar las evaluaciones: ' + xhr.responseText, 'danger');
                // Ocultar spinner de procesamiento
                $('#tabla-evaluaciones_processing').hide();
            }
        },
        columns: [
            {
                data: 'codigo_resena',
                render: function(data, type, row) {
                    return '<code class="fw-bold">' + escapeHtml(data) + '</code>';
                }
            },
            {
                data: 'calificacion',
                render: function(data, type, row) {
                    let stars = '';
                    for (let i = 1; i <= 5; i++) {
                        stars += i <= data ? '<i class="fas fa-star text-warning"></i>' : '<i class="far fa-star text-warning"></i>';
                    }
                    return stars;
                }
            },
            {
                data: 'indice_seguridad',
                className: 'text-center',
                render: function(data, type, row) {
                    return '<span class="badge bg-info">' + data + '/10</span>';
                }
            },
            {
                data: null,
                render: function(data, type, row) {
                    return escapeHtml(row.visitante_tipo_documento + ' ' + row.visitante_numero_documento);
                }
            },
            {
                data: null,
                render: function(data, type, row) {
                    if (row.hito_nombre) {
                        return '<span class="badge bg-primary"><i class="fas fa-landmark me-1"></i>' + escapeHtml(row.hito_nombre) + '</span>';
                    } else if (row.ruta_nombre) {
                        return '<span class="badge bg-success"><i class="fas fa-route me-1"></i>' + escapeHtml(row.ruta_nombre) + '</span>';
                    }
                    return '<span class="text-muted">General</span>';
                }
            },
            {
                data: 'fecha_emision',
                render: function(data, type, row) {
                    if (!data) return '';
                    const fecha = new Date(data);
                    return fecha.toLocaleDateString('es-ES') + ' ' + fecha.toLocaleTimeString('es-ES', {hour: '2-digit', minute: '2-digit'});
                }
            },
            {
                data: 'verificado',
                className: 'text-center',
                render: function(data, type, row) {
                    return data
                        ? '<span class="badge bg-success"><i class="fas fa-check-circle me-1"></i>Verificado</span>'
                        : '<span class="badge bg-warning text-dark"><i class="fas fa-clock me-1"></i>Pendiente</span>';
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
                            <button type="button" class="btn btn-outline-primary btn-ver" data-codigo="${row.codigo_resena}" title="Ver detalles">
                                <i class="fas fa-eye"></i>
                            </button>
                            <button type="button" class="btn btn-outline-secondary btn-editar" data-codigo="${row.codigo_resena}" title="Editar">
                                <i class="fas fa-edit"></i>
                            </button>
                            <button type="button" class="btn btn-outline-danger btn-desactivar" data-codigo="${row.codigo_resena}" title="Desactivar">
                                <i class="fas fa-trash"></i>
                            </button>
                        </div>
                    `;
                }
            }
        ],
        language: {
            url: 'https://cdn.datatables.net/plug-ins/1.13.8/i18n/es-ES.json',
            searchPlaceholder: "Buscar por código, opinión, hito, ruta...",
            loadingRecords: "Cargando...",
            zeroRecords: "No se encontraron evaluaciones",
            emptyTable: "No hay evaluaciones disponibles",
            info: "Mostrando _START_ a _END_ de _TOTAL_ evaluaciones",
            infoEmpty: "Mostrando 0 a 0 de 0 evaluaciones",
            infoFiltered: "(filtrado de _MAX_ evaluaciones totales)",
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
    $('#filter-calificacion, #filter-verificado, #filter-buscar').on('change keyup', function() {
        // Debounce para búsqueda de texto
        if (this.id === 'filter-buscar') {
            clearTimeout(window.buscarTimeout);
            window.buscarTimeout = setTimeout(function() {
                tabla.ajax.reload();
            }, 300);
        } else {
            tabla.ajax.reload();
        }
    });

    // Limpiar filtros
    $('#btn-limpiar-filtros').on('click', function() {
        $('#filter-calificacion, #filter-verificado, #filter-buscar').val('');
        tabla.ajax.reload();
    });

    // Enlazar eventos de botones de acción
    function enlazarEventosBotones() {
        // Ver detalles
        $('.btn-ver').off('click').on('click', function() {
            const codigo = $(this).data('codigo');
            verDetalles(codigo);
        });

        // Editar
        $('.btn-editar').off('click').on('click', function() {
            const codigo = $(this).data('codigo');
            window.location.href = '/evaluaciones/editar/' + codigo;
        });

        // Desactivar
        $('.btn-desactivar').off('click').on('click', function() {
            const codigo = $(this).data('codigo');
            confirmarDesactivar(codigo);
        });
    }

    // Ver detalles en modal
    function verDetalles(codigo) {
        const url = '/api/evaluaciones/' + codigo;

        $('#modal-detalles-content').html('<div class="text-center py-4"><div class="spinner-border"></div><p>Cargando...</p></div>');
        $('#modalDetalles').modal('show');

        $.get(url, function(eval) {
            let html = `
                <div class="row mb-3">
                    <div class="col-md-6">
                        <h6>${escapeHtml(eval.codigo_resena)}</h6>
                        <p class="text-muted">${eval.visitante_tipo_documento} ${eval.visitante_numero_documento}</p>
                    </div>
                    <div class="col-md-6 text-md-end">
                        <span class="badge ${eval.activo ? 'bg-success' : 'bg-secondary'}">${eval.activo ? 'Activa' : 'Inactiva'}</span>
                        <span class="badge ${eval.verificado ? 'bg-success' : 'bg-warning text-dark'}">${eval.verificado ? 'Verificada' : 'Pendiente'}</span>
                    </div>
                </div>
                <hr>
                <dl class="row">
                    <dt class="col-sm-4">Calificación</dt>
                    <dd class="col-sm-8">${'★'.repeat(eval.calificacion)}${'☆'.repeat(5 - eval.calificacion)} (${eval.calificacion}/5)</dd>

                    <dt class="col-sm-4">Índice de Seguridad</dt>
                    <dd class="col-sm-8"><span class="badge bg-info">${eval.indice_seguridad}/10</span></dd>

                    <dt class="col-sm-4">Visitante</dt>
                    <dd class="col-sm-8">${escapeHtml(eval.visitante_tipo_documento + ' ' + eval.visitante_numero_documento)}</dd>

                    <dt class="col-sm-4">Hito/Ruta</dt>
                    <dd class="col-sm-8">
                        ${eval.hito_nombre ? '<span class="badge bg-primary"><i class="fas fa-landmark me-1"></i>' + escapeHtml(eval.hito_nombre) + '</span>' : ''}
                        ${eval.ruta_nombre ? '<span class="badge bg-success"><i class="fas fa-route me-1"></i>' + escapeHtml(eval.ruta_nombre) + '</span>' : ''}
                        ${!eval.hito_nombre && !eval.ruta_nombre ? '<span class="text-muted">General</span>' : ''}
                    </dd>

                    <dt class="col-sm-4">Fecha de Emisión</dt>
                    <dd class="col-sm-8">${eval.fecha_emision ? new Date(eval.fecha_emision).toLocaleString('es-ES') : 'N/A'}</dd>

                    <dt class="col-sm-4">Opinión</dt>
                    <dd class="col-sm-8">${eval.opinion_textual ? escapeHtml(eval.opinion_textual) : '<span class="text-muted">Sin opinión</span>'}</dd>
                </dl>
            `;

            $('#modal-detalles-content').html(html);
        }).fail(function(xhr) {
            $('#modal-detalles-content').html('<div class="alert alert-danger">Error al cargar detalles: ' + xhr.responseText + '</div>');
        });
    }

    // Confirmar desactivación
    let codigoDesactivar = null;
    function confirmarDesactivar(codigo) {
        codigoDesactivar = codigo;
        // Asegurar que existe el modal
        if (!$('#modalConfirmarDesactivar').length) {
            $('body').append(`
                <div class="modal fade" id="modalConfirmarDesactivar" tabindex="-1" aria-hidden="true">
                    <div class="modal-dialog">
                        <div class="modal-content">
                            <div class="modal-header bg-danger text-white">
                                <h5 class="modal-title"><i class="fas fa-exclamation-triangle me-1"></i>Confirmar Desactivación</h5>
                                <button type="button" class="btn-close btn-close-white" data-bs-dismiss="modal"></button>
                            </div>
                            <div class="modal-body">
                                <p>¿Está seguro de desactivar la evaluación <strong id="modal-eval-codigo"></strong>?</p>
                                <p class="text-muted small">Esta acción marcará la evaluación como inactiva (borrado lógico). No se eliminará físicamente para preservar el historial.</p>
                            </div>
                            <div class="modal-footer">
                                <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Cancelar</button>
                                <button type="button" class="btn btn-danger" id="btn-confirmar-desactivar-eval">
                                    <i class="fas fa-trash me-1"></i>Desactivar
                                </button>
                            </div>
                        </div>
                    </div>
                </div>
            `);
        }
        $('#modal-eval-codigo').text(codigo);
        $('#modalConfirmarDesactivar').modal('show');
    }

    $('#btn-confirmar-desactivar-eval').off('click').on('click', function() {
        if (!codigoDesactivar) return;

        const $btn = $(this);
        $btn.prop('disabled', true).html('<span class="spinner-border spinner-border-sm me-1"></span>Desactivando...');

        $.ajax({
            url: '/api/evaluaciones/' + codigoDesactivar,
            type: 'DELETE',
            success: function() {
                $('#modalConfirmarDesactivar').modal('hide');
                tabla.ajax.reload();
                mostrarAlerta('Evaluación desactivada correctamente', 'success');
            },
            error: function(xhr) {
                mostrarAlerta('Error al desactivar: ' + xhr.responseText, 'danger');
            },
            complete: function() {
                $btn.prop('disabled', false).html('<i class="fas fa-trash me-1"></i>Desactivar');
                codigoDesactivar = null;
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