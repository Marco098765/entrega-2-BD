// frontend/static/js/evaluaciones-form.js
// Lógica para el formulario de crear/editar evaluaciones

$(document).ready(function() {
    const $form = $('#form-evaluacion');
    const modo = $form.find('input[name="modo"]').val();
    const isEdit = modo === 'editar';

    // ============================================================
    // INICIALIZACIÓN
    // ============================================================

    // Cargar hitos y rutas para los selects
    cargarHitos();
    cargarRutas();

    // Si es edición, cargar datos de la evaluación
    if (isEdit) {
        cargarEvaluacionParaEdicion();
    }

    // XOR: Hito o Ruta, no ambos
    $('#nombre_hito').on('change', function() {
        if ($(this).val()) {
            $('#nombre_ruta').val('').trigger('change');
            $('#nombre_municipio_ruta').val('');
            $('#nombre_estado_ruta').val('');
        }
    });

    $('#nombre_ruta').on('change', function() {
        if ($(this).val()) {
            $('#nombre_hito').val('').trigger('change');
            $('#nombre_parroquia_hito').val('');
            $('#nombre_municipio_hito').val('');
            $('#nombre_estado_hito').val('');
        }
    });

    // Cargar datos de hito seleccionado
    $('#nombre_hito').on('change', function() {
        const selected = $(this).find('option:selected');
        if (selected.data('parroquia')) {
            $('#nombre_parroquia_hito').val(selected.data('parroquia'));
            $('#nombre_municipio_hito').val(selected.data('municipio'));
            $('#nombre_estado_hito').val(selected.data('estado'));
        }
    });

    // Cargar datos de ruta seleccionada
    $('#nombre_ruta').on('change', function() {
        const selected = $(this).find('option:selected');
        if (selected.data('municipio')) {
            $('#nombre_municipio_ruta').val(selected.data('municipio'));
            $('#nombre_estado_ruta').val(selected.data('estado'));
        }
    });

    // ============================================================
    // ENVÍO DEL FORMULARIO
    // ============================================================

    $form.on('submit', function(e) {
        e.preventDefault();

        if (!validarFormulario()) {
            return;
        }

        const formData = serializarFormulario();
        const codigoResena = formData.codigo_resena;
        const url = isEdit
            ? '/api/evaluaciones/' + encodeURIComponent(codigoResena)
            : '/api/evaluaciones';
        const method = isEdit ? 'PUT' : 'POST';

        const $submitBtn = $form.find('button[type="submit"]');
        $submitBtn.prop('disabled', true).html('<span class="spinner-border spinner-border-sm me-1"></span>Guardando...');

        $.ajax({
            url: url,
            type: method,
            contentType: 'application/json',
            data: JSON.stringify(formData),
            success: function(response) {
                showToast(isEdit ? 'Evaluación actualizada correctamente' : 'Evaluación creada correctamente', 'success');
                setTimeout(function() {
                    window.location.href = '/evaluaciones';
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
                $submitBtn.prop('disabled', false).html('<i class="fas fa-save me-1"></i>' + (isEdit ? 'Actualizar Evaluación' : 'Guardar Evaluación'));
            }
        });
    });

    // ============================================================
    // FUNCIONES AUXILIARES
    // ============================================================

    function cargarHitos() {
        $.get('/api/hitos', { page: 1, page_size: 1000 })
            .done(function(data) {
                const $select = $('#nombre_hito');
                $select.empty().append('<option value="">-- Seleccionar hito --</option>');
                data.data.forEach(h => {
                    $select.append('<option value="' + escapeHtml(h.nombre_hito) + '" data-parroquia="' + escapeHtml(h.nombre_parroquia) + '" data-municipio="' + escapeHtml(h.nombre_municipio) + '" data-estado="' + escapeHtml(h.nombre_estado) + '">' + escapeHtml(h.nombre_hito) + '</option>');
                });
            })
            .fail(function() {
                showToast('Error al cargar hitos', 'danger');
            });
    }

    function cargarRutas() {
        $.get('/api/rutas', { page: 1, page_size: 1000 })
            .done(function(data) {
                const $select = $('#nombre_ruta');
                $select.empty().append('<option value="">-- Seleccionar ruta --</option>');
                data.data.forEach(r => {
                    $select.append('<option value="' + escapeHtml(r.nombre_ruta) + '" data-municipio="' + escapeHtml(r.nombre_municipio) + '" data-estado="' + escapeHtml(r.nombre_estado) + '">' + escapeHtml(r.nombre_ruta) + '</option>');
                });
            })
            .fail(function() {
                showToast('Error al cargar rutas', 'danger');
            });
    }

    function cargarEvaluacionParaEdicion() {
        // Obtener codigo_resena del campo (readonly en edición)
        const codigoResena = $('#codigo_resena').val();
        if (!codigoResena) {
            showToast('No se pudo identificar la evaluación a editar', 'warning');
            return;
        }

        $.get('/api/evaluaciones/' + encodeURIComponent(codigoResena))
            .done(function(eval) {
                llenarFormularioConEvaluacion(eval);
            })
            .fail(function(xhr) {
                showToast('Error al cargar evaluación: ' + xhr.responseText, 'danger');
            });
    }

    function llenarFormularioConEvaluacion(eval) {
        $('#codigo_resena').val(eval.codigo_resena).prop('readonly', true);
        $('#tipo_documento').val(eval.tipo_documento);
        $('#numero_documento').val(eval.numero_documento);
        $('#calificacion').val(eval.calificacion);
        $('#indice_seguridad').val(eval.indice_seguridad);
        $('#opinion_textual').val(eval.opinion_textual || '');

        if (eval.nombre_hito) {
            $('#nombre_hito').val(eval.nombre_hito);
            $('#nombre_parroquia_hito').val(eval.nombre_parroquia_hito);
            $('#nombre_municipio_hito').val(eval.nombre_municipio_hito);
            $('#nombre_estado_hito').val(eval.nombre_estado_hito);
        } else if (eval.nombre_ruta) {
            $('#nombre_ruta').val(eval.nombre_ruta);
            $('#nombre_municipio_ruta').val(eval.nombre_municipio_ruta);
            $('#nombre_estado_ruta').val(eval.nombre_estado_ruta);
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

        // Validar XOR: Hito o Ruta, no ambos, al menos uno
        const hito = $('#nombre_hito').val();
        const ruta = $('#nombre_ruta').val();
        if (hito && ruta) {
            showToast('No pueden seleccionarse un hito y una ruta al mismo tiempo', 'warning');
            $('#nombre_hito, #nombre_ruta').addClass('is-invalid');
            valido = false;
        }
        if (!hito && !ruta) {
            showToast('Debe seleccionar ya sea un hito o una ruta', 'warning');
            $('#nombre_hito, #nombre_ruta').addClass('is-invalid');
            valido = false;
        }

        // Validar calificación 1-5
        const cal = parseInt($('#calificacion').val());
        if (isNaN(cal) || cal < 1 || cal > 5) {
            showToast('La calificación debe estar entre 1 y 5', 'warning');
            $('#calificacion').addClass('is-invalid').focus();
            valido = false;
        }

        // Validar índice seguridad 1-10
        const idx = parseInt($('#indice_seguridad').val());
        if (isNaN(idx) || idx < 1 || idx > 10) {
            showToast('El índice de seguridad debe estar entre 1 y 10', 'warning');
            $('#indice_seguridad').addClass('is-invalid').focus();
            valido = false;
        }

        if (!valido) {
            const $firstError = $form.find('.is-invalid').first();
            if ($firstError.length) {
                $('html, body').animate({ scrollTop: $firstError.offset().top - 100 }, 300);
            }
        }

        return valido;
    }

    function serializarFormulario() {
        const data = {
            codigo_resena: $('#codigo_resena').val().trim(),
            tipo_documento: $('#tipo_documento').val(),
            numero_documento: $('#numero_documento').val().trim(),
            calificacion: parseInt($('#calificacion').val()),
            indice_seguridad: parseInt($('#indice_seguridad').val()),
            opinion_textual: $('#opinion_textual').val().trim() || null
        };

        const hito = $('#nombre_hito').val();
        if (hito) {
            data.nombre_hito = hito;
            data.nombre_parroquia_hito = $('#nombre_parroquia_hito').val();
            data.nombre_municipio_hito = $('#nombre_municipio_hito').val();
            data.nombre_estado_hito = $('#nombre_estado_hito').val();
        }

        const ruta = $('#nombre_ruta').val();
        if (ruta) {
            data.nombre_ruta = ruta;
            data.nombre_municipio_ruta = $('#nombre_municipio_ruta').val();
            data.nombre_estado_ruta = $('#nombre_estado_ruta').val();
        }

        return data;
    }

    // Limpiar validación al escribir
    $form.find('input, select, textarea').on('input change', function() {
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