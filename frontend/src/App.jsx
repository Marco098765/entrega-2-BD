import { useState } from 'react';
import { apiRequest } from './services/api.js';

const MODULOS = [
  { id: 'inicio', label: 'Inicio' },
  { id: 'hitos', label: 'Hitos (W-02 / W-03)' },
  { id: 'paradas', label: 'Paradas' },
  { id: 'incidencias', label: 'Incidencias (W-05)' },
  { id: 'reporte2', label: 'Reporte 2' },
  { id: 'anclajes', label: 'Anclajes RA' },
  { id: 'acceso', label: 'Acceso y Actores' },
];

export default function App() {
  const [moduloActivo, setModuloActivo] = useState('inicio');
  const [healthApi, setHealthApi] = useState(null);
  const [healthDb, setHealthDb] = useState(null);
  const [checking, setChecking] = useState(false);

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

  return (
    <div className="min-vh-100 d-flex flex-column">
      <nav className="navbar navbar-expand-lg navbar-dark bg-dark">
        <div className="container">
          <span className="navbar-brand fw-semibold">RutasVenezuela</span>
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
                    className={`nav-link btn btn-link ${moduloActivo === m.id ? 'active fw-semibold' : ''}`}
                    onClick={() => setModuloActivo(m.id)}
                  >
                    {m.label}
                  </button>
                </li>
              ))}
            </ul>
          </div>
        </div>
      </nav>

      <main className="container py-4 flex-grow-1">
        {moduloActivo === 'inicio' ? (
          <div className="row g-4">
            <div className="col-12">
              <div className="card shadow-sm">
                <div className="card-body">
                  <h1 className="h4 mb-2">Plataforma RutasVenezuela — Frontend Base</h1>
                  <p className="text-muted mb-3">
                    React + Vite + Bootstrap 5 conectado a la API Express en{' '}
                    <code>http://localhost:3001/api</code>.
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
                    ? `Conectado a ${healthDb.data.database}`
                    : `Pendiente de configurar (${healthDb.message})`}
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
                Módulo preparado para conectar con PostgreSQL y Express en la siguiente fase.
              </p>
            </div>
          </div>
        )}
      </main>
    </div>
  );
}
