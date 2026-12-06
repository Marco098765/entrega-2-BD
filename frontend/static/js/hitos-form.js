// frontend/static/js/hitos-form.js
// Lógica para el formulario de crear/editar hitos

$(document).ready(function() {
    const $form = $('#form-hito');
    const modo = $form.find('input[name="modo"]').val();
    const isEdit = modo === 'editar';

    // ============================================================
    // INICIALIZACIÓN
    // ============================================================

    // Cargar estados
    cargarEstados();

    // Si es edición, cargar datos del hito
    if (isEdit) {
        cargarHitoParaEdicion();
    }

    // Configurar toggle de libre_acceso
    $('#libre_acceso').on('change', function() {
        toggleHorariosSection($(this).is(':checked'));
    });
    // Estado inicial
    toggleHorariosSection($('#libre_acceso').is(':checked'));

    // Eventos para horarios
    $('#btn-agregar-horario').on('click', agregarHorario);
    $(document).on('click', '.btn-eliminar-horario', function() {
        const $container = $('#horarios-container');
        if ($container.find('.horario-item').length > 1) {
            $(this).closest('.horario-item').remove();
        } else {
            showToast('Debe haber al menos un horario cuando no es libre acceso', 'warning');
        }
    });

    // Validar hora_cierre > hora_apertura en horarios
    $(document).on('change', 'input[name="horarios[][hora_cierre]"]', function() {
        const $item = $(this).closest('.horario-item');
        const apertura = $item.find('input[name="horarios[][hora_apertura]"]').val();
        const cierre = $(this).val();
        if (apertura && cierre && cierre <= apertura) {
            showToast('La hora de cierre debe ser posterior a la de apertura', 'warning');
            $(this).val('');
        }
    });

    // Eventos para categorías
    $('#btn-agregar-categoria').on('click', function() {
        const $input = $('input[name="categoria_otra"]');
        const valor = $input.val().trim();
        if (valor) {
            // Verificar si ya existe
            if ($('#categorias-container input[value="' + escapeHtml(valor) + '"]').length === 0) {
                const id = 'cat_' + valor.replace(/\s+/g, '_').toLowerCase();
                $('#categorias-container').append(`
                    <div class="col-md-3 mb-2">
                        <div class="form-check">
                            <input class="form-check-input" type="checkbox" name="categorias" value="${escapeHtml(valor)}" id="${id}" checked>
                            <label class="form-check-label" for="${id}">${escapeHtml(valor)}</label>
                        </div>
                    </div>
                `);
                $input.val('');
            } else {
                showToast('Esa categoría ya está en la lista', 'info');
            }
        }
    });

    // Eventos para anclajes AR
    $('#btn-agregar-anclaje').on('click', agregarAnclaje);
    $(document).on('click', '.btn-eliminar-anclaje', function() {
        $(this).closest('.anclaje-item').remove();
    });

    // Validaciones numéricas para anclajes
    $(document).on('change', '.anclaje-item input[type="number"]', function() {
        const $input = $(this);
        const min = parseFloat($input.attr('min'));
        const max = parseFloat($input.attr('max'));
        const val = parseFloat($input.val());
        
        if (!isNaN(min) && val < min) {
            showToast('Valor mínimo: ' + min, 'warning');
            $input.val(min);
        }
        if (!isNaN(max) && val > max) {
            showToast('Valor máximo: ' + max, 'warning');
            $input.val(max);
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
        const url = isEdit 
            ? '/api/hitos/' + encodeURIComponent(formData.nombre_hito_original) + '/' + encodeURIComponent(formData.nombre_parroquia_original) + '/' + encodeURIComponent(formData.nombre_municipio_original) + '/' + encodeURIComponent(formData.nombre_estado_original)
            : '/api/hitos';
        const method = isEdit ? 'PUT' : 'POST';

        const $submitBtn = $form.find('button[type="submit"]');
        $submitBtn.prop('disabled', true).html('<span class="spinner-border spinner-border-sm me-1"></span>Guardando...');

        $.ajax({
            url: url,
            type: method,
            contentType: 'application/json',
            data: JSON.stringify(formData),
            success: function(response) {
                showToast(isEdit ? 'Hito actualizado correctamente' : 'Hito creado correctamente', 'success');
                setTimeout(function() {
                    window.location.href = '/hitos';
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
                $submitBtn.prop('disabled', false).html('<i class="fas fa-save me-1"></i>' + (isEdit ? 'Actualizar Hito' : 'Crear Hito'));
            }
        });
    });

    // ============================================================
    // FUNCIONES AUXILIARES
    // ============================================================

    function cargarEstados() {
        $.get('/api/estados')
            .done(function(data) {
                const $select = $('#nombre_estado');
                $select.empty().append('<option value="">Seleccione...</option>');
                data.forEach(e => $select.append('<option value="' + escapeHtml(e.nombre_estado) + '">' + escapeHtml(e.nombre_estado) + '</option>'));
            })
            .fail(function() {
                showToast('Error al cargar estados', 'danger');
            });
    }

    function cargarMunicipios(estado, municipioSeleccionado) {
        const $select = $('#nombre_municipio');
        $select.empty().append('<option value="">Seleccione...</option>').prop('disabled', !estado);
        $('#nombre_parroquia').empty().append('<option value="">Seleccione...</option>').prop('disabled', true);
        
        if (estado) {
            $.get('/api/municipios', { estado: estado })
                .done(function(data) {
                    data.forEach(m => $select.append('<option value="' + escapeHtml(m.nombre_municipio) + '">' + escapeHtml(m.nombre_municipio) + '</option>'));
                    if (municipioSeleccionado) {
                        $select.val(municipioSeleccionado).trigger('change');
                    }
                });
        }
    }

    function cargarParroquias(estado, municipio, parroquiaSeleccionada) {
        const $select = $('#nombre_parroquia');
        $select.empty().append('<option value="">Seleccione...</option>').prop('disabled', !(estado && municipio));
        
        if (estado && municipio) {
            $.get('/api/parroquias', { estado: estado, municipio: municipio })
                .done(function(data) {
                    data.forEach(p => $select.append('<option value="' + escapeHtml(p.nombre_parroquia) + '">' + escapeHtml(p.nombre_parroquia) + '</option>'));
                    if (parroquiaSeleccionada) {
                        $select.val(parroquiaSeleccionada);
                    }
                });
        }
    }

    function cargarHitoParaEdicion() {
        const nombre_hito = $form.find('input[name="nombre_hito_original"]').val();
        const nombre_parroquia = $form.find('input[name="nombre_parroquia_original"]').val();
        const nombre_municipio = $form.find('input[name="nombre_municipio_original"]').val();
        const nombre_estado = $form.find('input[name="nombre_estado_original"]').val();

        $.get('/api/hitos/' + encodeURIComponent(nombre_hito) + '/' + encodeURIComponent(nombre_parroquia) + '/' + encodeURIComponent(nombre_municipio) + '/' + encodeURIComponent(nombre_estado))
            .done(function(hito) {
                // Llenar campos
                $('#nombre_hito').val(hito.nombre_hito);
                $('#descripcion').val(hito.descripcion || '');
                $('#latitud').val(hito.latitud);
                $('#longitud').val(hito.longitud);
                $('#elevacion').val(hito.elevacion);
                $('#estado_operativo').val(hito.estado_operativo);
                $('#estado_conservacion').val(hito.estado_conservacion);
                $('#libre_acceso').prop('checked', hito.libre_acceso).trigger('change');
                
                // Cargar delimitación en cascada
                $('#nombre_estado').val(hito.nombre_estado).trigger('change');
                // Los municipios y parroquias se cargarán via eventos change
                
                // Esperar a que se carguen y seleccionar
                const checkMunicipio = setInterval(function() {
                    if ($('#nombre_municipio option[value="' + hito.nombre_municipio + '"]').length) {
                        $('#nombre_municipio').val(hito.nombre_municipio).trigger('change');
                        clearInterval(checkMunicipio);
                        
                        const checkParroquia = setInterval(function() {
                            if ($('#nombre_parroquia option[value="' + hito.nombre_parroquia + '"]').length) {
                                $('#nombre_parroquia').val(hito.nombre_parroquia);
                                clearInterval(checkParroquia);
                            }
                        }, 100);
                    }
                }, 100);
            })
            .fail(function(xhr) {
                showToast('Error al cargar hito: ' + xhr.responseText, 'danger');
            });
    }

    function toggleHorariosSection(esLibreAcceso) {
        const $section = $('#seccion-horarios');
        const $help = $('#libre-acceso-help');
        
        if (esLibreAcceso) {
            $section.hide();
            $help.html('<i class="fas fa-info-circle me-1"></i>El hito no tendrá horarios (acceso libre 24/7).');
        } else {
            $section.show();
            $help.html('<i class="fas fa-exclamation-triangle me-1"></i>Debe definir al menos un horario cuando no es libre acceso.');
        }
    }

    function agregarHorario() {
        const $container = $('#horarios-container');
        const index = $container.find('.horario-item').length;
        
        $container.append(`
            <div class="horario-item row g-2 mb-2 align-items-end">
                <div class="col-md-3">
                    <label class="form-label">Día</label>
                    <select class="form-select" name="horarios[][dia_semana]" required>
                        <option value="lunes">Lunes</option>
                        <option value="martes">Martes</option>
                        <option value="miercoles">Miércoles</option>
                        <option value="jueves">Jueves</option>
                        <option value="viernes">Viernes</option>
                        <option value="sabado">Sábado</option>
                        <option value="domingo">Domingo</option>
                    </select>
                </div>
                <div class="col-md-3">
                    <label class="form-label">Apertura</label>
                    <input type="time" class="form-control" name="horarios[][hora_apertura]" required value="08:00">
                </div>
                <div class="col-md-3">
                    <label class="form-label">Cierre</label>
                    <input type="time" class="form-control" name="horarios[][hora_cierre]" required value="18:00">
                </div>
                <div class="col-md-3 d-flex align-items-end">
                    <button type="button" class="btn btn-outline-danger btn-eliminar-horario w-100">
                        <i class="fas fa-trash"></i>
                    </button>
                </div>
            </div>
        `);
    }

    function agregarAnclaje() {
        const $container = $('#anclajes-container');
        const index = $container.find('.anclaje-item').length + 1;
        
        $container.append(`
            <div class="anclaje-item card mb-3">
                <div class="card-body">
                    <div class="d-flex justify-content-between align-items-center mb-2">
                        <h6 class="mb-0">Punto de Anclaje #${index}</h6>
                        <button type="button" class="btn btn-outline-danger btn-sm btn-eliminar-anclaje">
                            <i class="fas fa-trash"></i>
                        </button>
                    </div>
                    <div class="row g-3">
                        <div class="col-md-2">
                            <label class="form-label">N°</label>
                            <input type="number" class="form-control" name="anclajes[][nro_anclaje]" min="1" required value="${index}">
                        </div>
                        <div class="col-md-3">
                            <label class="form-label">Latitud</label>
                            <input type="number" class="form-control" name="anclajes[][latitud]" step="0.000001" min="-90" max="90" required>
                        </div>
                        <div class="col-md-3">
                            <label class="form-label">Longitud</label>
                            <input type="number" class="form-control" name="anclajes[][longitud]" step="0.000001" min="-180" max="180" required>
                        </div>
                        <div class="col-md-2">
                            <label class="form-label">Altitud</label>
                            <input type="number" class="form-control" name="anclajes[][altitud]" step="0.01" required>
                        </div>
                        <div class="col-md-2">
                            <label class="form-label">Azimut</label>
                            <input type="number" class="form-control" name="anclajes[][azimut]" step="0.01" min="0" max="359.99" required>
                        </div>
                    </div>
                    <div class="row g-3 mt-2">
                        <div class="col-md-2">
                            <label class="form-label">Inclinación</label>
                            <input type="number" class="form-control" name="anclajes[][inclinacion]" step="0.01" min="-90" max="90" required>
                        </div>
                        <div class="col-md-2">
                            <label class="form-label">Rotación</label>
                            <input type="number" class="form-control" name="anclajes[][rotacion]" step="0.01" min="0" max="359.99" required>
                        </div>
                        <div class="col-md-3">
                            <label class="form-label">Recurso 3D</label>
                            <input type="text" class="form-control" name="anclajes[][id_recurso_3d]" maxlength="100" required placeholder="modelo_001">
                        </div>
                        <div class="col-md-2">
                            <label class="form-label">Radio (m)</label>
                            <input type="number" class="form-control" name="anclajes[][radio_activacion_m]" step="0.01" min="0.01" required value="5.0">
                        </div>
                        <div class="col-md-2">
                            <label class="form-label">Escala</label>
                            <input type="number" class="form-control" name="anclajes[][escala]" step="0.001" min="0.001" required value="1.0">
                        </div>
                        <div class="col-md-1 d-flex align-items-end">
                            <button type="button" class="btn btn-outline-danger btn-eliminar-anclaje w-100">
                                <i class="fas fa-trash"></i>
                            </button>
                        </div>
                    </div>
                </div>
            </div>
        `);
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

        // Validar al menos una categoría
        if ($('input[name="categorias"]:checked').length === 0) {
            showToast('Debe seleccionar al menos una categoría (RN-05)', 'warning');
            $('#categorias-container').find('.form-check-input').first().focus();
            valido = false;
        }

        // Validar horarios si no es libre acceso
        if (!$('#libre_acceso').is(':checked')) {
            const $horarios = $('#horarios-container .horario-item');
            if ($horarios.length === 0) {
                showToast('Debe agregar al menos un horario (RN-07)', 'warning');
                valido = false;
            } else {
                $horarios.each(function() {
                    const $item = $(this);
                    const apertura = $item.find('input[name="horarios[][hora_apertura]"]').val();
                    const cierre = $item.find('input[name="horarios[][hora_cierre]"]').val();
                    if (!apertura || !cierre || cierre <= apertura) {
                        showToast('Horarios inválidos: cierre debe ser posterior a apertura', 'warning');
                        valido = false;
                    }
                });
            }
        }

        // Validar coordenadas
        const lat = parseFloat($('#latitud').val());
        const lon = parseFloat($('#longitud').val());
        if (isNaN(lat) || lat < -90 || lat > 90) {
            showToast('Latitud inválida (entre -90 y 90)', 'warning');
            $('#latitud').addClass('is-invalid').focus();
            valido = false;
        }
        if (isNaN(lon) || lon < -180 || lon > 180) {
            showToast('Longitud inválida (entre -180 y 180)', 'warning');
            $('#longitud').addClass('is-invalid').focus();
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
            nombre_hito: $('#nombre_hito').val().trim(),
            nombre_parroquia: $('#nombre_parroquia').val(),
            nombre_municipio: $('#nombre_municipio').val(),
            nombre_estado: $('#nombre_estado').val(),
            descripcion: $('#descripcion').val().trim() || null,
            estado_operativo: $('#estado_operativo').val(),
            libre_acceso: $('#libre_acceso').is(':checked'),
            estado_conservacion: $('#estado_conservacion').val(),
            latitud: parseFloat($('#latitud').val()),
            longitud: parseFloat($('#longitud').val()),
            elevacion: parseFloat($('#elevacion').val()),
            categorias: [],
            horarios: [],
            anclajes: []
        };

        // Categorías
        $('input[name="categorias"]:checked').each(function() {
            data.categorias.push($(this).val());
        });

        // Horarios (solo si no es libre acceso)
        if (!data.libre_acceso) {
            $('#horarios-container .horario-item').each(function() {
                const $item = $(this);
                data.horarios.push({
                    dia_semana: $item.find('select[name="horarios[][dia_semana]"]').val(),
                    hora_apertura: $item.find('input[name="horarios[][hora_apertura]"]').val(),
                    hora_cierre: $item.find('input[name="horarios[][hora_cierre]"]').val()
                });
            });
        }

        // Anclajes AR
        $('#anclajes-container .anclaje-item').each(function() {
            const $item = $(this);
            data.anclajes.push({
                nro_anclaje: parseInt($item.find('input[name="anclajes[][nro_anclaje]"]').val()),
                latitud: parseFloat($item.find('input[name="anclajes[][latitud]"]').val()),
                longitud: parseFloat($item.find('input[name="anclajes[][longitud]"]').val()),
                altitud: parseFloat($item.find('input[name="anclajes[][altitud]"]').val()),
                azimut: parseFloat($item.find('input[name="anclajes[][azimut]"]').val()),
                inclinacion: parseFloat($item.find('input[name="anclajes[][inclinacion]"]').val()),
                rotacion: parseFloat($item.find('input[name="anclajes[][rotacion]"]').val()),
                id_recurso_3d: $item.find('input[name="anclajes[][id_recurso_3d]"]').val(),
                radio_activacion_m: parseFloat($item.find('input[name="anclajes[][radio_activacion_m]"]').val()),
                escala: parseFloat($item.find('input[name="anclajes[][escala]"]').val())
            });
        });

        // Si es edición, agregar claves originales
        if (isEdit) {
            data.nombre_hito_original = $form.find('input[name="nombre_hito_original"]').val();
            data.nombre_parroquia_original = $form.find('input[name="nombre_parroquia_original"]').val();
            data.nombre_municipio_original = $form.find('input[name="nombre_municipio_original"]').val();
            data.nombre_estado_original = $form.find('input[name="nombre_estado_original"]').val();
        }

        return data;
    }
});