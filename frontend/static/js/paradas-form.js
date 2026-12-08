// frontend/static/js/paradas-form.js
// Lógica para el formulario de crear/editar paradas de transporte

$(document).ready(function() {
    const $form = $('#form-parada');
    const modo = $form.find('input[name="modo"]').val();
    const isEdit = modo === 'editar';

    // ============================================================
    // INICIALIZACIÓN
    // ============================================================

    // Cargar estados para select de vía
    cargarEstadosVia();

    // Eventos cascada para selección de vía
    $('#nombre_via').on('change', function() {
        cargarMunicipiosVia($(this).val());
        $('#nombre_municipio_via').val('').trigger('change');
        $('#nombre_estado_via').val('');
        $('#nro_tramo').val('');
    });

    $('#nombre_municipio_via').on('change', function() {
        const estado = $('#nombre_estado_via').val();
        if (estado) {
            cargarTramosVia($(this).val(), estado);
        }
    });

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
        const codTerminal = formData.codigo_oficial;
        const url = isEdit
            ? '/api/paradas/' + encodeURIComponent(codTerminal)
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

    function cargarEstadosVia() {
        $.get('/api/estados')
            .done(function(data) {
                const $select = $('#nombre_estado_via');
                $select.empty().append('<option value="">Seleccione estado...</option>');
                data.forEach(e => $select.append('<option value="' + escapeHtml(e.nombre_estado) + '">' + escapeHtml(e.nombre_estado) + '</option>'));
            })
            .fail(function() {
                showToast('Error al cargar estados', 'danger');
            });
    }

    function cargarMunicipiosVia(estado) {
        if (!estado) return;
        $.get('/api/municipios', { estado: estado })
            .done(function(data) {
                const $select = $('#nombre_municipio_via');
                $select.empty().append('<option value="">Seleccione municipio...</option>');
                data.forEach(m => $select.append('<option value="' + escapeHtml(m.nombre_municipio) + '">' + escapeHtml(m.nombre_municipio) + '</option>'));
            })
            .fail(function() {
                showToast('Error al cargar municipios', 'danger');
            });
    }

    function cargarTramosVia(nombre_via, nombre_municipio, nombre_estado) {
        if (!nombre_via || !nombre_municipio || !nombre_estado) return;
        $.get('/api/vias', {
            estado: nombre_estado,
            municipio: nombre_municipio
        })
            .done(function(data) {
                const $select = $('#nro_tramo');
                $select.empty().append('<option value="">Seleccione tramo...</option>');
                // Filtrar por nombre de vía
                data.filter(v => v.nombre_via === nombre_via).forEach(v => {
                    $select.append('<option value="' + v.nro_tramo + '">' + escapeHtml('Tramo ' + v.nro_tramo + ' - ' + v.condicion_terreno + ' (' + v.longitud_m + 'm)') + '</option>');
                });
            })
            .fail(function() {
                showToast('Error al cargar tramos', 'danger');
            });
    }

    function cargarParadaParaEdicion() {
        // Obtener cod_terminal de la URL o de un campo hidden
        const urlParams = new URLSearchParams(window.location.search);
        const codTerminal = urlParams.get('cod_terminal') || $form.data('cod-terminal');

        // En modo edición, el cod_terminal está en el input hidden o en la URL
        if (!codTerminal) {
            // Intentar obtener del value del campo codigo_oficial (que es readonly en edición)
            const codFromField = $('#codigo_oficial').val();
            if (codFromField) {
                $.get('/api/paradas/' + encodeURIComponent(codFromField))
                    .done(function(parada) {
                        llenarFormularioConParada(parada);
                    })
                    .fail(function(xhr) {
                        showToast('Error al cargar parada: ' + xhr.responseText, 'danger');
                    });
            }
        } else {
            $.get('/api/paradas/' + encodeURIComponent(codTerminal))
                .done(function(parada) {
                    llenarFormularioConParada(parada);
                })
                .fail(function(xhr) {
                    showToast('Error al cargar parada: ' + xhr.responseText, 'danger');
                });
        }
    }

    function llenarFormularioConParada(parada) {
        // Llenar campos básicos
        $('#codigo_oficial').val(parada.cod_terminal).prop('readonly', true);
        $('#nombre').val(parada.nombre);
        $('#modalidad').val(parada.modalidad);
        $('#latitud').val(parada.latitud);
        $('#longitud').val(parada.longitud);
        $('#elevacion').val(parada.elevacion);
        $('#tarifa_basica').val(parada.tarifa_basica);
        $('#frecuencia_paso_min').val(parada.frecuencia_paso_min);
        $('#aforo_maximo').val(parada.aforo_maximo);
        $('#hora_apertura').val(parada.hora_apertura.slice(0, 5));
        $('#hora_cierre').val(parada.hora_cierre.slice(0, 5));
        $('#estado_disponibilidad').val(parada.estado_disponibilidad);
        $('#nivel_accesibilidad').val(parada.nivel_accesibilidad);

        // Equipamiento
        if (parada.equipamiento) {
            $('#tiene_techo').prop('checked', parada.equipamiento.tiene_techo);
            $('#tiene_iluminacion').prop('checked', parada.equipamiento.tiene_iluminacion);
            $('#tiene_taquilla').prop('checked', parada.equipamiento.tiene_taquilla);
            $('#tiene_vigilancia').prop('checked', parada.equipamiento.tiene_vigilancia);
            $('#tiene_estacionamiento').prop('checked', parada.equipamiento.tiene_estacionamiento);
            $('#tiene_resguardo_bicicletas').prop('checked', parada.equipamiento.tiene_resguardo_bicicletas);
        }

        // Vía asociada
        if (parada.via) {
            // Cargar estados y seleccionar
            const $estadoSelect = $('#nombre_estado_via');
            $estadoSelect.val(parada.via.nombre_estado).trigger('change');

            // Esperar a que se carguen los municipios
            setTimeout(function() {
                const $municipioSelect = $('#nombre_municipio_via');
                $municipioSelect.val(parada.via.nombre_municipio).trigger('change');

                // Cargar tramos
                setTimeout(function() {
                    const $viaSelect = $('#nombre_via');
                    $viaSelect.val(parada.via.nombre_via).trigger('change');

                    setTimeout(function() {
                        $('#nro_tramo').val(parada.via.nro_tramo);
                    }, 200);
                }, 200);
            }, 200);
        }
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
        const lat = parseFloat($('#latitud').val());
        if (isNaN(lat) || lat < -90 || lat > 90) {
            showToast('Latitud inválida (entre -90 y 90)', 'warning');
            $('#latitud').addClass('is-invalid').focus();
            valido = false;
        }

        // Validar longitud
        const lon = parseFloat($('#longitud').val());
        if (isNaN(lon) || lon < -180 || lon > 180) {
            showToast('Longitud inválida (entre -180 y 180)', 'warning');
            $('#longitud').addClass('is-invalid').focus();
            valido = false;
        }

        // Validar elevación
        const elev = parseFloat($('#elevacion').val());
        if (isNaN(elev)) {
            showToast('Elevación inválida', 'warning');
            $('#elevacion').addClass('is-invalid').focus();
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
        const frecuencia = parseInt($('#frecuencia_paso_min').val());
        if (isNaN(frecuencia) || frecuencia < 1) {
            showToast('La frecuencia debe ser mayor a 0', 'warning');
            $('#frecuencia_paso_min').addClass('is-invalid').focus();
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
            latitud: parseFloat($('#latitud').val()),
            longitud: parseFloat($('#longitud').val()),
            elevacion: parseFloat($('#elevacion').val()),
            tarifa_basica: parseFloat($('#tarifa_basica').val()),
            frecuencia_paso_min: parseInt($('#frecuencia_paso_min').val()),
            aforo_maximo: parseInt($('#aforo_maximo').val()),
            hora_apertura: $('#hora_apertura').val() + ':00',
            hora_cierre: $('#hora_cierre').val() + ':00',
            estado_disponibilidad: $('#estado_disponibilidad').val(),
            nivel_accesibilidad: $('#nivel_accesibilidad').val(),
            tiene_techo: $('#tiene_techo').is(':checked'),
            tiene_iluminacion: $('#tiene_iluminacion').is(':checked'),
            tiene_taquilla: $('#tiene_taquilla').is(':checked'),
            tiene_vigilancia: $('#tiene_vigilancia').is(':checked'),
            tiene_estacionamiento: $('#tiene_estacionamiento').is(':checked'),
            tiene_resguardo_bicicletas: $('#tiene_resguardo_bicicletas').is(':checked')
        };

        // Vía opcional
        const nombre_via = $('#nombre_via').val();
        const nombre_municipio_via = $('#nombre_municipio_via').val();
        const nombre_estado_via = $('#nombre_estado_via').val();
        const nro_tramo = $('#nro_tramo').val();

        if (nombre_via && nombre_municipio_via && nombre_estado_via && nro_tramo) {
            data.nombre_via = nombre_via;
            data.nombre_municipio_via = nombre_municipio_via;
            data.nombre_estado_via = nombre_estado_via;
            data.nro_tramo = parseInt(nro_tramo);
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

    // Mostrar alerta toast
    function showToast(mensaje, tipo) {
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