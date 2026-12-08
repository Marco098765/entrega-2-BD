// frontend/static/js/gamificacion-perfil.js
// Lógica para la página de perfil de gamificación

$(document).ready(function() {
    cargarPerfilGamificacion();
    cargarActividadReciente();
});

// Cargar perfil de gamificación
function cargarPerfilGamificacion() {
    apiRequest('/api/gamificacion/perfil')
        .done(function(data) {
            // Actualizar resumen
            $('#puntos-totales').text(formatNumber(data.puntos_totales));
            $('#nivel-actual').text(data.nivel || 'Novato');
            $('#insignias-count').text(data.insignias ? data.insignias.length : 0);
            
            // Actualizar progreso al siguiente nivel
            if (data.progreso_siguiente_nivel) {
                const prog = data.progreso_siguiente_nivel;
                $('#progreso-nombre-siguiente').text(prog.nombre_siguiente || 'Siguiente nivel');
                $('#progreso-porcentaje').text(prog.porcentaje + '%');
                $('#progreso-bar').css('width', prog.porcentaje + '%')
                    .attr('aria-valuenow', prog.porcentaje);
                $('#progreso-texto').text(formatNumber(data.puntos_totales) + ' / ' + formatNumber(prog.puntos_requeridos) + ' XP');
                $('#progreso-puntos-faltantes').text('Faltan ' + formatNumber(prog.puntos_faltantes) + ' XP para ' + prog.nombre_siguiente);
            } else {
                $('#progreso-nombre-siguiente').text('Nivel máximo alcanzado');
                $('#progreso-porcentaje').text('100%');
                $('#progreso-bar').css('width', '100%')
                    .attr('aria-valuenow', 100)
                    .removeClass('bg-primary').addClass('bg-success');
                $('#progreso-texto').text('¡Nivel máximo!');
                $('#progreso-puntos-faltantes').text('Has alcanzado el nivel máximo disponible');
                $('#icono-siguiente-nivel').removeClass('fa-medal opacity-50').addClass('fa-crown text-warning');
            }
            
            // Cargar insignias
            cargarInsignias(data.insignias || []);
        })
        .fail(function(xhr) {
            console.error('Error cargando perfil:', xhr.responseText);
            showToast('Error al cargar el perfil de gamificación', 'danger');
        });
}

// Cargar insignias en el contenedor
function cargarInsignias(insignias) {
    const $container = $('#insignias-container');
    $container.empty();
    
    if (!insignias || insignias.length === 0) {
        $container.html(`
            <div class="col-12 text-center py-4">
                <i class="fas fa-medal fa-3x text-muted mb-2"></i>
                <p class="text-muted">No tienes insignias aún. Completa recorridos y visita hitos para obtenerlas.</p>
            </div>
        `);
        $('#total-insignias').text('0 insignias');
        return;
    }
    
    $('#total-insignias').text(insignias.length + ' insignia' + (insignias.length !== 1 ? 's' : ''));
    
    insignias.forEach(insignia => {
        const fechaObtencion = insignia.fecha_obtencion ? new Date(insignia.fecha_obtencion).toLocaleDateString('es-VE') : 'Fecha desconocida';
        const badgeHtml = `
            <div class="col-6 col-md-4 col-lg-3 mb-3">
                <div class="card h-100 text-center border-success">
                    <div class="card-body d-flex flex-column">
                        <div class="mb-3">
                            <i class="fas fa-medal fa-4x text-warning"></i>
                        </div>
                        <h6 class="card-title">${escapeHtml(insignia.nombre)}</h6>
                        <p class="card-text text-muted small flex-grow-1">${escapeHtml(insignia.descripcion || 'Sin descripción')}</p>
                        <div class="text-muted small">
                            <div><i class="fas fa-star me-1"></i>${formatNumber(insignia.puntos_requeridos)} XP requeridos</div>
                            <div><i class="fas fa-calendar me-1"></i>Obtenida: ${fechaObtencion}</div>
                        </div>
                    </div>
                </div>
            </div>
        `;
        $container.append(badgeHtml);
    });
}

// Cargar actividad reciente (simulado - en producción vendría de un endpoint dedicado)
function cargarActividadReciente() {
    const tabla = $('#tabla-actividad').DataTable({
        processing: true,
        serverSide: false,
        responsive: true,
        ajax: {
            url: '/api/gamificacion/actividad', // Este endpoint necesitaría ser creado
            type: 'GET',
            dataSrc: function(json) {
                // Si el endpoint no existe, mostrar datos de ejemplo o vacío
                if (xhr.status === 404) {
                    return [];
                }
                return json.data || [];
            },
            error: function(xhr) {
                if (xhr.status === 404) {
                    // Endpoint no implementado, mostrar mensaje
                    $('#tabla-actividad tbody').html('<tr><td colspan="4" class="text-center text-muted">Historial de actividad no disponible</td></tr>');
                } else {
                    console.error('Error cargando actividad:', xhr.responseText);
                }
                return [];
            }
        },
        columns: [
            { data: 'fecha', render: function(data) { return data ? new Date(data).toLocaleDateString('es-VE') : ''; }},
            { data: 'actividad' },
            { data: 'detalle' },
            { data: 'xp_ganados', className: 'text-end', render: function(data) { return '+'+formatNumber(data); }}
        ],
        language: {
            url: 'https://cdn.datatables.net/plug-ins/1.13.8/i18n/es-ES.json',
            searchPlaceholder: "Buscar en actividad...",
            loadingRecords: "Cargando...",
            zeroRecords: "No hay actividad registrada",
            emptyTable: "No hay datos de actividad disponibles"
        },
        dom: "<'row'<'col-sm-12 col-md-6'l><'col-sm-12 col-md-6'f>>" +
             "<'row'<'col-sm-12'tr>>" +
             "<'row'<'col-sm-12 col-md-5'i><'col-sm-12 col-md-7'p>>"
    });
    
    // Manejar el caso cuando el endpoint no existe
    // DataTables no expone xhr directamente en error, así que usamos un enfoque alternativo
    setTimeout(function() {
        if ($('#tabla-actividad tbody tr').length === 0 || $('#tabla-actividad tbody tr td').hasClass('dataTables_empty')) {
            // Verificar si es error 404
            $.get('/api/gamificacion/actividad')
                .fail(function(xhr) {
                    if (xhr.status === 404) {
                        tabla.clear().draw();
                        $('#tabla-actividad tbody').html('<tr><td colspan="4" class="text-center text-muted">Historial de actividad no disponible (endpoint no implementado)</td></tr>');
                    }
                });
    }, 1000);
}