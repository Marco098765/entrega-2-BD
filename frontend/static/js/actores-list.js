// frontend/static/js/actores-list.js
// Lógica para listado de actores con DataTables

let tablaActores;
let filtroTipoActual = 'todos';

document.addEventListener('DOMContentLoaded', () => {
    inicializarDataTable();
    inicializarFiltros();
    cargarDatos();
});

function inicializarDataTable() {
    tablaActores = $('#tabla-actores').DataTable({
        responsive: true,
        pageLength: 10,
        lengthMenu: [[10, 25, 50, 100], [10, 25, 50, 100]],
        language: {
            url: 'https://cdn.datatables.net/plug-ins/1.13.8/i18n/es-ES.json'
        },
        order: [[0, 'asc'], [1, 'asc']],
        columns: [
            { data: 'tipo', className: 'text-center' },
            { data: 'identificador' },
            { data: 'nombre' },
            { data: 'activo', className: 'text-center' },
            { data: 'acciones', className: 'text-center', orderable: false, searchable: false }
        ],
        columnDefs: [
            {
                targets: 0,
                render: function(data) {
                    const badges = {
                        'visitante': '<span class="badge bg-info text-dark"><i class="fas fa-user me-1"></i>Visitante</span>',
                        'guia': '<span class="badge bg-success"><i class="fas fa-hiking me-1"></i>Guía</span>',
                        'comercio': '<span class="badge bg-warning text-dark"><i class="fas fa-store me-1"></i>Comercio</span>',
                        'institucion': '<span class="badge bg-danger"><i class="fas fa-building-columns me-1"></i>Institución</span>'
                    };
                    return badges[data] || data;
                }
            },
            {
                targets: 3,
                render: function(data) {
                    if (data === true || data === 'true') {
                        return '<span class="badge bg-success"><i class="fas fa-check-circle me-1"></i>Activo</span>';
                    }
                    return '<span class="badge bg-secondary"><i class="fas fa-times-circle me-1"></i>Inactivo</span>';
                }
            },
            {
                targets: 4,
                render: function(data, type, row) {
                    const activo = row.activo === true || row.activo === 'true';
                    const accionTexto = activo ? 'Desactivar' : 'Activar';
                    const accionIcon = activo ? 'fa-ban' : 'fa-check-circle';
                    const accionClass = activo ? 'btn-outline-danger' : 'btn-outline-success';
                    
                    return `
                        <div class="btn-group btn-group-sm" role="group">
                            <button type="button" class="btn btn-outline-primary btn-ver" data-tipo="${row.tipo}" data-identificador="${row.identificador}" title="Ver detalles">
                                <i class="fas fa-eye"></i>
                            </button>
                            <button type="button" class="btn btn-outline-warning btn-editar" data-tipo="${row.tipo}" data-identificador="${row.identificador}" title="Editar">
                                <i class="fas fa-edit"></i>
                            </button>
                            <button type="button" class="btn ${accionClass} btn-toggle-estado" 
                                    data-tipo="${row.tipo}" 
                                    data-identificador="${row.identificador}"
                                    data-activo="${activo}"
                                    data-nombre="${escapeHtml(row.nombre)}"
                                    title="${accionTexto}">
                                <i class="fas ${accionIcon}"></i>
                            </button>
                        </div>
                    `;
                }
            }
        ]
    });

    // Eventos de botones en la tabla
    $('#tabla-actores tbody').on('click', '.btn-ver', function() {
        const tipo = $(this).data('tipo');
        const identificador = $(this).data('identificador');
        verDetalles(tipo, identificador);
    });

    $('#tabla-actores tbody').on('click', '.btn-editar', function() {
        const tipo = $(this).data('tipo');
        const identificador = $(this).data('identificador');
        window.location.href = `/actores/editar/${tipo}/${encodeURIComponent(identificador)}`;
    });

    $('#tabla-actores tbody').on('click', '.btn-toggle-estado', function() {
        const tipo = $(this).data('tipo');
        const identificador = $(this).data('identificador');
        const activo = $(this).data('activo');
        const nombre = $(this).data('nombre');
        confirmarCambioEstado(tipo, identificador, activo, nombre);
    });
}

function inicializarFiltros() {
    $('#filtro-tipo-actores button').on('click', function() {
        $('#filtro-tipo-actores button').removeClass('active').addClass('btn-outline-primary').removeClass('btn-success btn-warning btn-danger');
        
        $(this).removeClass('btn-outline-primary').addClass('active');
        if ($(this).data('tipo') === 'guia') $(this).addClass('btn-success');
        else if ($(this).data('tipo') === 'comercio') $(this).addClass('btn-warning');
        else if ($(this).data('tipo') === 'institucion') $(this).addClass('btn-danger');
        else $(this).addClass('btn-primary');
        
        filtroTipoActual = $(this).data('tipo');
        cargarDatos();
    });
}

