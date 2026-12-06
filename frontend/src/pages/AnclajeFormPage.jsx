// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { useEffect, useState } from 'react';
import { apiRequest } from '../services/api.js';
import { claveHito } from '../utils/paradaCatalogos.js';

function formularioInicial(editing, hitoInicial) {
  if (editing) {
    return {
      hitoKey: claveHito(editing),
      nro_anclaje: String(editing.nro_anclaje ?? ''),
      latitud: String(editing.latitud ?? ''),
      longitud: String(editing.longitud ?? ''),
      elevacion: String(editing.altitud ?? ''),
      azimut: String(editing.azimut ?? '0'),
      inclinacion: String(editing.inclinacion ?? '0'),
      rotacion: String(editing.rotacion ?? '0'),
      id_recurso_3d: editing.id_recurso_3d || '',
      radio_activacion_m: String(editing.radio_activacion_m ?? '25'),
      escala: String(editing.escala ?? '1.000'),
    };
  }

  if (hitoInicial) {
    return {
      hitoKey: claveHito(hitoInicial),
      nro_anclaje: '',
      latitud: String(hitoInicial.latitud ?? ''),
      longitud: String(hitoInicial.longitud ?? ''),
      elevacion: String(hitoInicial.elevacion ?? ''),
      azimut: '0',
      inclinacion: '0',
      rotacion: '0',
      id_recurso_3d: '',
      radio_activacion_m: '25',
      escala: '1.000',
    };
  }

  return {
    hitoKey: '',
    nro_anclaje: '',
    latitud: '',
    longitud: '',
    elevacion: '',
    azimut: '0',
    inclinacion: '0',
    rotacion: '0',
    id_recurso_3d: '',
    radio_activacion_m: '25',
    escala: '1.000',
  };
}

