// frontend/static/js/main.js
// Funciones globales y utilidades para RutasVenezuela

(function() {
    'use strict';

    // ============================================================
    // UTILIDADES
    // ============================================================

    /**
     * Escapa HTML para prevenir XSS
     */
    window.escapeHtml = function(text) {
        if (text === null || text === undefined) return '';
        const map = {
            '&': '&amp;',
            '<': '&lt;',
            '>': '&gt;',
            '"': '&quot;',
            "'": '&#039;'
        };
        return text.toString().replace(/[&<>"']/g, m => map[m]);
    };

    /**
     * Formatea un número con separadores de miles
     */
    window.formatNumber = function(num, decimals = 0) {
        if (num === null || num === undefined) return '';
        return Number(num).toLocaleString('es-VE', {
            minimumFractionDigits: decimals,
            maximumFractionDigits: decimals
        });
    };

    /**
     * Formatea una coordenada
     */
    window.formatCoord = function(coord, decimals = 6) {
        if (coord === null || coord === undefined) return '';
        return parseFloat(coord).toFixed(decimals);
    };

    /**
     * Muestra un toast de notificación
     */
    window.showToast = function(message, type = 'info') {
        const alertHtml = `
            <div class="toast align-items-center text-white bg-${type} border-0" role="alert" aria-live="assertive" aria-atomic="true">
                <div class="d-flex">
                    <div class="toast-body">${escapeHtml(message)}</div>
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
    };

    /**
     * Realiza una petición AJAX con manejo de errores estándar
     */
    window.apiRequest = function(url, options = {}) {
        const defaults = {
            headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json'
            }
        };
        const settings = $.extend(true, {}, defaults, options);
        if (settings.data && typeof settings.data === 'object') {
            settings.data = JSON.stringify(settings.data);
        }
        return $.ajax(url, settings);
    };

    /**
     * Valida un formulario y muestra errores
     */
    window.validateForm = function(formSelector, rules) {
        const $form = $(formSelector);
        let isValid = true;
        
        $form.find('[data-validate]').each(function() {
            const $field = $(this);
            const rule = $field.data('validate');
            const value = $field.val();
            
            $field.removeClass('is-invalid');
            $field.siblings('.invalid-feedback').remove();
            
            if (rule.required && (!value || value.trim() === '')) {
                $field.addClass('is-invalid');
                $field.after('<div class="invalid-feedback">Este campo es obligatorio</div>');
                isValid = false;
            } else if (rule.minLength && value.length < rule.minLength) {
                $field.addClass('is-invalid');
                $field.after('<div class="invalid-feedback">Mínimo ' + rule.minLength + ' caracteres</div>');
                isValid = false;
            } else if (rule.pattern && !rule.pattern.test(value)) {
                $field.addClass('is-invalid');
                $field.after('<div class="invalid-feedback">Formato inválido</div>');
                isValid = false;
            }
        });
        
        return isValid;
    };

    /**
     * Serializa un formulario a objeto
     */
    window.serializeForm = function(formSelector) {
        const $form = $(formSelector);
        const data = {};
        $form.serializeArray().forEach(field => {
            if (field.name.endsWith('[]')) {
                const key = field.name.slice(0, -2);
                if (!data[key]) data[key] = [];
                data[key].push(field.value);
            } else {
                data[field.name] = field.value;
            }
        });
        return data;
    };

    // ============================================================
    // INICIALIZACIÓN GLOBAL
    // ============================================================
    
    $(document).ready(function() {
        // Activar tooltips de Bootstrap
        const tooltipTriggerList = [].slice.call(document.querySelectorAll('[data-bs-toggle="tooltip"]'));
        tooltipTriggerList.map(function(tooltipTriggerEl) {
            return new bootstrap.Tooltip(tooltipTriggerEl);
        });

        // Activar popovers de Bootstrap
        const popoverTriggerList = [].slice.call(document.querySelectorAll('[data-bs-toggle="popover"]'));
        popoverTriggerList.map(function(popoverTriggerEl) {
            return new bootstrap.Popover(popoverTriggerEl);
        });

        // Auto-cerrar alertas después de 5 segundos
        $('.alert-dismissible').each(function() {
            const $alert = $(this);
            setTimeout(function() {
                $alert.alert('close');
            }, 5000);
        });

        // Confirmación genérica para botones con data-confirm
        $(document).on('click', '[data-confirm]', function(e) {
            const message = $(this).data('confirm') || '¿Está seguro?';
            if (!confirm(message)) {
                e.preventDefault();
                return false;
            }
        });

        // Indicador de conexión (simulado)
        $('#connection-status').removeClass('text-success text-danger')
            .addClass('text-success');
        $('#connection-text').text('Conectado');
    });

    // ============================================================
    // FUNCIONES ESPECÍFICAS PARA HITOS
    // ============================================================

    /**
     * Carga las opciones de delimitación (estado -> municipio -> parroquia)
     */
    window.cargarDelimitacion = function($estadoSelect, $municipioSelect, $parroquiaSelect, valoresIniciales = {}) {
        // Cargar estados
        apiRequest('/api/estados')
            .done(function(estados) {
                $estadoSelect.empty().append('<option value="">Seleccione estado</option>');
                estados.forEach(e => {
                    $estadoSelect.append('<option value="' + escapeHtml(e.nombre_estado) + '">' + escapeHtml(e.nombre_estado) + '</option>');
                });
                if (valoresIniciales.estado) {
                    $estadoSelect.val(valoresIniciales.estado).trigger('change');
                }
            })
            .fail(function() {
                showToast('Error al cargar estados', 'danger');
            });

        // Evento cambio estado
        $estadoSelect.off('change.delimitacion').on('change.delimitacion', function() {
            const estado = $(this).val();
            $municipioSelect.empty().append('<option value="">Seleccione municipio</option>').prop('disabled', !estado);
            $parroquiaSelect.empty().append('<option value="">Seleccione parroquia</option>').prop('disabled', true);
            
            if (estado) {
                apiRequest('/api/municipios', { data: { estado: estado } })
                    .done(function(municipios) {
                        municipios.forEach(m => {
                            $municipioSelect.append('<option value="' + escapeHtml(m.nombre_municipio) + '">' + escapeHtml(m.nombre_municipio) + '</option>');
                        });
                        if (valoresIniciales.municipio) {
                            $municipioSelect.val(valoresIniciales.municipio).trigger('change');
                        }
                    });
            }
        });

        // Evento cambio municipio
        $municipioSelect.off('change.delimitacion').on('change.delimitacion', function() {
            const estado = $estadoSelect.val();
            const municipio = $(this).val();
            $parroquiaSelect.empty().append('<option value="">Seleccione parroquia</option>').prop('disabled', !municipio);
            
            if (municipio && estado) {
                apiRequest('/api/parroquias', { data: { estado: estado, municipio: municipio } })
                    .done(function(parroquias) {
                        parroquias.forEach(p => {
                            $parroquiaSelect.append('<option value="' + escapeHtml(p.nombre_parroquia) + '">' + escapeHtml(p.nombre_parroquia) + '</option>');
                        });
                        if (valoresIniciales.parroquia) {
                            $parroquiaSelect.val(valoresIniciales.parroquia);
                        }
                    });
            }
        });
    };

    /**
     * Valida coordenadas (latitud/longitud)
     */
    window.validarCoordenadas = function(lat, lon) {
        const latNum = parseFloat(lat);
        const lonNum = parseFloat(lon);
        
        if (isNaN(latNum) || isNaN(lonNum)) {
            return { valido: false, error: 'Coordenadas deben ser números' };
        }
        
        if (latNum < -90 || latNum > 90) {
            return { valido: false, error: 'Latitud debe estar entre -90 y 90' };
        }
        
        if (lonNum < -180 || lonNum > 180) {
            return { valido: false, error: 'Longitud debe estar entre -180 y 180' };
        }
        
        return { valido: true };
    };

})();