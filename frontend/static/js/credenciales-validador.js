// frontend/static/js/credenciales-validador.js
// Lógica para el validador público de credenciales (escaneo QR)

$(document).ready(function() {
    const $codigoInput = $('#codigo-input');
    const $btnValidar = $('#btn-validar');
    const $btnEscanear = $('#btn-escanear-qr');
    const $btnDetenerEscanear = $('#btn-detener-escanear');
    const $qrContainer = $('#qr-scanner-container');
    const $qrVideo = $('#qr-video')[0];
    const $resultadoContainer = $('#resultado-container');
    const $errorContainer = $('#error-container');
    const $btnNuevaValidacion = $('#btn-nueva-validacion');
    const $btnCerrarError = $('#btn-cerrar-error');
    
    let html5QrCode = null;
    let isScanning = false;
    
    // Validar al presionar Enter
    $codigoInput.on('keypress', function(e) {
        if (e.which === 13) {
            validarCodigo();
        }
    });
    
    // Botón validar
    $btnValidar.on('click', validarCodigo);
    
    // Botón escanear QR
    $btnEscanear.on('click', function() {
        iniciarEscaneoQR();
    });
    
    // Botón detener escaneo
    $btnDetenerEscanear.on('click', function() {
        detenerEscaneoQR();
    });
    
    // Nueva validación
    $btnNuevaValidacion.on('click', function() {
        resetearValidador();
    });
    
    // Cerrar error
    $btnCerrarError.on('click', function() {
        $errorContainer.hide();
        $codigoInput.val('').focus();
    });
    
    function validarCodigo() {
        const codigo = $codigoInput.val().trim();
        if (!codigo) {
            mostrarError('Por favor ingrese un código de verificación');
            return;
        }
        
        $btnValidar.prop('disabled', true).html('<span class="spinner-border spinner-border-sm me-1"></span>Validando...');
        
        $.get('/api/credenciales/validar/' + encodeURIComponent(codigo), function(data) {
            mostrarResultado(data);
        }).fail(function(xhr) {
            const msg = xhr.responseJSON?.detail || xhr.responseText || 'Credencial no encontrada';
            mostrarError(msg);
        }).always(function() {
            $btnValidar.prop('disabled', false).html('<i class="fas fa-search me-1"></i>Validar');
        });
    }
    
    function mostrarResultado(data) {
        // Ocultar otros contenedores
        $errorContainer.hide();
        $qrContainer.hide();
        detenerEscaneoQR();
        
        // Configurar header según validez
        const $header = $('#resultado-header');
        const $badge = $('#resultado-badge');
        const $icon = $('#resultado-icon');
        const $estado = $('#resultado-estado');
        const $validez = $('#resultado-validez');
        
        if (data.valida) {
            $header.removeClass().addClass('card-header bg-success text-white');
            $badge.removeClass().addClass('badge bg-success fs-6').text('VÁLIDA');
            $icon.removeClass().addClass('fas fa-check-circle fa-2x text-success me-3');
            $estado.text('VALIDADA');
            $validez.text('Credencial válida y activa');
        } else {
            $header.removeClass().addClass('card-header bg-warning text-dark');
            $badge.removeClass().addClass('badge bg-warning text-dark fs-6').text('ADVERTENCIA');
            $icon.removeClass().addClass('fas fa-exclamation-triangle fa-2x text-warning me-3');
            $estado.text('INVÁLIDA / USADA');
            $validez.text('Credencial no válida para nuevo canje');
        }
        
        // Llenar datos
        $('#res-codigo').text(data.codigo_verificacion);
        $('#res-estado').html('<span class="badge ' + getEstadoBadgeClass(data.estado) + '">' + data.estado.charAt(0).toUpperCase() + data.estado.slice(1) + '</span>');
        $('#res-fecha-programada').text(formatearFecha(data.fecha_hora_programada));
        $('#res-fecha-canje').text(data.fecha_hora_canje ? formatearFecha(data.fecha_hora_canje) : '<span class="text-muted">No canjeada</span>');
        $('#res-monto').text('Bs. ' + parseFloat(data.monto).toFixed(2));
        $('#res-beneficiarios').text(data.beneficiarios);
        $('#res-tipo').html('<i class="fas ' + getTipoIcon(data.tipo) + ' me-1"></i>' + data.tipo.charAt(0).toUpperCase() + data.tipo.slice(1));
        $('#res-detalle').html(data.detalle || '<span class="text-muted">-</span>');
        
        // Mostrar resultado
        $resultadoContainer.show();
        
        // Scroll al resultado
        $('html, body').animate({ scrollTop: $resultadoContainer.offset().top - 20 }, 300);
    }
    
    function mostrarError(mensaje) {
        $resultadoContainer.hide();
        $qrContainer.hide();
        detenerEscaneoQR();
        
        $('#error-mensaje').text(mensaje);
        $errorContainer.show();
        
        // Scroll al error
        $('html, body').animate({ scrollTop: $errorContainer.offset().top - 20 }, 300);
    }
    
    function resetearValidador() {
        $resultadoContainer.hide();
        $errorContainer.hide();
        $codigoInput.val('').focus();
    }
    
    function getEstadoBadgeClass(estado) {
        const badges = {
            'emitido': 'bg-primary',
            'canjeado': 'bg-success',
            'cancelado': 'bg-danger',
            'vencido': 'bg-warning text-dark'
        };
        return badges[estado] || 'bg-secondary';
    }
    
    function getTipoIcon(tipo) {
        const icons = {
            'hito': 'fa-landmark text-primary',
            'comercio': 'fa-store text-success',
            'guia': 'fa-user-tie text-info'
        };
        return icons[tipo] || 'fa-question text-secondary';
    }
    
    function formatearFecha(fechaStr) {
        if (!fechaStr) return '-';
        const fecha = new Date(fechaStr);
        return fecha.toLocaleString('es-VE', { 
            year: 'numeric', month: '2-digit', day: '2-digit',
            hour: '2-digit', minute: '2-digit', second: '2-digit'
        });
    }
    
    // Escaneo QR con html5-qrcode
    function iniciarEscaneoQR() {
        if (isScanning) return;
        
        $qrContainer.show();
        $btnEscanear.hide();
        $errorContainer.hide();
        $resultadoContainer.hide();
        
        html5QrCode = new Html5Qrcode("qr-video");
        
        const config = { fps: 10, qrbox: { width: 250, height: 250 } };
        
        html5QrCode.start(
            { facingMode: "environment" },
            config,
            onScanSuccess,
            onScanFailure
        ).then(() => {
            isScanning = true;
        }).catch(err => {
            console.error("Error iniciando escáner:", err);
            mostrarError("No se pudo acceder a la cámara: " + err);
            detenerEscaneoQR();
        });
    }
    
    function detenerEscaneoQR() {
        if (!isScanning || !html5QrCode) return;
        
        html5QrCode.stop().then(() => {
            isScanning = false;
            html5QrCode = null;
            $qrContainer.hide();
            $btnEscanear.show();
        }).catch(err => {
            console.error("Error deteniendo escáner:", err);
            $qrContainer.hide();
            $btnEscanear.show();
        });
    }
    
    function onScanSuccess(decodedText, decodedResult) {
        // Detener escaneo tras éxito
        detenerEscaneoQR();
        
        // Llenar input y validar
        $codigoInput.val(decodedText);
        validarCodigo();
    }
    
    function onScanFailure(error) {
        // Ignorar errores de escaneo (son normales mientras no detecta QR)
        // console.warn("QR scan failed:", error);
    }
    
    // Limpiar al recargar página
    $(window).on('beforeunload', function() {
        if (isScanning && html5QrCode) {
            html5QrCode.stop().catch(() => {});
        }
    });
});