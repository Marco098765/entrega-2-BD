// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { useCallback, useEffect, useState } from 'react';
import { apiRequest, clearStoredToken, getStoredToken } from './services/api.js';
import LoginPage from './pages/LoginPage.jsx';
import AccesoActoresPage from './pages/AccesoActoresPage.jsx';
import HitosPage from './pages/HitosPage.jsx';
import ParadasPage from './pages/ParadasPage.jsx';
import IncidenciasPage from './pages/IncidenciasPage.jsx';
import ReporteIncidenciasPage from './pages/ReporteIncidenciasPage.jsx';

const MODULOS = [
  { id: 'acceso', label: 'Acceso y Actores' },
  { id: 'hitos', label: 'Hitos (W-02 / W-03)' },
  { id: 'paradas', label: 'Paradas' },
  { id: 'incidencias', label: 'Incidencias (W-05)' },
  { id: 'reporte2', label: 'Reporte 2' },
  { id: 'anclajes', label: 'Anclajes RA' },
  { id: 'inicio', label: 'Estado Sistema' },
];

export default function App() {
  const [moduloActivo, setModuloActivo] = useState('acceso');
  const [anclajesHito, setAnclajesHito] = useState(null);
  const [sessionInfo, setSessionInfo] = useState(null);
  const [loadingSession, setLoadingSession] = useState(true);

  const [healthApi, setHealthApi] = useState(null);
  const [healthDb, setHealthDb] = useState(null);
  const [checking, setChecking] = useState(false);

  const cargarSesion = useCallback(async () => {
    const token = getStoredToken();
    if (!token) {
      setSessionInfo(null);
      setLoadingSession(false);
      return;
    }

    try {
      const data = await apiRequest('/auth/me');
      setSessionInfo(data);
    } catch {
      clearStoredToken();
      setSessionInfo(null);
    } finally {
      setLoadingSession(false);
    }
  }, []);

  useEffect(() => {
    cargarSesion();
  }, [cargarSesion]);

  const handleLogout = () => {
    clearStoredToken();
    setSessionInfo(null);
    setModuloActivo('acceso');
    setAnclajesHito(null);
  };

  const verificarConexion = async () => {
    setChecking(true);
    try {
      const apiRes = await apiRequest('/health');
      setHealthApi({ ok: true, data: apiRes });
    } catch (err) {
      setHealthApi({ ok: false, message: err.message });
    }

    try {
      const dbRes = await apiRequest('/health/db');
      setHealthDb({ ok: true, data: dbRes });
    } catch (err) {
      setHealthDb({ ok: false, message: err.detail || err.message });
    } finally {
      setChecking(false);
    }
  };

  if (loadingSession) {
    return (
      <div className="min-vh-100 d-flex justify-content-center align-items-center text-muted">
        Cargando sesión...
      </div>
    );
  }

  return (
    <div className="min-vh-100 d-flex flex-column">
      <nav className="navbar navbar-expand-lg navbar-dark bg-dark">
        <div className="container">
          <span className="navbar-brand fw-semibold">RutasVenezuela</span>

          {sessionInfo && (
            <>
              <button
                className="navbar-toggler"
                type="button"
                data-bs-toggle="collapse"
                data-bs-target="#mainNav"
              >
                <span className="navbar-toggler-icon" />
              </button>
              <div className="collapse navbar-collapse" id="mainNav">
                <ul className="navbar-nav me-auto mb-2 mb-lg-0">
                  {MODULOS.map((m) => (
                    <li className="nav-item" key={m.id}>
                      <button
                        type="button"
                        className={`nav-link btn btn-link ${
                          moduloActivo === m.id ? 'active fw-semibold' : ''
                        }`}
                        onClick={() => setModuloActivo(m.id)}
                      >
                        {m.label}
                      </button>
                    </li>
                  ))}
                </ul>

                <div className="d-flex align-items-center gap-2 text-light small">
                  <span>{sessionInfo.user?.nombreVisible}</span>
                  <span className="badge text-bg-info">{sessionInfo.active_role}</span>
                  <button
                    type="button"
                    className="btn btn-outline-light btn-sm"
                    onClick={handleLogout}
                  >
                    Salir
                  </button>
                </div>
              </div>
            </>
          )}
        </div>
      </nav>

      <main className="container py-4 flex-grow-1">
        {!sessionInfo ? (
          <LoginPage onLoginSuccess={cargarSesion} />
        ) : moduloActivo === 'acceso' ? (
          <AccesoActoresPage sessionInfo={sessionInfo} onRefreshSession={cargarSesion} />
        ) : moduloActivo === 'hitos' ? (
          <HitosPage
            sessionInfo={sessionInfo}
            onGoAnclajes={(hito) => {
              setAnclajesHito(hito);
              setModuloActivo('anclajes');
            }}
          />
        ) : moduloActivo === 'paradas' ? (
          <ParadasPage sessionInfo={sessionInfo} />
        ) : moduloActivo === 'incidencias' ? (
          <IncidenciasPage sessionInfo={sessionInfo} />
        ) : moduloActivo === 'reporte2' ? (
          <ReporteIncidenciasPage sessionInfo={sessionInfo} />
        ) : moduloActivo === 'anclajes' ? (
          <div className="card shadow-sm">
            <div className="card-body">
              <h2 className="h5 mb-2">Anclajes RA (Módulo 3)</h2>
              {anclajesHito ? (
                <p className="mb-2">
                  Hito seleccionado: <strong>{anclajesHito.nombre_hito}</strong>{' '}
                  <span className="text-muted small">
                    ({anclajesHito.nombre_parroquia}, {anclajesHito.nombre_municipio},{' '}
                    {anclajesHito.nombre_estado})
                  </span>
                </p>
              ) : (
                <p className="text-muted">
                  Selecciona un hito desde el formulario W-03 para abrir su gestión de anclajes.
                </p>
              )}
              <p className="text-muted mb-0">
                Pantalla completa programada para el Sprint 5 (RF-CRUD-05 y cercanía 3D &lt; 50 m).
              </p>
            </div>
          </div>
        ) : moduloActivo === 'inicio' ? (
          <div className="row g-4">
            <div className="col-12">
              <div className="card shadow-sm">
                <div className="card-body">
                  <h1 className="h4 mb-2">Plataforma RutasVenezuela — Estado del Sistema</h1>
                  <p className="text-muted mb-3">
                    React + Vite + Bootstrap 5 conectado a Express y PostgreSQL 18 con roles
                    reales.
                  </p>
                  <button
                    type="button"
                    className="btn btn-primary"
                    onClick={verificarConexion}
                    disabled={checking}
                  >
                    {checking ? 'Verificando...' : 'Probar conexión con Backend y PostgreSQL'}
                  </button>
                </div>
              </div>
            </div>

            {healthApi && (
              <div className="col-md-6">
                <div className={`alert ${healthApi.ok ? 'alert-success' : 'alert-danger'} mb-0`}>
                  <strong>API Express:</strong>{' '}
                  {healthApi.ok
                    ? `Conectada (${healthApi.data.service})`
                    : `Sin conexión (${healthApi.message})`}
                </div>
              </div>
            )}

            {healthDb && (
              <div className="col-md-6">
                <div className={`alert ${healthDb.ok ? 'alert-success' : 'alert-warning'} mb-0`}>
                  <strong>PostgreSQL:</strong>{' '}
                  {healthDb.ok
                    ? `Conectado a ${healthDb.data.database} como ${healthDb.data.db_user}`
                    : `Error (${healthDb.message})`}
                </div>
              </div>
            )}
          </div>
        ) : (
          <div className="card shadow-sm">
            <div className="card-body">
              <h2 className="h5 mb-2">
                {MODULOS.find((m) => m.id === moduloActivo)?.label}
              </h2>
              <p className="text-muted mb-0">
                Módulo programado en los siguientes sprints sobre esta sesión autenticada.
              </p>
            </div>
          </div>
        )}
      </main>
    </div>
  );
}
