// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { useEffect, useState } from 'react';
import { apiRequest } from '../services/api.js';
import {
  TIPOS_INCIDENCIA,
  SEVERIDADES,
  hoyISO,
  sumarDias,
  formatoNumero,
} from '../utils/incidenciaCatalogos.js';
import { claveVia, claveHito, buildViaQuery } from '../utils/paradaCatalogos.js';

const formularioInicial = () => ({
  descripcion: '',
  tipo_incidencia: 'otro',
  nivel_severidad: 'medio',
  fecha_estimada_resolucion: sumarDias(hoyISO(), 3),
});

export default function IncidenciaFormPage({ onSaved, onCancel }) {
  const [form, setForm] = useState(formularioInicial);
  const [destinoTipo, setDestinoTipo] = useState('hito');
  const [hitoKey, setHitoKey] = useState('');
  const [viaKey, setViaKey] = useState('');
  const [tramoNro, setTramoNro] = useState('');
  const [catalogos, setCatalogos] = useState({ hitos: [], vias: [], tramos: [] });
  const [cargando, setCargando] = useState(true);
  const [cargandoTramos, setCargandoTramos] = useState(false);
  const [guardando, setGuardando] = useState(false);
  const [feedback, setFeedback] = useState(null);

  useEffect(() => {
    let activo = true;

    const cargar = async () => {
      setCargando(true);
      try {
        const [hitosRes, viasRes] = await Promise.all([
          apiRequest('/hitos?pageSize=100&sortCol=nombre_hito&sortDir=ASC'),
          apiRequest('/vias/catalogo'),
        ]);
        if (!activo) return;
        setCatalogos({ hitos: hitosRes.rows, vias: viasRes.rows, tramos: [] });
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

  const handleViaChange = async (e) => {
    const key = e.target.value;
    setViaKey(key);
    setTramoNro('');
    setCatalogos((prev) => ({ ...prev, tramos: [] }));

    if (!key) return;
    const via = catalogos.vias.find((item) => claveVia(item) === key);
    if (!via) return;

    setCargandoTramos(true);
    try {
      const data = await apiRequest(`/vias/detalle?${buildViaQuery(via)}`);
      setCatalogos((prev) => ({ ...prev, tramos: data.tramos }));
    } catch (err) {
      setFeedback({ type: 'danger', text: err.message });
    } finally {
      setCargandoTramos(false);
    }
  };

  const validar = () => {
    if (!form.descripcion.trim()) return 'La descripción de la incidencia es obligatoria.';
    if (form.fecha_estimada_resolucion < hoyISO()) {
      return 'La fecha estimada de resolución no puede estar en el pasado.';
    }
    if (destinoTipo === 'hito' && !hitoKey) return 'Debes seleccionar un hito.';
    if (destinoTipo === 'tramo') {
      if (!viaKey) return 'Debes seleccionar una vía.';
      if (!tramoNro) return 'Debes seleccionar un tramo.';
    }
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

    const hito = catalogos.hitos.find((item) => claveHito(item) === hitoKey);
    const via = catalogos.vias.find((item) => claveVia(item) === viaKey);

    const destino =
      destinoTipo === 'hito'
        ? {
            tipo: 'hito',
            nombre_hito: hito.nombre_hito,
            nombre_parroquia: hito.nombre_parroquia,
            nombre_municipio: hito.nombre_municipio,
            nombre_estado: hito.nombre_estado,
          }
        : {
            tipo: 'tramo',
            nombre_via: via.nombre_via,
            nombre_municipio: via.nombre_municipio,
            nombre_estado: via.nombre_estado,
            nro_tramo: Number(tramoNro),
          };

    setGuardando(true);
    try {
      const res = await apiRequest('/incidencias', {
        method: 'POST',
        body: JSON.stringify({ ...form, destino }),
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
          <h2 className="h5 mb-1">Nueva Incidencia (W-05)</h2>
          <p className="text-muted small mb-0">
            RF-CRUD-13: reporta una incidencia sobre un hito o un tramo de vía.
          </p>
        </div>
        <button type="button" className="btn btn-outline-secondary btn-sm" onClick={onCancel}>
          Volver al panel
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
            <h3 className="h6 text-uppercase text-muted mb-3">Descripción y clasificación</h3>
            <div className="row g-3">
              <div className="col-12">
                <label className="form-label">Descripción</label>
                <textarea
                  className="form-control"
                  name="descripcion"
                  rows={4}
                  value={form.descripcion}
                  onChange={handleChange}
                  placeholder="Describe la incidencia observada..."
                  required
                />
              </div>
              <div className="col-md-4">
                <label className="form-label">Tipo de incidencia</label>
                <select
                  className="form-select"
                  name="tipo_incidencia"
                  value={form.tipo_incidencia}
                  onChange={handleChange}
                >
                  {TIPOS_INCIDENCIA.map((tipo) => (
                    <option key={tipo.value} value={tipo.value}>
                      {tipo.label}
                    </option>
                  ))}
                </select>
              </div>
              <div className="col-md-4">
                <label className="form-label">Severidad</label>
                <select
                  className="form-select"
                  name="nivel_severidad"
                  value={form.nivel_severidad}
                  onChange={handleChange}
                >
                  {SEVERIDADES.map((severidad) => (
                    <option key={severidad.value} value={severidad.value}>
                      {severidad.label}
                    </option>
                  ))}
                </select>
              </div>
              <div className="col-md-4">
                <label className="form-label">Fecha estimada de resolución</label>
                <input
                  type="date"
                  className="form-control"
                  name="fecha_estimada_resolucion"
                  min={hoyISO()}
                  value={form.fecha_estimada_resolucion}
                  onChange={handleChange}
                  required
                />
              </div>
            </div>
          </section>

          <section>
            <h3 className="h6 text-uppercase text-muted mb-3">Destino de la incidencia</h3>
            <div className="btn-group mb-3" role="group" aria-label="Tipo de destino">
              <button
                type="button"
                className={`btn btn-sm ${
                  destinoTipo === 'hito' ? 'btn-primary' : 'btn-outline-primary'
                }`}
                onClick={() => setDestinoTipo('hito')}
              >
                Hito
              </button>
              <button
                type="button"
                className={`btn btn-sm ${
                  destinoTipo === 'tramo' ? 'btn-primary' : 'btn-outline-primary'
                }`}
                onClick={() => setDestinoTipo('tramo')}
              >
                Tramo de vía
              </button>
            </div>

            {destinoTipo === 'hito' ? (
              <div className="row g-3">
                <div className="col-12">
                  <label className="form-label">Hito afectado</label>
                  <select
                    className="form-select"
                    value={hitoKey}
                    onChange={(e) => setHitoKey(e.target.value)}
                    disabled={cargando}
                    required
                  >
                    <option value="">Selecciona un hito</option>
                    {catalogos.hitos.map((hito) => (
                      <option key={claveHito(hito)} value={claveHito(hito)}>
                        {hito.nombre_hito} — {hito.nombre_parroquia}, {hito.nombre_municipio},{' '}
                        {hito.nombre_estado}
                      </option>
                    ))}
                  </select>
                </div>
              </div>
            ) : (
              <div className="row g-3">
                <div className="col-md-7">
                  <label className="form-label">Vía</label>
                  <select
                    className="form-select"
                    value={viaKey}
                    onChange={handleViaChange}
                    disabled={cargando || cargandoTramos}
                    required
                  >
                    <option value="">Selecciona una vía</option>
                    {catalogos.vias.map((via) => (
                      <option key={claveVia(via)} value={claveVia(via)}>
                        {via.nombre_via} — {via.nombre_municipio}, {via.nombre_estado}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="col-md-5">
                  <label className="form-label">Tramo</label>
                  <select
                    className="form-select"
                    value={tramoNro}
                    onChange={(e) => setTramoNro(e.target.value)}
                    disabled={!viaKey || cargandoTramos}
                    required
                  >
                    <option value="">
                      {cargandoTramos ? 'Cargando tramos...' : 'Selecciona un tramo'}
                    </option>
                    {catalogos.tramos.map((tramo) => (
                      <option key={tramo.nro_tramo} value={tramo.nro_tramo}>
                        Tramo {tramo.nro_tramo} — {formatoNumero(tramo.longitud_m, 2)} m,{' '}
                        {tramo.condicion_terreno}
                        {tramo.tiene_escalinata ? ', escalinata' : ''}
                      </option>
                    ))}
                  </select>
                </div>
              </div>
            )}
          </section>

          <div className="alert alert-info py-2 mb-0 small">
            Toda incidencia se registra en estado <strong>preliminar</strong> y requiere
            verificación de una institución para pasar a <strong>activo</strong> o{' '}
            <strong>rechazado</strong>.
          </div>

          <div className="d-flex justify-content-end gap-2 border-top pt-3">
            <button type="button" className="btn btn-outline-secondary" onClick={onCancel}>
              Cancelar
            </button>
            <button type="submit" className="btn btn-primary" disabled={guardando || cargando}>
              {guardando ? 'Reportando...' : 'Reportar Incidencia'}
            </button>
          </div>
        </div>
      </form>
    </div>
  );
}