async function cargarDatos() {
    try {
        let url = '/api/actores';
        if (filtroTipoActual !== 'todos') {
            url += `?tipo=${filtroTipoActual}`;
        }
        
        const response = await fetch(url, { credentials: 'include' });
        if (!response.ok) throw new Error('Error al cargar actores');
        
        const data = await response.json();
        actualizarTabla(data);
        $('#total-count').text(`${data.length} actor${data.length !== 1 ? 'es' : ''}`);
    } catch (error) {
        console.error('Error cargando actores:', error);
        mostrarAlerta('Error al cargar la lista de actores', 'danger');
    }
}

function actualizarTabla(data) {
    tablaActores.clear();
    tablaActores.rows.add(data);
    tablaActores.draw();
}

function verDetalles(tipo, identificador) {
    fetch(`/api/actores/${tipo}/${encodeURIComponent(identificador)}`, { credentials: 'include' })
        .then(response => {
            if (!response.ok) throw new Error('Actor no encontrado');
            return response.json();
        })
        .then(data => {
            const modalContent = generarDetallesModal(data, tipo);
            $('#modal-detalles-content').html(modalContent);
            new bootstrap.Modal(document.getElementById('modalDetalles')).show();
        })
        .catch(error => {
            console.error('Error cargando detalles:', error);
            mostrarAlerta('Error al cargar los detalles del actor', 'danger');
        });
}

function generarDetallesModal(actor, tipo) {
    const badgeClass = {
        'visitante': 'bg-info text-dark',
        'guia': 'bg-success',
        'comercio': 'bg-warning text-dark',
        'institucion': 'bg-danger'
    }[tipo] || 'bg-secondary';

    let html = `
        <div class="row mb-4">
            <div class="col-12">
                <span class="badge ${badgeClass} fs-6"><i class="fas fa-${tipo === 'visitante' ? 'user' : tipo === 'guia' ? 'hiking' : tipo === 'comercio' ? 'store' : 'building-columns'} me-1"></i>${tipo.charAt(0).toUpperCase() + tipo.slice(1)}</span>
            </div>
        </div>
        <table class="table table-bordered">
            <tbody>
    `;

    // Campos comunes
    html += `<tr><th style="width: 30%">Identificador</th><td>${escapeHtml(actor.identificador)}</td></tr>`;
    html += `<tr><th>Estado</th><td>${actor.activo ? '<span class="badge bg-success">Activo</span>' : '<span class="badge bg-secondary">Inactivo</span>'}</td></tr>`;

    // Campos específicos por tipo
    if (tipo === 'visitante') {
        html += `<tr><th>Tipo Documento</th><td>${escapeHtml(actor.tipo_documento)}</td></tr>`;
        html += `<tr><th>N° Documento</th><td>${escapeHtml(actor.numero_documento)}</td></tr>`;
        html += `<tr><th>Nombres</th><td>${escapeHtml(actor.nombres)}</td></tr>`;
        html += `<tr><th>Apellidos</th><td>${escapeHtml(actor.apellidos)}</td></tr>`;
        html += `<tr><th>País de Origen</th><td>${escapeHtml(actor.pais_origen)}</td></tr>`;
        html += `<tr><th>Idioma Nativo</th><td>${escapeHtml(actor.idioma_nativo)}</td></tr>`;
        html += `<tr><th>Tel. Emergencia</th><td>${escapeHtml(actor.telefono_emergencia)}</td></tr>`;
        html += `<tr><th>Grupo Sanguíneo</th><td>${escapeHtml(actor.grupo_sanguineo)}</td></tr>`;
        html += `<tr><th>Puntos Experiencia</th><td>${actor.puntos_experiencia}</td></tr>`;
    } else if (tipo === 'guia') {
        html += `<tr><th>N° RTN</th><td>${escapeHtml(actor.nro_rtn)}</td></tr>`;
        html += `<tr><th>Código Licencia</th><td>${escapeHtml(actor.codigo_licencia)}</td></tr>`;
        html += `<tr><th>Acreditación</th><td>${escapeHtml(actor.acreditacion_oficial)}</td></tr>`;
        html += `<tr><th>Años Trayectoria</th><td>${actor.anios_trayectoria}</td></tr>`;
        html += `<tr><th>Tarifa Horaria</th><td>${Number(actor.tarifa_horaria).toLocaleString('es-VE', {style: 'currency', currency: 'VES'})}</td></tr>`;
        html += `<tr><th>Zona Geográfica</th><td>${escapeHtml(actor.zona_geografica_asignada)}</td></tr>`;
    } else if (tipo === 'comercio') {
        html += `<tr><th>RIF</th><td>${escapeHtml(actor.rif)}</td></tr>`;
        html += `<tr><th>Razón Social</th><td>${escapeHtml(actor.razon_social)}</td></tr>`;
        html += `<tr><th>Categoría</th><td>${escapeHtml(actor.categoria_comercial)}</td></tr>`;
        html += `<tr><th>Aforo</th><td>${actor.aforo}</td></tr>`;
        html += `<tr><th>Permiso Sanitario</th><td>${escapeHtml(actor.nro_permiso_sanitario)}</td></tr>`;
        html += `<tr><th>Cuenta Bancaria</th><td>${escapeHtml(actor.cuenta_bancaria)}</td></tr>`;
        html += `<tr><th>Ubicación</th><td>${escapeHtml(actor.nombre_parroquia)}, ${escapeHtml(actor.nombre_municipio)}, ${escapeHtml(actor.nombre_estado)}</td></tr>`;
        html += `<tr><th>Coordenadas</th><td>${actor.latitud}, ${actor.longitud} (${actor.elevacion} m)</td></tr>`;
    } else if (tipo === 'institucion') {
        html += `<tr><th>RIF Institucional</th><td>${escapeHtml(actor.rif_institucional)}</td></tr>`;
        html += `<tr><th>Denominación Oficial</th><td>${escapeHtml(actor.denominacion_oficial)}</td></tr>`;
        html += `<tr><th>Nivel Territorial</th><td>${escapeHtml(actor.nivel_territorial)}</td></tr>`;
        html += `<tr><th>Funcionario Enlace</th><td>${escapeHtml(actor.funcionario_enlace)}</td></tr>`;
        html += `<tr><th>Decreto Adscripción</th><td>${escapeHtml(actor.decreto_adscripcion)}</td></tr>`;
    }

    html += `
            </tbody>
        </table>
    `;
    return html;
}

