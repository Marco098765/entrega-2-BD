// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { useState } from 'react';
import { apiRequest, setStoredToken } from '../services/api.js';

const GRUPOS_SANGUINEOS = ['O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-'];

export default function LoginPage({ onLoginSuccess }) {
  const [tab, setTab] = useState('login');
  const [loading, setLoading] = useState(false);
  const [feedback, setFeedback] = useState(null);

  const [loginForm, setLoginForm] = useState({ identificador: '', contrasena: '' });

  const [visForm, setVisForm] = useState({
    tipo_documento: 'cedula',
    numero_documento: '',
    nombres: '',
    apellidos: '',
    pais_origen: 'Venezuela',
    idioma_nativo: 'Español',
    telefono_emergencia: '',
    grupo_sanguineo: 'O+',
    contrasena: '',
  });

  const [instForm, setInstForm] = useState({
    rif_institucional: '',
    denominacion_oficial: '',
    nivel_territorial: 'nacional',
    funcionario_enlace: '',
    decreto_adscripcion: '',
    contrasena: '',
  });

  const handleLogin = async (e) => {
    e.preventDefault();
    setFeedback(null);
    setLoading(true);
    try {
      const data = await apiRequest('/auth/login', {
        method: 'POST',
        body: JSON.stringify(loginForm),
      });
      setStoredToken(data.token);
      onLoginSuccess?.();
    } catch (err) {
      setFeedback({ type: 'danger', text: err.message });
    } finally {
      setLoading(false);
    }
  };

  const handleRegisterVisitante = async (e) => {
    e.preventDefault();
    setFeedback(null);
    setLoading(true);
    try {
      const data = await apiRequest('/auth/register/visitante', {
        method: 'POST',
        body: JSON.stringify(visForm),
      });
      setFeedback({ type: 'success', text: data.message });
      setLoginForm({ identificador: visForm.numero_documento, contrasena: '' });
      setTab('login');
    } catch (err) {
      setFeedback({ type: 'danger', text: err.message });
    } finally {
      setLoading(false);
    }
  };

  const handleRegisterInstitucion = async (e) => {
    e.preventDefault();
    setFeedback(null);
    setLoading(true);
    try {
      const data = await apiRequest('/auth/register/institucion', {
        method: 'POST',
        body: JSON.stringify(instForm),
      });
      setFeedback({ type: 'success', text: data.message });
      setLoginForm({ identificador: instForm.rif_institucional, contrasena: '' });
      setTab('login');
    } catch (err) {
      setFeedback({ type: 'danger', text: err.message });
    } finally {
      setLoading(false);
    }
  };

  const fillDemo = (identificador) => {
    setLoginForm({ identificador, contrasena: 'ClaveSegura123' });
    setFeedback(null);
  };

  return (
    <div className="container py-5">
      <div className="row justify-content-center">
        <div className="col-lg-7">
          <div className="card shadow-sm">
            <div className="card-header bg-dark text-white">
              <h1 className="h5 mb-1">RutasVenezuela — Acceso al Sistema</h1>
              <small className="text-light opacity-75">
                Autenticación real en PostgreSQL mediante <code>sp_autenticar</code> y roles de BD
              </small>
            </div>

            <div className="card-body">
              <ul className="nav nav-tabs mb-4">
                <li className="nav-item">
                  <button
                    type="button"
                    className={`nav-link ${tab === 'login' ? 'active fw-semibold' : ''}`}
                    onClick={() => {
                      setTab('login');
                      setFeedback(null);
                    }}
                  >
                    Iniciar Sesión
                  </button>
                </li>
                <li className="nav-item">
                  <button
                    type="button"
                    className={`nav-link ${tab === 'reg-visitante' ? 'active fw-semibold' : ''}`}
                    onClick={() => {
                      setTab('reg-visitante');
                      setFeedback(null);
                    }}
                  >
                    Registrar Visitante
                  </button>
                </li>
                <li className="nav-item">
                  <button
                    type="button"
                    className={`nav-link ${tab === 'reg-institucion' ? 'active fw-semibold' : ''}`}
                    onClick={() => {
                      setTab('reg-institucion');
                      setFeedback(null);
                    }}
                  >
                    Registrar Institución
                  </button>
                </li>
              </ul>

              {feedback && (
                <div className={`alert alert-${feedback.type} py-2`} role="alert">
                  {feedback.text}
                </div>
              )}

              {tab === 'login' && (
                <form onSubmit={handleLogin}>
                  <div className="mb-3">
                    <label className="form-label">Identificador (Cédula, Pasaporte o RIF)</label>
                    <input
                      type="text"
                      className="form-control"
                      placeholder="Ej. V-26123456 o G-20000001-1"
                      value={loginForm.identificador}
                      onChange={(e) =>
                        setLoginForm((prev) => ({ ...prev, identificador: e.target.value }))
                      }
                      required
                    />
                  </div>
                  <div className="mb-3">
                    <label className="form-label">Contraseña</label>
                    <input
                      type="password"
                      className="form-control"
                      placeholder="••••••••"
                      value={loginForm.contrasena}
                      onChange={(e) =>
                        setLoginForm((prev) => ({ ...prev, contrasena: e.target.value }))
                      }
                      required
                    />
                  </div>

                  <div className="d-flex flex-wrap gap-2 justify-content-between align-items-center mb-3">
                    <div className="d-flex flex-wrap gap-2">
                      <button
                        type="button"
                        className="btn btn-outline-secondary btn-sm"
                        onClick={() => fillDemo('V-26123456')}
                      >
                        Demo Visitante (V-26123456)
                      </button>
                      <button
                        type="button"
                        className="btn btn-outline-secondary btn-sm"
                        onClick={() => fillDemo('G-20000001-1')}
                      >
                        Demo Institución (G-20000001-1)
                      </button>
                    </div>
                    <button type="submit" className="btn btn-primary" disabled={loading}>
                      {loading ? 'Ingresando...' : 'Ingresar'}
                    </button>
                  </div>
                </form>
              )}

              {tab === 'reg-visitante' && (
                <form onSubmit={handleRegisterVisitante} className="row g-3">
                  <div className="col-md-4">
                    <label className="form-label">Tipo Documento</label>
                    <select
                      className="form-select"
                      value={visForm.tipo_documento}
                      onChange={(e) =>
                        setVisForm((prev) => ({ ...prev, tipo_documento: e.target.value }))
                      }
                    >
                      <option value="cedula">Cédula</option>
                      <option value="pasaporte">Pasaporte</option>
                    </select>
                  </div>
                  <div className="col-md-8">
                    <label className="form-label">Número Documento</label>
                    <input
                      type="text"
                      className="form-control"
                      placeholder="V-30111222"
                      value={visForm.numero_documento}
                      onChange={(e) =>
                        setVisForm((prev) => ({ ...prev, numero_documento: e.target.value }))
                      }
                      required
                    />
                  </div>
                  <div className="col-md-6">
                    <label className="form-label">Nombres</label>
                    <input
                      type="text"
                      className="form-control"
                      value={visForm.nombres}
                      onChange={(e) =>
                        setVisForm((prev) => ({ ...prev, nombres: e.target.value }))
                      }
                      required
                    />
                  </div>
                  <div className="col-md-6">
                    <label className="form-label">Apellidos</label>
                    <input
                      type="text"
                      className="form-control"
                      value={visForm.apellidos}
                      onChange={(e) =>
                        setVisForm((prev) => ({ ...prev, apellidos: e.target.value }))
                      }
                      required
                    />
                  </div>
                  <div className="col-md-6">
                    <label className="form-label">País de Origen</label>
                    <input
                      type="text"
                      className="form-control"
                      value={visForm.pais_origen}
                      onChange={(e) =>
                        setVisForm((prev) => ({ ...prev, pais_origen: e.target.value }))
                      }
                      required
                    />
                  </div>
                  <div className="col-md-6">
                    <label className="form-label">Idioma Nativo</label>
                    <input
                      type="text"
                      className="form-control"
                      value={visForm.idioma_nativo}
                      onChange={(e) =>
                        setVisForm((prev) => ({ ...prev, idioma_nativo: e.target.value }))
                      }
                      required
                    />
                  </div>
                  <div className="col-md-6">
                    <label className="form-label">Teléfono de Emergencia</label>
                    <input
                      type="text"
                      className="form-control"
                      placeholder="0414-0000000"
                      value={visForm.telefono_emergencia}
                      onChange={(e) =>
                        setVisForm((prev) => ({ ...prev, telefono_emergencia: e.target.value }))
                      }
                      required
                    />
                  </div>
                  <div className="col-md-6">
                    <label className="form-label">Grupo Sanguíneo</label>
                    <select
                      className="form-select"
                      value={visForm.grupo_sanguineo}
                      onChange={(e) =>
                        setVisForm((prev) => ({ ...prev, grupo_sanguineo: e.target.value }))
                      }
                    >
                      {GRUPOS_SANGUINEOS.map((g) => (
                        <option key={g} value={g}>
                          {g}
                        </option>
                      ))}
                    </select>
                  </div>
                  <div className="col-12">
                    <label className="form-label">Contraseña (mínimo 8 caracteres)</label>
                    <input
                      type="password"
                      className="form-control"
                      minLength={8}
                      value={visForm.contrasena}
                      onChange={(e) =>
                        setVisForm((prev) => ({ ...prev, contrasena: e.target.value }))
                      }
                      required
                    />
                  </div>
                  <div className="col-12 text-end">
                    <button type="submit" className="btn btn-success" disabled={loading}>
                      {loading ? 'Registrando...' : 'Crear Cuenta de Visitante'}
                    </button>
                  </div>
                </form>
              )}

              {tab === 'reg-institucion' && (
                <form onSubmit={handleRegisterInstitucion} className="row g-3">
                  <div className="col-md-5">
                    <label className="form-label">RIF Institucional</label>
                    <input
                      type="text"
                      className="form-control"
                      placeholder="G-20009999-1"
                      value={instForm.rif_institucional}
                      onChange={(e) =>
                        setInstForm((prev) => ({ ...prev, rif_institucional: e.target.value }))
                      }
                      required
                    />
                  </div>
                  <div className="col-md-7">
                    <label className="form-label">Nivel Territorial</label>
                    <select
                      className="form-select"
                      value={instForm.nivel_territorial}
                      onChange={(e) =>
                        setInstForm((prev) => ({ ...prev, nivel_territorial: e.target.value }))
                      }
                    >
                      <option value="nacional">Nacional</option>
                      <option value="estadal">Estadal</option>
                      <option value="municipal">Municipal</option>
                    </select>
                  </div>
                  <div className="col-12">
                    <label className="form-label">Denominación Oficial</label>
                    <input
                      type="text"
                      className="form-control"
                      value={instForm.denominacion_oficial}
                      onChange={(e) =>
                        setInstForm((prev) => ({
                          ...prev,
                          denominacion_oficial: e.target.value,
                        }))
                      }
                      required
                    />
                  </div>
                  <div className="col-md-6">
                    <label className="form-label">Funcionario de Enlace</label>
                    <input
                      type="text"
                      className="form-control"
                      value={instForm.funcionario_enlace}
                      onChange={(e) =>
                        setInstForm((prev) => ({ ...prev, funcionario_enlace: e.target.value }))
                      }
                      required
                    />
                  </div>
                  <div className="col-md-6">
                    <label className="form-label">Decreto de Adscripción</label>
                    <input
                      type="text"
                      className="form-control"
                      value={instForm.decreto_adscripcion}
                      onChange={(e) =>
                        setInstForm((prev) => ({ ...prev, decreto_adscripcion: e.target.value }))
                      }
                      required
                    />
                  </div>
                  <div className="col-12">
                    <label className="form-label">Contraseña (mínimo 8 caracteres)</label>
                    <input
                      type="password"
                      className="form-control"
                      minLength={8}
                      value={instForm.contrasena}
                      onChange={(e) =>
                        setInstForm((prev) => ({ ...prev, contrasena: e.target.value }))
                      }
                      required
                    />
                  </div>
                  <div className="col-12 text-end">
                    <button type="submit" className="btn btn-success" disabled={loading}>
                      {loading ? 'Registrando...' : 'Crear Cuenta Institucional'}
                    </button>
                  </div>
                </form>
              )}
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
