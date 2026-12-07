// frontend/static/js/credenciales-form.js
// Lógica para el formulario de credenciales digitales

$(document).ready(function() {
    const modo = $('input[name="modo"]').val();
    const $form = $('#form-credencial');
    
    // Referencias a paneles
    const $panelHito = $('#panel-hito');
    const $panelComercio = $('#panel-comercio');
    const $panelGuia = $('#panel-guia');
    
    // Radio buttons de tipo
    const $tipoHito = $('#tipo_hito');
    const $tipoComercio = $('#tipo_comercio');
    const $tipoGuia = $('#tipo_guia');
    
    // Selects de delimitación para hito
    const $estadoHito = $('#nombre_estado_hito');
    const $municipioHito = $('#nombre_municipio_hito');
    const $parroquiaHito = $('#nombre_parroquia_hito');
    
    // Inicializar: mostrar panel según tipo preseleccionado
    function mostrarPanelTipo() {
        if ($tipoHito.is(':checked')) {
            $panelHito.show();
            $panelComercio.hide();
            $panelGuia.hide();
        } else if ($tipoComercio.is(':checked')) {
            $panelHito.hide();
            $panelComercio.show();
            $panelGuia.hide();
        } else if ($tipoGuia.is(':checked')) {
            $panelHito.hide();
            $panelComercio.hide();
            $panelGuia.show();
        } else {
            $panelHito.hide();
            $panelComercio.hide();
            $panelGuia.hide();
        }
    }
    
    // Event listeners para radio buttons
    $('input[name="tipo_credencial"]').on('change', function() {
        mostrarPanelTipo();
        validarCamposRequeridos();
    });
    
    // Cargar estados para hito
    function cargarEstadosHito() {
        $.get('/api/estados', function(data) {
            $estadoHito.empty().append('<option value="">Seleccione...</option>');
            data.forEach(e => $estadoHito.append('<option value="' + escapeHtml(e.nombre_estado) + '">' + escapeHtml(e.nombre_estado) + '</option>'));
            
            // Si estamos editando, seleccionar el estado guardado
            if (modo === 'editar' && $estadoHito.data('selected')) {
                $estadoHito.val($estadoHito.data('selected')).trigger('change');
            }
        }).fail(function() {
            console.warn('No se pudieron cargar los estados para hito');
        });
    }
    
    // Cargar municipios al cambiar estado (hito)
    $estadoHito.on('change', function() {
        const estado = $(this).val();
        $municipioHito.empty().append('<option value="">Seleccione...</option>').prop('disabled', !estado);
        $parroquiaHito.empty().append('<option value="">Seleccione...</option>').prop('disabled', true);
        
        if (estado) {
            $.get('/api/municipios', { estado: estado }, function(data) {
                data.forEach(m => $municipioHito.append('<option value="' + escapeHtml(m.nombre_municipio) + '">' + escapeHtml(m.nombre_municipio) + '</option>'));
                
                // Si estamos editando, seleccionar el municipio guardado
                if (modo === 'editar' && $municipioHito.data('selected')) {
                    $municipioHito.val($municipioHito.data('selected')).trigger('change');
                }
            });
        }
    });
    
    // Cargar parroquias al cambiar municipio (hito)
    $municipioHito.on('change', function() {
        const estado = $estadoHito.val();
        const municipio = $(this).val();
        $parroquiaHito.empty().append('<option value="">Seleccione...</option>').prop('disabled', !municipio);
        
        if (municipio && estado) {
            $.get('/api/parroquias', { estado: estado, municipio: municipio }, function(data) {
                data.forEach(p => $parroquiaHito.append('<option value="' + escapeHtml(p.nombre_parroquia) + '">' + escapeHtml(p.nombre_parroquia) + '</option>'));
                
                // Si estamos editando, seleccionar la parroquia guardada
                if (modo === 'editar' && $parroquiaHito.data('selected')) {
                    $parroquiaHito.val($parroquiaHito.data('selected'));
                }
            });
        }
    });
    
    // Inicializar carga de estados
    cargarEstadosHito();
    
    // Mostrar panel inicial
    mostrarPanelTipo();
    
    // Si modo editar, preseleccionar datos guardados
    if (modo === 'editar') {
        // Guardar valores para seleccionar después de cargar opciones
        if (window.credencialData) {
            const c = window.credencialData;
            if (c.hito_id) {
                $tipoHito.prop('checked', true);
                $estadoHito.data('selected', c.nombre_estado_hito);
                $municipioHito.data('selected', c.nombre_municipio_hito);
                $parroquiaHito.data('selected', c.nombre_parroquia_hito);
            } else if (c.rif_comercio) {
                $tipoComercio.prop('checked', true);
            } else if (c.nro_rtn_guia) {
                $tipoGuia.prop('checked', true);
            }
            mostrarPanelTipo();
        }
    }
    
    // Validar campos requeridos según tipo seleccionado
    function validarCamposRequeridos() {
        const requiredFields = [];
        
        if ($tipoHito.is(':checked')) {
            requiredFields.push('#hito_id', '#nombre_estado_hito', '#nombre_municipio_hito', '#nombre_parroquia_hito');
        } else if ($tipoComercio.is(':checked')) {
            requiredFields.push('#rif_comercio');
        } else if ($tipoGuia.is(':checked')) {
            requiredFields.push('#nro_rtn_guia', '#codigo_licencia_guia');
        }
        
        // Remover required de todos los campos de tipo
        $('#panel-hito input, #panel-hito select, #panel-comercio input, #panel-guia input').prop('required', false);
        
        // Agregar required a los campos del tipo seleccionado
        requiredFields.forEach(sel => $(sel).prop('required', true));
    }
    
    // Validar al cambiar tipo
    $('input[name="tipo_credencial"]').on('change', validarCamposRequeridos);
    
    // Validación del formulario antes de enviar (AJAX)
    $form.on('submit', function(e) {
        e.preventDefault(); // Siempre prevenir envío estándar
        
        let valido = true;
        let primerInvalido = null;
        
        // Validar campos requeridos estándar
        $form.find('[required]').each(function() {
            if (!$(this).val()) {
                $(this).addClass('is-invalid');
                valido = false;
                if (!primerInvalido) primerInvalido = $(this);
            } else {
                $(this).removeClass('is-invalid');
            }
        });
        
        // Validar que se haya seleccionado un tipo
        if (!$('input[name="tipo_credencial"]:checked').length) {
            $('input[name="tipo_credencial"]').addClass('is-invalid');
            valido = false;
            if (!primerInvalido) primerInvalido = $('input[name="tipo_credencial"]').first();
        } else {
            $('input[name="tipo_credencial"]').removeClass('is-invalid');
        }
        
        // Validar monto >= 0
        const monto = parseFloat($('#monto').val());
        if (isNaN(monto) || monto < 0) {
            $('#monto').addClass('is-invalid');
            valido = false;
            if (!primerInvalido) primerInvalido = $('#monto');
        }
        
        // Validar beneficiarios >= 1
        const beneficiarios = parseInt($('#beneficiarios').val());
        if (isNaN(beneficiarios) || beneficiarios < 1) {
            $('#beneficiarios').addClass('is-invalid');
            valido = false;
            if (!primerInvalido) primerInvalido = $('#beneficiarios');
        }
        
        if (!valido) {
            if (primerInvalido) {
                primerInvalido.focus();
            }
            mostrarAlerta('Por favor complete todos los campos requeridos', 'warning');
            return;
        }
        
        // Preparar datos para envío AJAX
        const formData = {
            codigo_verificacion: $('#codigo_verificacion').val(),
            fecha_hora_programada: $('#fecha_hora_programada').val() + ':00',
            monto: $('#monto').val(),
            beneficiarios: $('#beneficiarios').val(),
            estado: $('#estado').val(),
            activo: $('#activo').is(':checked'),
            hito_id: $('#tipo_hito').is(':checked') ? $('#hito_id').val() : null,
            nombre_parroquia_hito: $('#tipo_hito').is(':checked') ? $('#nombre_parroquia_hito').val() : null,
            nombre_municipio_hito: $('#tipo_hito').is(':checked') ? $('#nombre_municipio_hito').val() : null,
            nombre_estado_hito: $('#tipo_hito').is(':checked') ? $('#nombre_estado_hito').val() : null,
            rif_comercio: $('#tipo_comercio').is(':checked') ? $('#rif_comercio').val() : null,
            nro_rtn_guia: $('#tipo_guia').is(':checked') ? $('#nro_rtn_guia').val() : null,
            codigo_licencia_guia: $('#tipo_guia').is(':checked') ? $('#codigo_licencia_guia').val() : null,
            visitante_id: $('#visitante_id').val() ? parseInt($('#visitante_id').val()) : null
        };
        
        const url = (modo === 'editar') ? '/api/credenciales/' + $('input[name="id"]').val() : '/api/credenciales';
        const type = (modo === 'editar') ? 'PUT' : 'POST';
        
        const $submitBtn = $form.find('button[type="submit"]');
        $submitBtn.prop('disabled', true).html('<span class="spinner-border spinner-border-sm me-1"></span>Guardando...');
        
        $.ajax({
            url: url,
            type: type,
            contentType: 'application/json',
            data: JSON.stringify(formData),
            success: function() {
                mostrarAlerta('Credencial ' + (modo === 'crear' ? 'creada' : 'actualizada') + ' correctamente', 'success');
                setTimeout(function() {
                    window.location.href = '/credenciales';
                }, 1000);
            },
            error: function(xhr) {
                let msg = 'Error al guardar';
                if (xhr.responseJSON && xhr.responseJSON.detail) {
                    msg = xhr.responseJSON.detail;
                } else if (xhr.responseText) {
                    msg = xhr.responseText;
                }
                mostrarAlerta(msg, 'danger');
            },
            complete: function() {
                $submitBtn.prop('disabled', false).html('<i class="fas fa-save me-1"></i>' + (modo === 'crear' ? 'Crear Credencial' : 'Actualizar Credencial'));
            }
        });
    });
    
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