function confirmarCambioEstado(tipo, identificador, activo, nombre) {
    const accion = activo ? 'desactivar' : 'activar';
    const accionTexto = activo ? 'Desactivar' : 'Activar';
    const iconClass = activo ? 'fa-ban text-danger' : 'fa-check-circle text-success';
    const headerClass = activo ? 'bg-danger text-white' : 'bg-success text-white';
    const btnClass = activo ? 'btn-danger' : 'btn-success';

    $('#modal-estado-header').removeClass('bg-danger bg-success text-white').addClass(headerClass);
    $('#modal-accion-texto').text(accion);
    $('#modal-actor-nombre').text(nombre);
    $('#modal-actor-detalle').text(`Tipo: ${tipo.charAt(0).toUpperCase() + tipo.slice(1)} | Identificador: ${identificador}`);
    $('#modal-actor-tipo').val(tipo);
    $('#modal-actor-identificador').val(identificador);
    $('#modal-nuevo-estado').val(activo ? 'false' : 'true');
    $('#btn-confirmar-estado').removeClass('btn-danger btn-success').addClass(btnClass);
    $('#btn-confirmar-texto').html(`<i class="fas ${iconClass} me-1"></i>${accionTexto}`);

    new bootstrap.Modal(document.getElementById('modalConfirmarEstado')).show();
}

$('#btn-confirmar-estado').on('click', async function() {
    const tipo = $('#modal-actor-tipo').val();
    const identificador = $('#modal-actor-identificador').val();
    const nuevoEstado = $('#modal-nuevo-estado').val() === 'true';

    try {
        const response = await fetch(`/api/actores/${tipo}/${encodeURIComponent(identificador)}/estado`, {
            method: 'PATCH',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ activo: nuevoEstado }),
            credentials: 'include'
        });

        if (!response.ok) {
            const error = await response.json();
            throw new Error(error.detail || 'Error al cambiar estado');
        }

        bootstrap.Modal.getInstance(document.getElementById('modalConfirmarEstado')).hide();
        mostrarAlerta(`Actor ${nuevoEstado ? 'activado' : 'desactivado'} correctamente`, 'success');
        cargarDatos();
    } catch (error) {
        console.error('Error cambiando estado:', error);
        mostrarAlerta(error.message, 'danger');
    }
});

function escapeHtml(text) {
    if (text === null || text === undefined) return '';
    const div = document.createElement('div');
    div.textContent = text;
    return div.innerHTML;
}

function mostrarAlerta(mensaje, tipo = 'info') {
    const alertHtml = `
        <div class="alert alert-${tipo} alert-dismissible fade show position-fixed top-0 end-0 m-3" style="z-index: 9999; min-width: 300px;" role="alert">
            ${mensaje}
            <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
        </div>
    `;
    $('body').append(alertHtml);
    setTimeout(() => $('.alert:first').alert('close'), 5000);
}