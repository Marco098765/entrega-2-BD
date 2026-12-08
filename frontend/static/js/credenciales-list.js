// frontend/static/js/credenciales-list.js
// Lógica para la tabla de credenciales digitales con DataTables

$(document).ready(function() {
    // Inicializar DataTables
    const tabla = $('#tabla-credenciales').DataTable({
        processing: true,
        serverSide: true,
        responsive: true,
        ajax: {
            url: '/api/credenciales',
            type: 'GET',
            data: function(d) {
                // Mapear parámetros de DataTables a API
                d.search = d.search.value;
                d.page = Math.floor(d.start / d.length) + 1;
                d.page_size = d.length;
                
                // Ordenamiento
                if (d.order && d.order.length > 0) {
                    const orderCol = d.order[0].column;
                    const columns = ['codigo_verificacion', 'fecha_hora_programada', 'monto', 'beneficiarios',
                                    'estado', 'tipo', 'detalle', 'fecha_hora_canje'];
                    d.order_by = columns[orderCol] || 'fecha_hora_programada';
                    d.order_dir = d.order[0].dir;
                }
                
                // Filtros personalizados
                const estado = $('#filter-estado').val();
                if (estado) d.estado = estado;
                
                const tipo = $('#filter-tipo').val();
                if (tipo) d.tipo = tipo;
                
                const buscar = $('#filter-buscar').val();
                if (buscar) d.search = buscar;
            },
            dataSrc: function(json) {
                // Actualizar contador
                $('#total-count').text(json.recordsTotal + ' credenciales');
                return json.data;
            },
            error: function(xhr, error, thrown) {
                console.error('Error cargando credenciales:', error, thrown);
                mostrarAlerta('Error al cargar las credenciales: ' + xhr.responseText, 'danger');
            }
        },
        columns: [
            { 
                data: 'codigo_verificacion',
                render: function(data, type, row) {
                    return '<code class="fw-bold">' + escapeHtml(data) + '</code>';
                }
            },
            { 
                data: 'fecha_hora_programada',
                render: function(data, type, row) {
                    if (!data) return '-';
                    const fecha = new Date(data);
                    return fecha.toLocaleString('es-VE', { 
                        year: 'numeric', month: '2-digit', day: '2-digit',
                        hour: '2-digit', minute: '2-digit'
                    });
                }
            },
            { 
                data: 'monto',
                render: function(data, type, row) {
                    return '<span class="fw-bold">Bs. ' + parseFloat(data).toFixed(2) + '</span>';
                }
            },
            { 
                data: 'beneficiarios',
                render: function(data, type, row) {
                    return '<span class="badge bg-light text-dark">' + data + '</span>';
                }
            },
            { 
                data: 'estado',
                render: function(data, type, row) {
                    const badges = {
                        'emitido': 'bg-primary',
                        'canjeado': 'bg-success',
                        'cancelado': 'bg-danger',
                        'vencido': 'bg-warning text-dark'
                    };
                    const badgeClass = badges[data] || 'bg-secondary';
                    const label = data.charAt(0).toUpperCase() + data.slice(1);
                    return '<span class="badge ' + badgeClass + '">' + label + '</span>';
                }
            },
            { 
                data: null,
                render: function(data, type, row) {
                    // Determinar tipo
                    if (row.hito_id) {
                        return '<span class="badge bg-primary"><i class="fas fa-landmark me-1"></i>Hito</span>';
                    } else if (row.rif_comercio) {
                        return '<span class="badge bg-success"><i class="fas fa-store me-1"></i>Comercio</span>';
                    } else if (row.nro_rtn_guia) {
                        return '<span class="badge bg-info text-dark"><i class="fas fa-user-tie me-1"></i>Guía</span>';
                    }
                    return '<span class="badge bg-secondary">Desconocido</span>';
                }
            },
            { 
                data: null,
                render: function(data, type, row) {
                    if (row.hito_id) {
                        return escapeHtml(row.hito_id + ' (' + row.nombre_parroquia_hito + ', ' + row.nombre_municipio_hito + ')');
                    } else if (row.rif_comercio) {
                        return escapeHtml('RIF: ' + row.rif_comercio);
                    } else if (row.nro_rtn_guia) {
                        return escapeHtml('RTN: ' + row.nro_rtn_guia + ' / Lic: ' + row.codigo_licencia_guia);
                    }
                    return '-';
                }
            },
            { 
                data: 'fecha_hora_canje',
                render: function(data, type, row) {
                    if (!data) {
                        return '<span class="text-muted">-</span>';
                    }
                    const fecha = new Date(data);
                    return fecha.toLocaleString('es-VE', { 
                        year: 'numeric', month: '2-digit', day: '2-digit',
                        hour: '2-digit', minute: '2-digit', second: '2-digit'
                    });
                }
            },
            { 
                data: null,
                orderable: false,
                searchable: false,
                className: 'text-center',
                render: function(data, type, row) {
                    const canCanjear = row.estado === 'emitido' && row.activo;
                    return `
                        <div class="btn-group btn-group-sm">
                            <button type="button" class="btn btn-outline-primary btn-ver" data-id="${row.id}" title="Ver detalles">
                                <i class="fas fa-eye"></i>
                            </button>
                            <button type="button" class="btn btn-outline-secondary btn-editar" data-id="${row.id}" title="Editar">
                                <i class="fas fa-edit"></i>
                            </button>
                            ${canCanjear ? `
                            <button type="button" class="btn btn-outline-success btn-canjear" data-id="${row.id}" data-codigo="${escapeHtml(row.codigo_verificacion)}" title="Canjear">
                                <i class="fas fa-check"></i>
                            </button>
                            ` : ''}
                            <button type="button" class="btn btn-outline-danger btn-desactivar" data-id="${row.id}" data-codigo="${escapeHtml(row.codigo_verificacion)}" title="Desactivar">
                                <i class="fas fa-trash"></i>
                            </button>
                        </div>
                    `;
                }
            }
        ],
        language: {
            url: 'https://cdn.datatables.net/plug-ins/1.13.8/i18n/es-ES.json',
            searchPlaceholder: "Buscar por código...",
            loadingRecords: "Cargando...",
            zeroRecords: "No se encontraron credenciales",
            emptyTable: "No hay credenciales disponibles",
            info: "Mostrando _START_ a _END_ de _TOTAL_ credenciales",
            infoEmpty: "Mostrando 0 a 0 de 0 credenciales",
            infoFiltered: "(filtrado de _MAX_ credenciales totales)",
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
    $('#filter-estado, #filter-tipo').on('change', function() {
        tabla.ajax.reload();
    });
    
    $('#filter-buscar').on('keypress', function(e) {
        if (e.which === 13) {
            tabla.ajax.reload();
        }
    });

    // Limpiar filtros
    $('#btn-limpiar-filtros').on('click', function() {
        $('#filter-estado, #filter-tipo, #filter-buscar').val('');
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
            window.location.href = '/credenciales/editar/' + id;
        });

        // Canjear
        $('.btn-canjear').off('click').on('click', function() {
            const id = $(this).data('id');
            const codigo = $(this).data('codigo');
            confirmarCanjear(id, codigo);
        });

        // Desactivar
        $('.btn-desactivar').off('click').on('click', function() {
            const id = $(this).data('id');
            const codigo = $(this).data('codigo');
            confirmarDesactivar(id, codigo);
        });
    }

    // Ver detalles en modal
    function verDetalles(id) {
        const url = '/api/credenciales/' + id;
        
        $('#modal-detalles-content').html('<div class="text-center py-4"><div class="spinner-border"></div><p>Cargando...</p></div>');
        $('#modalDetalles').modal('show');
        
        $.get(url, function(credencial) {
            let tipoLabel = '';
            let tipoIcon = '';
            let detalle = '';
            
            if (credencial.hito_id) {
                tipoLabel = 'Hito Turístico';
                tipoIcon = 'fa-landmark text-primary';
                detalle = credencial.hito_id + ' (' + credencial.nombre_parroquia_hito + ', ' + credencial.nombre_municipio_hito + ', ' + credencial.nombre_estado_hito + ')';
            } else if (credencial.rif_comercio) {
                tipoLabel = 'Comercio';
                tipoIcon = 'fa-store text-success';
                detalle = 'RIF: ' + credencial.rif_comercio;
            } else if (credencial.nro_rtn_guia) {
                tipoLabel = 'Guía';
                tipoIcon = 'fa-user-tie text-info';
                detalle = 'RTN: ' + credencial.nro_rtn_guia + ' / Lic: ' + credencial.codigo_licencia_guia;
            }
            
            let html = `
                <div class="row">
                    <div class="col-md-6">
                        <h6><i class="fas fa-qrcode me-1"></i>${escapeHtml(credencial.codigo_verificacion)}</h6>
                        <p class="text-muted">${tipoLabel}</p>
                    </div>
                    <div class="col-md-6 text-md-end">
                        <span class="badge ${credencial.activo ? 'bg-success' : 'bg-secondary'}">${credencial.activo ? 'Activa' : 'Inactiva'}</span>
                    </div>
                </div>
                <hr>
                <dl class="row">
                    <dt class="col-sm-4">Tipo</dt>
                    <dd class="col-sm-8"><i class="fas ${tipoIcon} me-1"></i>${tipoLabel}</dd>
                    
                    <dt class="col-sm-4">Detalle</dt>
                    <dd class="col-sm-8">${escapeHtml(detalle)}</dd>
                    
                    <dt class="col-sm-4">Estado</dt>
                    <dd class="col-sm-8"><span class="badge bg-secondary">${credencial.estado.charAt(0).toUpperCase() + credencial.estado.slice(1)}</span></dd>
                    
                    <dt class="col-sm-4">Fecha Programada</dt>
                    <dd class="col-sm-8">${new Date(credencial.fecha_hora_programada).toLocaleString('es-VE')}</dd>
                    
                    <dt class="col-sm-4">Monto</dt>
                    <dd class="col-sm-8">Bs. ${parseFloat(credencial.monto).toFixed(2)}</dd>
                    
                    <dt class="col-sm-4">Beneficiarios</dt>
                    <dd class="col-sm-8">${credencial.beneficiarios}</dd>
                    
                    <dt class="col-sm-4">Visitante ID</dt>
                    <dd class="col-sm-8">${credencial.visitante_id || 'No asociado'}</dd>
                </dl>
            `;
            
            if (credencial.fecha_hora_canje) {
                html += `
                    <hr>
                    <h6><i class="fas fa-check-circle text-success me-1"></i>Información de Canje</h6>
                    <dl class="row">
                        <dt class="col-sm-4">Fecha y Hora de Canje</dt>
                        <dd class="col-sm-8">${new Date(credencial.fecha_hora_canje).toLocaleString('es-VE')}</dd>
                    </dl>
                `;
            }
            
            $('#modal-detalles-content').html(html);
        }).fail(function(xhr) {
            $('#modal-detalles-content').html('<div class="alert alert-danger">Error al cargar detalles: ' + xhr.responseText + '</div>');
        });
    }

    // Confirmar canje
    let idCanjear = null;
    function confirmarCanjear(id, codigo) {
        idCanjear = id;
        $('#modal-canjear-codigo').text(codigo);
        $('#modalCanjear').modal('show');
    }

    $('#btn-confirmar-canjear').on('click', function() {
        if (!idCanjear) return;
        
        const $btn = $(this);
        $btn.prop('disabled', true).html('<span class="spinner-border spinner-border-sm me-1"></span>Canjeando...');
        
        $.ajax({
            url: '/api/credenciales/canjear',
            type: 'POST',
            contentType: 'application/json',
            data: JSON.stringify({ codigo_verificacion: $('#modal-canjear-codigo').text() }),
            success: function(response) {
                $('#modalCanjear').modal('hide');
                tabla.ajax.reload();
                mostrarAlerta('Credencial canjeada exitosamente a las ' + new Date(response.fecha_hora_canje).toLocaleTimeString('es-VE'), 'success');
            },
            error: function(xhr) {
                mostrarAlerta('Error al canjear: ' + xhr.responseText, 'danger');
            },
            complete: function() {
                $btn.prop('disabled', false).html('<i class="fas fa-check me-1"></i>Canjear');
                idCanjear = null;
            }
        });
    });

    // Confirmar desactivación
    let idDesactivar = null;
    function confirmarDesactivar(id, codigo) {
        idDesactivar = id;
        $('#modal-credencial-codigo').text(codigo);
        $('#modalConfirmarDesactivar').modal('show');
    }

    $('#btn-confirmar-desactivar').on('click', function() {
        if (!idDesactivar) return;
        
        const $btn = $(this);
        $btn.prop('disabled', true).html('<span class="spinner-border spinner-border-sm me-1"></span>Desactivando...');
        
        $.ajax({
            url: '/api/credenciales/' + idDesactivar,
            type: 'DELETE',
            success: function() {
                $('#modalConfirmarDesactivar').modal('hide');
                tabla.ajax.reload();
                mostrarAlerta('Credencial desactivada correctamente', 'success');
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