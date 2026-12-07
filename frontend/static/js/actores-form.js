// frontend/static/js/actores-form.js
// Lógica para formulario de actores (crear/editar)

document.addEventListener('DOMContentLoaded', () => {
    inicializarFormulario();
    if (document.getElementById('nombre_parroquia')) {
        cargarEstados();
    }
});

function inicializarFormulario() {
    const form = document.getElementById('form-actor');
    const tipo = document.querySelector('input[name="tipo"]').value;
    const modo = document.querySelector('input[name="modo"]').value;
    
    // Toggle password visibility
    const toggleBtn = document.getElementById('toggle-password');
    if (toggleBtn) {
        toggleBtn.addEventListener('click', () => {
            const passwordInput = document.getElementById('password');
            const type = passwordInput.type === 'password' ? 'text' : 'password';
            passwordInput.type = type;
            toggleBtn.innerHTML = type === 'password' ? '<i class="fas fa-eye"></i>' : '<i class="fas fa-eye-slash"></i>';
        });
    }

    // Validación de confirmación de contraseña
    const passwordInput = document.getElementById('password');
    const passwordConfirmInput = document.getElementById('password_confirm');
    if (passwordInput && passwordConfirmInput) {
        passwordConfirmInput.addEventListener('input', () => {
            if (passwordInput.value !== passwordConfirmInput.value) {
                passwordConfirmInput.setCustomValidity('Las contraseñas no coinciden');
            } else {
                passwordConfirmInput.setCustomValidity('');
            }
        });
    }

    // Submit del formulario
    form.addEventListener('submit', async (e) => {
        e.preventDefault();
        if (!form.checkValidity()) {
            form.classList.add('was-validated');
            return;
        }

        const submitBtn = form.querySelector('button[type="submit"]');
        const originalHtml = submitBtn.innerHTML;
        submitBtn.disabled = true;
        submitBtn.innerHTML = '<span class="spinner-border spinner-border-sm me-2" role="status"></span>Guardando...';

        try {
            const formData = new FormData(form);
            const data = {};
            for (const [key, value] of formData.entries()) {
                // Convertir valores
                if (key === 'activo') {
                    data[key] = value === 'on';
                } else if (key === 'puntos_experiencia' || key === 'anios_trayectoria' || key === 'aforo') {
                    data[key] = parseInt(value) || 0;
                } else if (key === 'tarifa_horaria' || key === 'latitud' || key === 'longitud' || key === 'elevacion') {
                    data[key] = parseFloat(value) || 0;
                } else {
                    data[key] = value;
                }
            }

            // Construir URL según modo y tipo
            let url, method;
            if (modo === 'crear') {
                url = `/api/actores/${tipo}`;
                method = 'POST';
            } else {
                const identificador = document.querySelector('input[name="identificador_original"]').value;
                url = `/api/actores/${tipo}/${encodeURIComponent(identificador)}`;
                method = 'PUT';
            }

            const response = await fetch(url, {
                method: method,
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify(data),
                credentials: 'include'
            });

            const result = await response.json();

            if (!response.ok) {
                throw new Error(result.detail || 'Error al guardar');
            }

            mostrarAlerta(`${tipo.charAt(0).toUpperCase() + tipo.slice(1)} ${modo === 'crear' ? 'creado' : 'actualizado'} correctamente`, 'success');
            
            setTimeout(() => {
                window.location.href = '/actores';
            }, 1500);

        } catch (error) {
            console.error('Error guardando:', error);
            mostrarAlerta(error.message, 'danger');
        } finally {
            submitBtn.disabled = false;
            submitBtn.innerHTML = originalHtml;
        }
    });
}

// Cargar estados para select de ubicación (comercio)
async function cargarEstados() {
    try {
        const response = await fetch('/api/estados', { credentials: 'include' });
        const estados = await response.json();
        
        const estadoSelect = document.getElementById('nombre_estado');
        if (estadoSelect && estadoSelect.options.length <= 1) {
            estados.forEach(e => {
                const opt = document.createElement('option');
                opt.value = e.nombre_estado;
                opt.textContent = e.nombre_estado;
                estadoSelect.appendChild(opt);
            });
        }

        // Si estamos editando, preseleccionar
        const actor = window.actorData;
        if (actor && actor.nombre_estado) {
            estadoSelect.value = actor.nombre_estado;
            await cargarMunicipios(actor.nombre_estado, actor.nombre_municipio);
        }

        estadoSelect.addEventListener('change', async () => {
            await cargarMunicipios(estadoSelect.value);
            document.getElementById('nombre_parroquia').innerHTML = '<option value="">Primero seleccione municipio</option>';
            document.getElementById('nombre_parroquia').disabled = true;
        });
    } catch (error) {
        console.error('Error cargando estados:', error);
    }
}

async function cargarMunicipios(estado, municipioSeleccionado = null) {
    if (!estado) return;
    
    try {
        const response = await fetch(`/api/municipios?estado=${encodeURIComponent(estado)}`, { credentials: 'include' });
        const municipios = await response.json();
        
        const municipioSelect = document.getElementById('nombre_municipio');
        municipioSelect.innerHTML = '<option value="">Seleccione...</option>';
        municipios.forEach(m => {
            const opt = document.createElement('option');
            opt.value = m.nombre_municipio;
            opt.textContent = m.nombre_municipio;
            municipioSelect.appendChild(opt);
        });
        municipioSelect.disabled = false;

        if (municipioSeleccionado) {
            municipioSelect.value = municipioSeleccionado;
            await cargarParroquias(estado, municipioSeleccionado);
        }

        municipioSelect.addEventListener('change', async () => {
            await cargarParroquias(estado, municipioSelect.value);
        });
    } catch (error) {
        console.error('Error cargando municipios:', error);
    }
}

async function cargarParroquias(estado, municipio, parroquiaSeleccionada = null) {
    if (!estado || !municipio) return;
    
    try {
        const response = await fetch(`/api/parroquias?estado=${encodeURIComponent(estado)}&municipio=${encodeURIComponent(municipio)}`, { credentials: 'include' });
        const parroquias = await response.json();
        
        const parroquiaSelect = document.getElementById('nombre_parroquia');
        parroquiaSelect.innerHTML = '<option value="">Seleccione...</option>';
        parroquias.forEach(p => {
            const opt = document.createElement('option');
            opt.value = p.nombre_parroquia;
            opt.textContent = p.nombre_parroquia;
            parroquiaSelect.appendChild(opt);
        });
        parroquiaSelect.disabled = false;

        if (parroquiaSeleccionada) {
            parroquiaSelect.value = parroquiaSeleccionada;
        }
    } catch (error) {
        console.error('Error cargando parroquias:', error);
    }
}

function mostrarAlerta(mensaje, tipo = 'info') {
    const alertContainer = document.getElementById('alert-container') || (() => {
        const div = document.createElement('div');
        div.id = 'alert-container';
        div.className = 'position-fixed top-0 end-0 m-3';
        div.style.zIndex = '9999';
        document.body.appendChild(div);
        return div;
    })();
    
    const alertHtml = `
        <div class="alert alert-${tipo} alert-dismissible fade show" style="min-width: 300px;" role="alert">
            ${mensaje}
            <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
        </div>
    `;
    alertContainer.innerHTML = alertHtml;
    setTimeout(() => alertContainer.querySelector('.alert')?.remove(), 5000);
}