// frontend/static/js/experiencias-form.js
// Lógica para el formulario de crear/editar experiencias promocionales

$(document).ready(function() {
    const $form = $('#form-experiencia');
    const modo = $form.find('input[name="modo"]').val();
    const isEdit = modo === 'editar';

    // ============================================================
    // INICIALIZACIÓN
    // ============================================================

    // Cargar estados
    cargarEstados();

    // Si es edición, cargar datos de la experiencia
    if (isEdit) {
        cargarExperienciaParaEdicion();
    }

    // Configurar validación XOR comercio/guía
    $('#rif_comercio, #nro_rtn_guia, #codigo_licencia_guia').on('input change', function() {
        validarXORComercioGuia();
    });

    // Validación de fechas: vencimiento > activación
    $('#fecha_activacion, #fecha_vencimiento').on('change', function() {
        validarFechas();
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
            ? '/api/experiencias/' + encodeURIComponent(formData.titulo_original) + '/' + encodeURIComponent(formData.fecha_activacion_original)
            : '/api/experiencias';
        const method = isEdit ? 'PUT' : 'POST';

        const $submitBtn = $form.find('button[type="submit"]');
        $submitBtn.prop('disabled', true).html('<span class="spinner-border spinner-border-sm me-1"></span>Guardando...');

        $.ajax({
            url: url,
            type: method,
            contentType: 'application/json',
            data: JSON.stringify(formData),
            success: function(response) {
                showToast(isEdit ? 'Experiencia actualizada correctamente' : 'Experiencia creada correctamente', 'success');
                setTimeout(function() {
                    window.location.href = '/experiencias';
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
                $submitBtn.prop('disabled', false).html('<i class="fas fa-save me-1"></i>' + (isEdit ? 'Actualizar Experiencia' : 'Crear Experiencia'));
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
        $('#nombre_ruta').empty().append('<option value="">Seleccione...</option>').prop('disabled', true);
        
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

    function cargarRutas(estado, municipio, rutaSeleccionada) {
        const $select = $('#nombre_ruta');
        $select.empty().append('<option value="">Seleccione...</option>').prop('disabled', !(estado && municipio));
        
        if (estado && municipio) {
            $.get('/api/rutas', { estado: estado, municipio: municipio })
                .done(function(data) {
                    data.forEach(r => $select.append('<option value="' + escapeHtml(r.nombre_ruta) + '">' + escapeHtml(r.nombre_ruta) + '</option>'));
                    if (rutaSeleccionada) {
                        $select.val(rutaSeleccionada);
                    }
                });
        }
    }

    // Eventos cascada para selects
    $('#nombre_estado').on('change', function() {
        const estado = $(this).val();
        cargarMunicipios(estado);
        $('#nombre_ruta').empty().append('<option value="">Seleccione...</option>').prop('disabled', true);
    });

    $('#nombre_municipio').on('change', function() {
        const estado = $('#nombre_estado').val();
        const municipio = $(this).val();
        cargarRutas(estado, municipio);
    });

    function cargarExperienciaParaEdicion() {
        const titulo = $form.find('input[name="titulo_original"]').val();
        const fecha_activacion = $form.find('input[name="fecha_activacion_original"]').val();

        $.get('/api/experiencias/' + encodeURIComponent(titulo) + '/' + encodeURIComponent(fecha_activacion))
            .done(function(exp) {
                // Llenar campos
                $('#titulo').val(exp.titulo);
                $('#fecha_activacion').val(exp.fecha_activacion);
                $('#fecha_vencimiento').val(exp.fecha_vencimiento);
                $('#descripcion').val(exp.descripcion || '');
                $('#precio_total').val(exp.precio_total);
                $('#cupo_maximo').val(exp.cupo_maximo);
                $('#porcentaje_descuento').val(exp.porcentaje_descuento);
                $('#codigo_promocional').val(exp.codigo_promocional || '');
                
                // Proveedor (XOR)
                $('#rif_comercio').val(exp.rif_comercio || '');
                $('#nro_rtn_guia').val(exp.nro_rtn_guia || '');
                $('#codigo_licencia_guia').val(exp.codigo_licencia_guia || '');
                validarXORComercioGuia();
                
                // Cargar delimitación en cascada
                $('#nombre_estado').val(exp.nombre_estado).trigger('change');
                
                // Esperar a que se carguen y seleccionar
                const checkMunicipio = setInterval(function() {
                    if ($('#nombre_municipio option[value="' + exp.nombre_municipio + '"]').length) {
                        $('#nombre_municipio').val(exp.nombre_municipio).trigger('change');
                        clearInterval(checkMunicipio);
                        
                        const checkRuta = setInterval(function() {
                            if ($('#nombre_ruta option[value="' + exp.nombre_ruta + '"]').length) {
                                $('#nombre_ruta').val(exp.nombre_ruta);
                                clearInterval(checkRuta);
                            }
                        }, 100);
                    }
                }, 100);
            })
            .fail(function(xhr) {
                showToast('Error al cargar experiencia: ' + xhr.responseText, 'danger');
            });
    }

    function validarXORComercioGuia() {
        const rif = $('#rif_comercio').val().trim();
        const rtn = $('#nro_rtn_guia').val().trim();
        const licencia = $('#codigo_licencia_guia').val().trim();
        
        const tieneComercio = rif !== '';
        const tieneGuia = rtn !== '' || licencia !== '';
        
        // Limpiar validaciones previas
        $('#rif_comercio, #nro_rtn_guia, #codigo_licencia_guia').removeClass('is-invalid');
        
        if (tieneComercio && tieneGuia) {
            $('#rif_comercio, #nro_rtn_guia, #codigo_licencia_guia').addClass('is-invalid');
            return false;
        }
        if (!tieneComercio && !tieneGuia) {
            $('#rif_comercio, #nro_rtn_guia, #codigo_licencia_guia').addClass('is-invalid');
            return false;
        }
        if (tieneGuia && (rtn === '' || licencia === '')) {
            if (rtn === '') $('#nro_rtn_guia').addClass('is-invalid');
            if (licencia === '') $('#codigo_licencia_guia').addClass('is-invalid');
            return false;
        }
        return true;
    }

    function validarFechas() {
        const activacion = $('#fecha_activacion').val();
        const vencimiento = $('#fecha_vencimiento').val();
        
        $('#fecha_vencimiento').removeClass('is-invalid');
        
        if (activacion && vencimiento && vencimiento <= activacion) {
            $('#fecha_vencimiento').addClass('is-invalid');
            return false;
        }
        return true;
    }

    function validarFormulario() {
        let valido = true;
        
        // Validar campos requeridos
        $form.find(':input[required]').each(function() {
            const $field = $(this);
            if (!$field.val() || $field.val().trim() === '') {
                $field.addClass('is-invalid');
                valido = false;
            } else {
                $field.removeClass('is-invalid');
            }
        });

        // Validar XOR comercio/guía
        if (!validarXORComercioGuia()) {
            showToast('Debe especificar exactamente uno: Comercio (RIF) O Guía (RTN + Licencia), no ambos', 'warning');
            valido = false;
        }

        // Validar fechas
        if (!validarFechas()) {
            showToast('La fecha de vencimiento debe ser posterior a la de activación', 'warning');
            valido = false;
        }

        // Validar precio >= 0
        const precio = parseFloat($('#precio_total').val());
        if (isNaN(precio) || precio < 0) {
            showToast('El precio debe ser mayor o igual a 0', 'warning');
            $('#precio_total').addClass('is-invalid').focus();
            valido = false;
        }

        // Validar cupo >= 1
        const cupo = parseInt($('#cupo_maximo').val());
        if (isNaN(cupo) || cupo < 1) {
            showToast('El cupo máximo debe ser al menos 1', 'warning');
            $('#cupo_maximo').addClass('is-invalid').focus();
            valido = false;
        }

        // Validar descuento 0-100
        const descuento = parseFloat($('#porcentaje_descuento').val());
        if (isNaN(descuento) || descuento < 0 || descuento > 100) {
            showToast('El porcentaje de descuento debe estar entre 0 y 100', 'warning');
            $('#porcentaje_descuento').addClass('is-invalid').focus();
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
            titulo: $('#titulo').val().trim(),
            fecha_activacion: $('#fecha_activacion').val(),
            fecha_vencimiento: $('#fecha_vencimiento').val(),
            descripcion: $('#descripcion').val().trim() || null,
            precio_total: parseFloat($('#precio_total').val()),
            cupo_maximo: parseInt($('#cupo_maximo').val()),
            porcentaje_descuento: parseFloat($('#porcentaje_descuento').val()),
            codigo_promocional: $('#codigo_promocional').val().trim() || null,
            rif_comercio: $('#rif_comercio').val().trim() || null,
            nro_rtn_guia: $('#nro_rtn_guia').val().trim() || null,
            codigo_licencia_guia: $('#codigo_licencia_guia').val().trim() || null,
            nombre_ruta: $('#nombre_ruta').val(),
            nombre_municipio: $('#nombre_municipio').val(),
            nombre_estado: $('#nombre_estado').val()
        };

        // Si es edición, agregar claves originales
        if (isEdit) {
            data.titulo_original = $form.find('input[name="titulo_original"]').val();
            data.fecha_activacion_original = $form.find('input[name="fecha_activacion_original"]').val();
        }

        return data;
    }
});