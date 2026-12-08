// frontend/static/js/paradas-form.js
// Lógica para el formulario de crear/editar paradas de transporte

$(document).ready(function() {
    const $form = $('#form-parada');
    const modo = $form.find('input[name="modo"]').val();
    const isEdit = modo === 'editar';

    // ============================================================
    // INICIALIZACIÓN
    // ============================================================

    // Cargar vías
    cargarVias();

    // Si es edición, cargar datos de la parada
    if (isEdit) {
        cargarParadaParaEdicion();
    }

    // ============================================================
    // ENVÍO DEL FORMULARIO
    // ============================================================

    $form.on('submit', function(e) {
        e.preventDefault();
        
        if (!validarFormulario()) {
            return;
        }

        const formData = serializarFormulario();
        const url = isEdit 
            ? '/api/paradas/' + formData.id
            : '/api/paradas';
        const method = isEdit ? 'PUT' : 'POST';

        const $submitBtn = $form.find('button[type="submit"]');
        $submitBtn.prop('disabled', true).html('<span class="spinner-border spinner-border-sm me-1"></span>Guardando...');

        $.ajax({
            url: url,
            type: method,
            contentType: 'application/json',
            data: JSON.stringify(formData),
            success: function(response) {
                showToast(isEdit ? 'Parada actualizada correctamente' : 'Parada creada correctamente', 'success');
                setTimeout(function() {
                    window.location.href = '/paradas';
                }, 1000);
            },
            error: function(xhr) {
                let mensaje = 'Error al guardar';
                try {
                    const resp = JSON.parse(xhr.responseText);
                    mensaje = resp.detail || mensaje;
                } catch (e) {
                    mensaje = xhr.responseText || mensaje;
                }
                showToast(mensaje, 'danger');
            },
            complete: function() {
                $submitBtn.prop('disabled', false).html('<i class="fas fa-save me-1"></i>' + (isEdit ? 'Actualizar Parada' : 'Crear Parada'));
            }
        });
    });

    // ============================================================
    // FUNCIONES AUXILIARES
    // ============================================================

    function cargarVias() {
        $.get('/api/vias')
            .done(function(data) {
                const $select = $('#via_id');
                $select.empty().append('<option value="">Seleccione una vía...</option>');
                data.forEach(v => $select.append('<option value="' + v.id + '">' + escapeHtml(v.nombre_via + ' (Tramo ' + v.nro_tramo + ')') + '</option>'));
            })
            .fail(function() {
                showToast('Error al cargar vías', 'danger');
            });
    }

    function cargarParadaParaEdicion() {
        const id = $form.find('input[name="id"]').val();

        $.get('/api/paradas/' + id)
            .done(function(parada) {
                // Llenar campos
                $('#codigo_oficial').val(parada.codigo_oficial);
                $('#nombre').val(parada.nombre);
                $('#modalidad').val(parada.modalidad);
                $('#via_id').val(parada.via_id);
                $('#lat').val(parada.lat);
                $('#long').val(parada.long);
                $('#elev').val(parada.elev);
                $('#tarifa_basica').val(parada.tarifa_basica);
                $('#frecuencia').val(parada.frecuencia);
                $('#aforo_maximo').val(parada.aforo_maximo);
                $('#hora_apertura').val(parada.hora_apertura.slice(0, 5));
                $('#hora_cierre').val(parada.hora_cierre.slice(0, 5));
                $('#estado_operativo').val(parada.estado_operativo);
                $('#accesible').prop('checked', parada.accesible);

                // Equipamiento
                if (parada.equipamiento) {
                    $('#tiene_techo').prop('checked', parada.equipamiento.tiene_techo);
                    $('#tiene_iluminacion').prop('checked', parada.equipamiento.tiene_iluminacion);
                    $('#tiene_taquilla').prop('checked', parada.equipamiento.tiene_taquilla);
                    $('#tiene_vigilancia').prop('checked', parada.equipamiento.tiene_vigilancia);
                    $('#tiene_estacionamiento').prop('checked', parada.equipamiento.tiene_estacionamiento);
                    $('#tiene_bicicletero').prop('checked', parada.equipamiento.tiene_bicicletero);
                }
            })
            .fail(function(xhr) {
                showToast('Error al cargar parada: ' + xhr.responseText, 'danger');
            });
    }

    function validarFormulario() {
        let valido = true;
        $form.find(':input[required]').each(function() {
            const $field = $(this);
            if (!$field.val() || $field.val().trim() === '') {
                $field.addClass('is-invalid');
                valido = false;
            } else {
                $field.removeClass('is-invalid');
            }
        });

        // Validar latitud
        const lat = parseFloat($('#lat').val());
        if (isNaN(lat) || lat < -90 || lat > 90) {
            showToast('Latitud inválida (entre -90 y 90)', 'warning');
            $('#lat').addClass('is-invalid').focus();
            valido = false;
        }

        // Validar longitud
        const lon = parseFloat($('#long').val());
        if (isNaN(lon) || lon < -180 || lon > 180) {
            showToast('Longitud inválida (entre -180 y 180)', 'warning');
            $('#long').addClass('is-invalid').focus();
            valido = false;
        }

        // Validar elevación
        const elev = parseFloat($('#elev').val());
        if (isNaN(elev)) {
            showToast('Elevación inválida', 'warning');
            $('#elev').addClass('is-invalid').focus();
            valido = false;
        }

        // Validar tarifa >= 0
        const tarifa = parseFloat($('#tarifa_basica').val());
        if (isNaN(tarifa) || tarifa < 0) {
            showToast('La tarifa debe ser mayor o igual a 0', 'warning');
            $('#tarifa_basica').addClass('is-invalid').focus();
            valido = false;
        }

        // Validar frecuencia > 0
        const frecuencia = parseInt($('#frecuencia').val());
        if (isNaN(frecuencia) || frecuencia < 1) {
            showToast('La frecuencia debe ser mayor a 0', 'warning');
            $('#frecuencia').addClass('is-invalid').focus();
            valido = false;
        }

        // Validar aforo > 0
        const aforo = parseInt($('#aforo_maximo').val());
        if (isNaN(aforo) || aforo < 1) {
            showToast('El aforo máximo debe ser mayor a 0', 'warning');
            $('#aforo_maximo').addClass('is-invalid').focus();
            valido = false;
        }

        // Validar hora_cierre > hora_apertura
        const apertura = $('#hora_apertura').val();
        const cierre = $('#hora_cierre').val();
        if (apertura && cierre && cierre <= apertura) {
            showToast('La hora de cierre debe ser posterior a la de apertura', 'warning');
            $('#hora_cierre').addClass('is-invalid').focus();
            valido = false;
        }

        if (!valido) {
            // Scroll al primer error
            const $firstError = $form.find('.is-invalid').first();
            if ($firstError.length) {
                $('html, body').animate({ scrollTop: $firstError.offset().top - 100 }, 300);
            }
        }

        return valido;
    }

    function serializarFormulario() {
        const data = {
            codigo_oficial: $('#codigo_oficial').val().trim(),
            nombre: $('#nombre').val().trim(),
            modalidad: $('#modalidad').val(),
            via_id: parseInt($('#via_id').val()),
            lat: parseFloat($('#lat').val()),
            long: parseFloat($('#long').val()),
            elev: parseFloat($('#elev').val()),
            tarifa_basica: parseFloat($('#tarifa_basica').val()),
            frecuencia: parseInt($('#frecuencia').val()),
            aforo_maximo: parseInt($('#aforo_maximo').val()),
            hora_apertura: $('#hora_apertura').val() + ':00',
            hora_cierre: $('#hora_cierre').val() + ':00',
            estado_operativo: $('#estado_operativo').val(),
            accesible: $('#accesible').is(':checked'),
            equipamiento: {
                tiene_techo: $('#tiene_techo').is(':checked'),
                tiene_iluminacion: $('#tiene_iluminacion').is(':checked'),
                tiene_taquilla: $('#tiene_taquilla').is(':checked'),
                tiene_vigilancia: $('#tiene_vigilancia').is(':checked'),
                tiene_estacionamiento: $('#tiene_estacionamiento').is(':checked'),
                tiene_bicicletero: $('#tiene_bicicletero').is(':checked')
            }
        };

        // Si es edición, agregar ID
        if (isEdit) {
            data.id = parseInt($form.find('input[name="id"]').val());
        }

        return data;
    }

    // Limpiar validación al escribir
    $form.find('input, select').on('input change', function() {
        $(this).removeClass('is-invalid');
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
});