export default function AnclajeFormPage({ editing, hitoInicial, onSaved, onCancel }) {
  const esEdicion = Boolean(editing);

  const [form, setForm] = useState(() => formularioInicial(editing, hitoInicial));
  const [hitos, setHitos] = useState([]);
  const [cargando, setCargando] = useState(true);
  const [guardando, setGuardando] = useState(false);
  const [feedback, setFeedback] = useState(null);

  useEffect(() => {
    let activo = true;

    const cargar = async () => {
      setCargando(true);
      try {
        const data = await apiRequest('/hitos?pageSize=100&sortCol=nombre_hito&sortDir=ASC');
        if (activo) setHitos(data.rows);
      } catch (err) {
        if (activo) setFeedback({ type: 'danger', text: err.message });
      } finally {
        if (activo) setCargando(false);
      }
    };

    cargar();
    return () => {
      activo = false;
    };
  }, []);

  const handleChange = (e) => {
    const { name, value } = e.target;
    setForm((prev) => ({ ...prev, [name]: value }));
  };

  const handleHitoChange = async (e) => {
    const key = e.target.value;
    const hito = hitos.find((item) => claveHito(item) === key);

    setForm((prev) => ({
      ...prev,
      hitoKey: key,
      nro_anclaje: '',
      ...(hito
        ? {
            latitud: String(hito.latitud ?? ''),
            longitud: String(hito.longitud ?? ''),
            elevacion: String(hito.elevacion ?? ''),
          }
        : {}),
    }));

    if (!hito || esEdicion) return;

    try {
      const data = await apiRequest(
        `/anclajes-ra?pageSize=100&nombre_hito=${encodeURIComponent(hito.nombre_hito)}`
      );
      const maximo = data.rows.reduce(
        (maximoActual, row) => Math.max(maximoActual, Number(row.nro_anclaje) || 0),
        0
      );
      setForm((prev) => ({ ...prev, nro_anclaje: String(maximo + 1) }));
    } catch (err) {
      setFeedback({
        type: 'warning',
        text: `No se pudo sugerir el siguiente número de anclaje: ${err.message}`,
      });
    }
  };

  const validar = () => {
    if (!form.hitoKey) return 'Debes seleccionar un hito.';
    const nro = Number(form.nro_anclaje);
    if (!Number.isInteger(nro) || nro < 1) return 'El número de anclaje debe ser un entero mayor o igual a 1.';
    if (!form.latitud || !form.longitud || !form.elevacion) {
      return 'Las coordenadas 3D del anclaje son obligatorias.';
    }
    const latitud = Number(form.latitud);
    const longitud = Number(form.longitud);
    if (Number.isNaN(latitud) || latitud < -90 || latitud > 90) {
      return 'La latitud debe estar entre -90 y 90.';
    }
    if (Number.isNaN(longitud) || longitud < -180 || longitud > 180) {
      return 'La longitud debe estar entre -180 y 180.';
    }
    if (Number.isNaN(Number(form.elevacion))) {
      return 'La altitud debe ser un número válido.';
    }
    const azimut = Number(form.azimut);
    if (Number.isNaN(azimut) || azimut < 0 || azimut >= 360) {
      return 'El azimut debe estar entre 0 y 359.99.';
    }
    const inclinacion = Number(form.inclinacion);
    if (Number.isNaN(inclinacion) || inclinacion < -90 || inclinacion > 90) {
      return 'La inclinación debe estar entre -90 y 90.';
    }
    const rotacion = Number(form.rotacion);
    if (Number.isNaN(rotacion) || rotacion < 0 || rotacion >= 360) {
      return 'La rotación debe estar entre 0 y 359.99.';
    }
    if (!form.id_recurso_3d.trim()) return 'El identificador del recurso 3D es obligatorio.';
    if (form.id_recurso_3d.trim().length > 100) {
      return 'El identificador del recurso 3D no puede superar 100 caracteres.';
    }
    if (Number(form.radio_activacion_m) <= 0) {
      return 'El radio de activación debe ser mayor que 0.';
    }
    if (Number(form.escala) <= 0) return 'La escala debe ser mayor que 0.';
    return null;
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    setFeedback(null);

    const errorValidacion = validar();
    if (errorValidacion) {
      setFeedback({ type: 'danger', text: errorValidacion });
      return;
    }

    const hito = hitos.find((item) => claveHito(item) === form.hitoKey);
    if (!hito) {
      setFeedback({ type: 'danger', text: 'El hito seleccionado ya no está disponible.' });
      return;
    }

    const payload = {
      nombre_hito: hito.nombre_hito,
      nombre_parroquia: hito.nombre_parroquia,
      nombre_municipio: hito.nombre_municipio,
      nombre_estado: hito.nombre_estado,
      nro_anclaje: Number(form.nro_anclaje),
      latitud: form.latitud,
      longitud: form.longitud,
      altitud: form.elevacion,
      azimut: form.azimut,
      inclinacion: form.inclinacion,
      rotacion: form.rotacion,
      id_recurso_3d: form.id_recurso_3d.trim(),
      radio_activacion_m: form.radio_activacion_m,
      escala: form.escala,
    };

    setGuardando(true);
    try {
      const res = await apiRequest('/anclajes-ra', {
        method: esEdicion ? 'PUT' : 'POST',
        body: JSON.stringify(payload),
      });
      onSaved?.(res);
    } catch (err) {
      setFeedback({ type: 'danger', text: err.message });
    } finally {
      setGuardando(false);
    }
  };

  return (
    <div className="d-flex flex-column gap-3">
      <div className="d-flex flex-wrap justify-content-between align-items-start gap-2">
        <div>
          <h2 className="h5 mb-1">
            {esEdicion ? 'Editar Anclaje RA' : 'Nuevo Anclaje RA'}
          </h2>
          <p className="text-muted small mb-0">
            RF-CRUD-05: punto de anclaje 3D asociado a un hito.
          </p>
        </div>
        <button type="button" className="btn btn-outline-secondary btn-sm" onClick={onCancel}>
          Volver al listado
        </button>
      </div>

      {feedback && (
        <div className={`alert alert-${feedback.type} mb-0`} role="alert">
          {feedback.text}
        </div>
      )}

      <form onSubmit={handleSubmit} className="card shadow-sm">
        <div className="card-body d-flex flex-column gap-4">
          <section>
            <h3 className="h6 text-uppercase text-muted mb-3">Hito y número de anclaje</h3>
            <div className="row g-3">
              <div className="col-md-8">
                <label className="form-label">Hito</label>
                <select
                  className="form-select"
                  value={form.hitoKey}
                  onChange={handleHitoChange}
                  disabled={esEdicion || cargando}
                  required
                >
                  <option value="">Selecciona un hito</option>
                  {hitos.map((hito) => (
                    <option key={claveHito(hito)} value={claveHito(hito)}>
                      {hito.nombre_hito} — {hito.nombre_parroquia}, {hito.nombre_municipio},{' '}
                      {hito.nombre_estado}
                    </option>
                  ))}
                </select>
                {esEdicion && (
                  <div className="form-text">
                    El hito y el número forman la clave del anclaje y no se editan.
                  </div>
                )}
              </div>
              <div className="col-md-4">
                <label className="form-label">Nro. de anclaje</label>
                <input
                  type="number"
                  step="1"
                  min={1}
                  className="form-control"
                  name="nro_anclaje"
                  value={form.nro_anclaje}
                  onChange={handleChange}
                  disabled={esEdicion}
                  required
                />
                {!esEdicion && form.hitoKey && (
                  <div className="form-text">
                    Se sugiere el siguiente número disponible para el hito.
                  </div>
                )}
              </div>
            </div>
          </section>

          <section>
            <h3 className="h6 text-uppercase text-muted mb-3">Coordenadas 3D</h3>
            <div className="row g-3">
              <div className="col-md-4">
                <label className="form-label">Latitud</label>
                <input
                  type="number"
                  step="0.000001"
                  min={-90}
                  max={90}
                  className="form-control"
                  name="latitud"
                  value={form.latitud}
                  onChange={handleChange}
                  required
                />
              </div>
              <div className="col-md-4">
                <label className="form-label">Longitud</label>
                <input
                  type="number"
                  step="0.000001"
                  min={-180}
                  max={180}
                  className="form-control"
                  name="longitud"
                  value={form.longitud}
                  onChange={handleChange}
                  required
                />
              </div>
              <div className="col-md-4">
                <label className="form-label">Altitud (m)</label>
                <input
                  type="number"
                  step="0.01"
                  className="form-control"
                  name="elevacion"
                  value={form.elevacion}
                  onChange={handleChange}
                  required
                />
              </div>
            </div>
          </section>

          <section>
            <h3 className="h6 text-uppercase text-muted mb-3">Orientación del anclaje</h3>
            <div className="row g-3">
              <div className="col-md-4">
                <label className="form-label">Azimut (°)</label>
                <input
                  type="number"
                  step="0.01"
                  min={0}
                  max={359.99}
                  className="form-control"
                  name="azimut"
                  value={form.azimut}
                  onChange={handleChange}
                  required
                />
              </div>
              <div className="col-md-4">
                <label className="form-label">Inclinación (°)</label>
                <input
                  type="number"
                  step="0.01"
                  min={-90}
                  max={90}
                  className="form-control"
                  name="inclinacion"
                  value={form.inclinacion}
                  onChange={handleChange}
                  required
                />
              </div>
              <div className="col-md-4">
                <label className="form-label">Rotación (°)</label>
                <input
                  type="number"
                  step="0.01"
                  min={0}
                  max={359.99}
                  className="form-control"
                  name="rotacion"
                  value={form.rotacion}
                  onChange={handleChange}
                  required
                />
              </div>
            </div>
          </section>

          <section>
            <h3 className="h6 text-uppercase text-muted mb-3">Recurso y activación</h3>
            <div className="row g-3">
              <div className="col-md-6">
                <label className="form-label">Identificador del recurso 3D</label>
                <input
                  type="text"
                  className="form-control"
                  name="id_recurso_3d"
                  maxLength={100}
                  value={form.id_recurso_3d}
                  onChange={handleChange}
                  placeholder="MODEL3D-ESTATUA-BOLIVAR-V1"
                  required
                />
              </div>
              <div className="col-md-3">
                <label className="form-label">Radio de activación (m)</label>
                <input
                  type="number"
                  step="0.01"
                  min={0.01}
                  className="form-control"
                  name="radio_activacion_m"
                  value={form.radio_activacion_m}
                  onChange={handleChange}
                  required
                />
              </div>
              <div className="col-md-3">
                <label className="form-label">Escala</label>
                <input
                  type="number"
                  step="0.001"
                  min={0.001}
                  className="form-control"
                  name="escala"
                  value={form.escala}
                  onChange={handleChange}
                  required
                />
              </div>
            </div>
          </section>

          <div className="d-flex justify-content-end gap-2 border-top pt-3">
            <button type="button" className="btn btn-outline-secondary" onClick={onCancel}>
              Cancelar
            </button>
            <button
              type="submit"
              className="btn btn-primary"
              disabled={guardando || cargando}
            >
              {guardando
                ? 'Guardando...'
                : esEdicion
                ? 'Guardar Cambios'
                : 'Crear Anclaje'}
            </button>
          </div>
        </div>
      </form>
    </div>
  );
}
