// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { useState } from 'react';
import { apiRequest } from '../services/api.js';
import { estadoOperativoInfo } from '../utils/hitoCatalogos.js';
import {
  COORDENADAS_PLAZA,
  RADIO_DEMO,
  formatoCoordenada,
  formatoMedida,
} from '../utils/anclajeCatalogos.js';

const formularioInicial = () => ({
  latitud: COORDENADAS_PLAZA.latitud,
  longitud: COORDENADAS_PLAZA.longitud,
  elevacion: COORDENADAS_PLAZA.elevacion,
  radio: RADIO_DEMO,
});

export default function BuscadorCercania() {
  const [form, setForm] = useState(formularioInicial);
  const [rows, setRows] = useState([]);
  const [meta, setMeta] = useState(null);
  const [searched, setSearched] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);

  const handleChange = (e) => {
    const { name, value } = e.target;
    setForm((prev) => ({ ...prev, [name]: value }));
  };

  const usarPlaza = () => {
    setForm((prev) => ({
      ...prev,
      latitud: COORDENADAS_PLAZA.latitud,
      longitud: COORDENADAS_PLAZA.longitud,
      elevacion: COORDENADAS_PLAZA.elevacion,
      radio: RADIO_DEMO,
    }));
  };

  const buscar = async (e) => {
    e.preventDefault();
    setError(null);

    const latitud = Number(form.latitud);
    const longitud = Number(form.longitud);
    const elevacion = Number(form.elevacion);
    const radio = Number(form.radio);

    if (
      Number.isNaN(latitud) ||
      latitud < -90 ||
      latitud > 90 ||
      Number.isNaN(longitud) ||
      longitud < -180 ||
      longitud > 180 ||
      Number.isNaN(elevacion)
    ) {
      setError('Las coordenadas de origen no son válidas.');
      return;
    }
    if (Number.isNaN(radio) || radio <= 0) {
      setError('El radio de búsqueda debe ser mayor que 0.');
      return;
    }

    setLoading(true);
    setSearched(true);
    try {
      const params = new URLSearchParams({
        latitud: String(latitud),
        longitud: String(longitud),
        elevacion: String(elevacion),
        radio: String(radio),
      });
      const data = await apiRequest(`/anclajes-ra/cercanos?${params.toString()}`);
      setRows(data.rows);
      setMeta({
        latitud: data.latitud,
        longitud: data.longitud,
        elevacion: data.elevacion,
        radio: data.radio,
      });
    } catch (err) {
      setRows([]);
      setMeta(null);
      setError(err.message);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="d-flex flex-column gap-3">
      <div>
        <h3 className="h6 mb-1">Buscador de Cercanía 3D (&lt; 50 m)</h3>
        <p className="text-muted small mb-0">
          Calcula la distancia 3D combinando Haversine horizontal y diferencia de altitud.
          Sin PostGIS: solo latitud, longitud y elevación decimales.
        </p>
      </div>

      <form onSubmit={buscar} className="card shadow-sm">
        <div className="card-body">
          <div className="row g-2 align-items-end">
            <div className="col-md-3">
              <label className="form-label small mb-1">Latitud</label>
              <input
                type="number"
                step="0.000001"
                min={-90}
                max={90}
                className="form-control form-control-sm"
                name="latitud"
                value={form.latitud}
                onChange={handleChange}
                required
              />
            </div>
            <div className="col-md-3">
              <label className="form-label small mb-1">Longitud</label>
              <input
                type="number"
                step="0.000001"
                min={-180}
                max={180}
                className="form-control form-control-sm"
                name="longitud"
                value={form.longitud}
                onChange={handleChange}
                required
              />
            </div>
            <div className="col-md-2">
              <label className="form-label small mb-1">Elevación (m)</label>
              <input
                type="number"
                step="0.01"
                className="form-control form-control-sm"
                name="elevacion"
                value={form.elevacion}
                onChange={handleChange}
                required
              />
            </div>
            <div className="col-md-2">
              <label className="form-label small mb-1">Radio (m)</label>
              <input
                type="number"
                step="1"
                min={1}
                className="form-control form-control-sm"
                name="radio"
                value={form.radio}
                onChange={handleChange}
                required
              />
            </div>
            <div className="col-md-2 d-flex gap-1">
              <button type="submit" className="btn btn-primary btn-sm flex-grow-1" disabled={loading}>
                {loading ? 'Buscando...' : 'Buscar'}
              </button>
            </div>
            <div className="col-12 d-flex justify-content-end">
              <button type="button" className="btn btn-outline-secondary btn-sm" onClick={usarPlaza}>
                Usar coordenadas de Plaza Bolívar
              </button>
            </div>
          </div>
        </div>
      </form>

      {error && <div className="alert alert-danger mb-0">{error}</div>}

      {searched && !error && meta && (
        <>
          <div className={`alert ${rows.length > 0 ? 'alert-info' : 'alert-warning'} mb-0`}>
            <strong>{rows.length}</strong> anclaje(s) dentro de un radio de{' '}
            <strong>{formatoMedida(meta.radio, 0)} m</strong> desde (
            {formatoCoordenada(meta.latitud, 6)}, {formatoCoordenada(meta.longitud, 6)},{' '}
            {formatoMedida(meta.elevacion)} m).
          </div>

          {rows.length > 0 && (
            <div className="card shadow-sm">
              <div className="table-responsive">
                <table className="table table-striped align-middle mb-0">
                  <thead className="table-dark">
                    <tr>
                      <th>Hito</th>
                      <th>Anclaje</th>
                      <th>Recurso 3D</th>
                      <th>Dist. horizontal</th>
                      <th>Dif. altitud</th>
                      <th>Distancia 3D</th>
                      <th>Radio activación</th>
                      <th>Dentro del radio</th>
                      <th>Estado hito</th>
                    </tr>
                  </thead>
                  <tbody>
                    {rows.map((row) => {
                      const estado = estadoOperativoInfo(row.estado_operativo);
                      return (
                        <tr key={`${row.nombre_hito}-${row.nro_anclaje}`}>
                          <td>
                            <div className="small fw-semibold">{row.nombre_hito}</div>
                            <small className="text-muted">
                              {row.nombre_parroquia}, {row.nombre_municipio}, {row.nombre_estado}
                            </small>
                          </td>
                          <td>#{row.nro_anclaje}</td>
                          <td>
                            <code className="small">{row.id_recurso_3d}</code>
                          </td>
                          <td>{formatoMedida(row.distancia_horizontal_m)} m</td>
                          <td>{formatoMedida(row.diferencia_altitud_m)} m</td>
                          <td>
                            <strong>{formatoMedida(row.distancia_3d_m)} m</strong>
                          </td>
                          <td>{formatoMedida(row.radio_activacion_m)} m</td>
                          <td>
                            <span
                              className={`badge text-bg-${
                                row.dentro_radio_activacion ? 'success' : 'secondary'
                              }`}
                            >
                              {row.dentro_radio_activacion ? 'Sí' : 'No'}
                            </span>
                          </td>
                          <td>
                            <span className={`badge text-bg-${estado.color}`}>{estado.label}</span>
                          </td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>
            </div>
          )}
        </>
      )}
    </div>
  );
}
