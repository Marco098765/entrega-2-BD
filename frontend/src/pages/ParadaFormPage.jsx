// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { useEffect, useState } from 'react';
import { apiRequest } from '../services/api.js';
import {
  MODALIDADES,
  NIVELES_ACCESIBILIDAD,
  ESTADOS_DISPONIBILIDAD,
  EQUIPAMIENTO,
  estadoViaInfo,
  claveVia,
  claveHito,
} from '../utils/paradaCatalogos.js';

function formInicial(editing) {
  if (editing?.parada) {
    const parada = editing.parada;
    return {
      cod_terminal: parada.cod_terminal || '',
      nombre: parada.nombre || '',
      modalidad: parada.modalidad || 'metro',
      nivel_accesibilidad: parada.nivel_accesibilidad || 'total',
      estado_disponibilidad: parada.estado_disponibilidad || 'activa',
      tarifa_basica:
        parada.tarifa_basica === null || parada.tarifa_basica === undefined
          ? ''
          : String(parada.tarifa_basica),
      frecuencia_paso_min:
        parada.frecuencia_paso_min === null || parada.frecuencia_paso_min === undefined
          ? ''
          : String(parada.frecuencia_paso_min),
      aforo_maximo:
        parada.aforo_maximo === null || parada.aforo_maximo === undefined
          ? ''
          : String(parada.aforo_maximo),
      latitud:
        parada.latitud === null || parada.latitud === undefined ? '' : String(parada.latitud),
      longitud:
        parada.longitud === null || parada.longitud === undefined ? '' : String(parada.longitud),
      elevacion:
        parada.elevacion === null || parada.elevacion === undefined ? '' : String(parada.elevacion),
      hora_apertura: parada.hora_apertura || '06:00',
      hora_cierre: parada.hora_cierre || '20:00',
      ...Object.fromEntries(EQUIPAMIENTO.map((item) => [item.field, Boolean(parada[item.field])])),
    };
  }

  return {
    cod_terminal: '',
    nombre: '',
    modalidad: 'metro',
    nivel_accesibilidad: 'total',
    estado_disponibilidad: 'activa',
    tarifa_basica: '15.00',
    frecuencia_paso_min: '10',
    aforo_maximo: '100',
    latitud: '',
    longitud: '',
    elevacion: '',
    hora_apertura: '06:00',
    hora_cierre: '20:00',
    ...Object.fromEntries(EQUIPAMIENTO.map((item) => [item.field, false])),
  };
}

function viasIniciales(editing) {
  return editing?.vias ? editing.vias.map((via) => ({ ...via })) : [];
}

function hitosIniciales(editing) {
  return editing?.hitos ? editing.hitos.map((hito) => ({ ...hito })) : [];
}

export default function ParadaFormPage({ editing, onSaved, onCancel }) {
  const esEdicion = Boolean(editing?.parada);

  const [form, setForm] = useState(() => formInicial(editing));
  const [viasSeleccionadas, setViasSeleccionadas] = useState(() => viasIniciales(editing));
  const [hitosSeleccionados, setHitosSeleccionados] = useState(() => hitosIniciales(editing));
  const [catalogos, setCatalogos] = useState({ vias: [], hitos: [] });
  const [hitoBusqueda, setHitoBusqueda] = useState('');
  const [cargandoCatalogos, setCargandoCatalogos] = useState(true);
  const [guardando, setGuardando] = useState(false);
  const [feedback, setFeedback] = useState(null);

  useEffect(() => {
    let activo = true;

    const cargar = async () => {
      setCargandoCatalogos(true);
      try {
        const [viasRes, hitosRes] = await Promise.all([
          apiRequest('/vias/catalogo'),
          apiRequest('/hitos?pageSize=100&sortCol=nombre_hito&sortDir=ASC'),
        ]);
        if (!activo) return;
        setCatalogos({ vias: viasRes.rows, hitos: hitosRes.rows });
      } catch (err) {
        if (activo) setFeedback({ type: 'danger', text: err.message });
      } finally {
        if (activo) setCargandoCatalogos(false);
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

  const handleEquipamientoChange = (campo, checked) => {
    setForm((prev) => ({ ...prev, [campo]: checked }));
  };

  const toggleVia = (via) => {
    const clave = claveVia(via);
    setViasSeleccionadas((prev) =>
      prev.some((item) => claveVia(item) === clave)
        ? prev.filter((item) => claveVia(item) !== clave)
        : [...prev, via]
    );
  };

  const toggleHito = (hito) => {
    const clave = claveHito(hito);
    setHitosSeleccionados((prev) =>
      prev.some((item) => claveHito(item) === clave)
        ? prev.filter((item) => claveHito(item) !== clave)
        : [...prev, hito]
    );
  };

  const estadoVias = new Map();
  for (const via of catalogos.vias) {
    estadoVias.set(claveVia(via), via.estado_operativo);
  }
  for (const via of viasSeleccionadas) {
    if (!estadoVias.has(claveVia(via))) {
      estadoVias.set(claveVia(via), via.estado_operativo);
    }
  }

  const busqueda = hitoBusqueda.trim().toLowerCase();
  const hitosFiltrados = busqueda
    ? catalogos.hitos.filter((hito) =>
        [hito.nombre_hito, hito.nombre_parroquia, hito.nombre_municipio, hito.nombre_estado]
          .join(' ')
          .toLowerCase()
          .includes(busqueda)
      )
    : catalogos.hitos;

  const validar = () => {
    if (!form.cod_terminal.trim()) return 'El código de terminal es obligatorio.';
    if (!form.nombre.trim()) return 'El nombre de la parada es obligatorio.';

    const tarifa = Number(form.tarifa_basica);
    if (form.tarifa_basica === '' || Number.isNaN(tarifa) || tarifa < 0) {
      return 'La tarifa debe ser un número mayor o igual a 0.';
    }
    if (!Number.isInteger(Number(form.frecuencia_paso_min)) || Number(form.frecuencia_paso_min) < 1) {
      return 'La frecuencia de paso debe ser un entero mayor o igual a 1.';
    }
    if (!Number.isInteger(Number(form.aforo_maximo)) || Number(form.aforo_maximo) < 1) {
      return 'El aforo máximo debe ser un entero mayor o igual a 1.';
    }

    const latitud = Number(form.latitud);
    const longitud = Number(form.longitud);
    const elevacion = Number(form.elevacion);
    if (
      form.latitud === '' ||
      form.longitud === '' ||
      form.elevacion === '' ||
      Number.isNaN(latitud) ||
      Number.isNaN(longitud) ||
      Number.isNaN(elevacion)
    ) {
      return 'Las coordenadas 3D son obligatorias y deben ser numéricas.';
    }
    if (latitud < -90 || latitud > 90) return 'La latitud debe estar entre -90 y 90.';
    if (longitud < -180 || longitud > 180) return 'La longitud debe estar entre -180 y 180.';

    if (!form.hora_apertura || !form.hora_cierre) {
      return 'Las horas de apertura y cierre son obligatorias.';
    }
    if (form.hora_cierre <= form.hora_apertura) {
      return 'La hora de cierre debe ser mayor que la hora de apertura.';
    }

    if (form.estado_disponibilidad === 'activa') {
      const tieneViaHabilitada = viasSeleccionadas.some(
        (via) => estadoVias.get(claveVia(via)) !== 'cierre_total'
      );
      if (!tieneViaHabilitada) {
        return 'Una parada activa requiere al menos una vía habilitada (no cierre_total).';
      }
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

    setGuardando(true);
    try {
      const payload = {
        ...form,
        vias: viasSeleccionadas.map((via) => ({
          nombre_via: via.nombre_via,
          nombre_municipio: via.nombre_municipio,
          nombre_estado: via.nombre_estado,
        })),
        hitos: hitosSeleccionados.map((hito) => ({
          nombre_hito: hito.nombre_hito,
          nombre_parroquia: hito.nombre_parroquia,
          nombre_municipio: hito.nombre_municipio,
          nombre_estado: hito.nombre_estado,
        })),
      };

      const res = await apiRequest('/paradas', {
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
            {esEdicion ? 'Editar Parada de Transporte' : 'Nueva Parada de Transporte'}
          </h2>
          <p className="text-muted small mb-0">
            RF-CRUD-06 y RF-CRUD-07: servicio, accesibilidad, equipamiento y asociaciones con vías
            e hitos.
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
            <h3 className="h6 text-uppercase text-muted mb-3">Identificación y servicio</h3>
            <div className="row g-3">
              <div className="col-md-4">
                <label className="form-label">Código de terminal</label>
                <input
                  type="text"
                  className="form-control"
                  name="cod_terminal"
                  maxLength={20}
                  value={form.cod_terminal}
                  onChange={handleChange}
                  disabled={esEdicion}
                  required
                />
                {esEdicion && (
                  <div className="form-text">El código es la clave de la parada y no se edita.</div>
                )}
              </div>
              <div className="col-md-8">
                <label className="form-label">Nombre de la parada</label>
                <input
                  type="text"
                  className="form-control"
                  name="nombre"
                  maxLength={150}
                  value={form.nombre}
                  onChange={handleChange}
                  required
                />
              </div>
              <div className="col-md-3">
                <label className="form-label">Modalidad</label>
                <select
                  className="form-select"
                  name="modalidad"
                  value={form.modalidad}
                  onChange={handleChange}
                >
                  {MODALIDADES.map((modalidad) => (
                    <option key={modalidad.value} value={modalidad.value}>
                      {modalidad.label}
                    </option>
                  ))}
                </select>
              </div>
              <div className="col-md-3">
                <label className="form-label">Estado</label>
                <select
                  className="form-select"
                  name="estado_disponibilidad"
                  value={form.estado_disponibilidad}
                  onChange={handleChange}
                >
                  {ESTADOS_DISPONIBILIDAD.map((estado) => (
                    <option key={estado.value} value={estado.value}>
                      {estado.label}
                    </option>
                  ))}
                </select>
              </div>
              <div className="col-md-3">
                <label className="form-label">Accesibilidad</label>
                <select
                  className="form-select"
                  name="nivel_accesibilidad"
                  value={form.nivel_accesibilidad}
                  onChange={handleChange}
                >
                  {NIVELES_ACCESIBILIDAD.map((nivel) => (
                    <option key={nivel.value} value={nivel.value}>
                      {nivel.label}
                    </option>
                  ))}
                </select>
              </div>
              <div className="col-md-3">
                <label className="form-label">Tarifa (Bs.)</label>
                <input
                  type="number"
                  step="0.01"
                  min={0}
                  className="form-control"
                  name="tarifa_basica"
                  value={form.tarifa_basica}
                  onChange={handleChange}
                  required
                />
              </div>
              <div className="col-md-4">
                <label className="form-label">Frecuencia de paso (min)</label>
                <input
                  type="number"
                  step="1"
                  min={1}
                  className="form-control"
                  name="frecuencia_paso_min"
                  value={form.frecuencia_paso_min}
                  onChange={handleChange}
                  required
                />
              </div>
              <div className="col-md-4">
                <label className="form-label">Aforo máximo</label>
                <input
                  type="number"
                  step="1"
                  min={1}
                  className="form-control"
                  name="aforo_maximo"
                  value={form.aforo_maximo}
                  onChange={handleChange}
                  required
                />
              </div>
              <div className="col-md-2">
                <label className="form-label">Apertura</label>
                <input
                  type="time"
                  className="form-control"
                  name="hora_apertura"
                  value={form.hora_apertura}
                  onChange={handleChange}
                  required
                />
              </div>
              <div className="col-md-2">
                <label className="form-label">Cierre</label>
                <input
                  type="time"
                  className="form-control"
                  name="hora_cierre"
                  value={form.hora_cierre}
                  onChange={handleChange}
                  required
                />
              </div>
            </div>
          </section>

          <section>
            <h3 className="h6 text-uppercase text-muted mb-3">Ubicación 3D</h3>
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
                  placeholder="10.505200"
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
                  placeholder="-66.915400"
                  required
                />
              </div>
              <div className="col-md-4">
                <label className="form-label">Elevación (m)</label>
                <input
                  type="number"
                  step="0.01"
                  className="form-control"
                  name="elevacion"
                  value={form.elevacion}
                  onChange={handleChange}
                  placeholder="897.00"
                  required
                />
              </div>
            </div>
          </section>

          <section>
            <h3 className="h6 text-uppercase text-muted mb-3">Equipamiento (RF-CRUD-07)</h3>
            <div className="row g-2">
              {EQUIPAMIENTO.map((item) => (
                <div className="col-md-4" key={item.field}>
                  <div className="form-check form-switch">
                    <input
                      className="form-check-input"
                      type="checkbox"
                      role="switch"
                      id={`equipamiento-${item.field}`}
                      checked={form[item.field]}
                      onChange={(e) => handleEquipamientoChange(item.field, e.target.checked)}
                    />
                    <label className="form-check-label" htmlFor={`equipamiento-${item.field}`}>
                      {item.label}
                    </label>
                  </div>
                </div>
              ))}
            </div>
          </section>

          <section>
            <div className="d-flex justify-content-between align-items-center mb-2">
              <h3 className="h6 text-uppercase text-muted mb-0">Vías asociadas</h3>
              <span className="badge text-bg-secondary">{viasSeleccionadas.length}</span>
            </div>
            <div className="border rounded p-2" style={{ maxHeight: '280px', overflowY: 'auto' }}>
              {catalogos.vias.map((via, index) => {
                const clave = claveVia(via);
                const seleccionada = viasSeleccionadas.some((item) => claveVia(item) === clave);
                const cerrada = via.estado_operativo === 'cierre_total';
                const info = estadoViaInfo(via.estado_operativo);

                return (
                  <div
                    className="d-flex justify-content-between align-items-start gap-2 py-1 border-bottom"
                    key={clave}
                  >
                    <div className="form-check mb-0">
                      <input
                        className="form-check-input"
                        type="checkbox"
                        id={`via-${index}`}
                        checked={seleccionada}
                        disabled={cerrada && !seleccionada}
                        onChange={() => toggleVia(via)}
                      />
                      <label className="form-check-label small" htmlFor={`via-${index}`}>
                        {via.nombre_via}{' '}
                        <span className="text-muted">
                          · {via.nombre_municipio}, {via.nombre_estado}
                        </span>
                      </label>
                      {seleccionada && cerrada && (
                        <div className="text-danger small">
                          Asociación existente conservada: la vía está en cierre_total.
                        </div>
                      )}
                    </div>
                    <span className={`badge text-bg-${info.color}`}>{info.label}</span>
                  </div>
                );
              })}
              {catalogos.vias.length === 0 && (
                <span className="text-muted small">No hay vías en el catálogo.</span>
              )}
            </div>
            <p className="small text-muted mt-2 mb-0">
              {form.estado_disponibilidad === 'activa'
                ? 'Una parada activa requiere al menos una vía habilitada (no cierre_total).'
                : 'Para este estado las vías son opcionales.'}
            </p>
          </section>

          <section>
            <div className="d-flex justify-content-between align-items-center mb-2">
              <h3 className="h6 text-uppercase text-muted mb-0">Hitos asociados</h3>
              <span className="badge text-bg-secondary">{hitosSeleccionados.length}</span>
            </div>
            <input
              type="search"
              className="form-control form-control-sm mb-2"
              placeholder="Filtrar hitos por nombre, parroquia o estado..."
              value={hitoBusqueda}
              onChange={(e) => setHitoBusqueda(e.target.value)}
            />
            <div className="border rounded p-2" style={{ maxHeight: '260px', overflowY: 'auto' }}>
              {hitosFiltrados.map((hito, index) => {
                const clave = claveHito(hito);
                const seleccionado = hitosSeleccionados.some(
                  (item) => claveHito(item) === clave
                );
                return (
                  <div className="form-check py-1" key={clave}>
                    <input
                      className="form-check-input"
                      type="checkbox"
                      id={`hito-${index}`}
                      checked={seleccionado}
                      onChange={() => toggleHito(hito)}
                    />
                    <label className="form-check-label small" htmlFor={`hito-${index}`}>
                      {hito.nombre_hito}{' '}
                      <span className="text-muted">
                        · {hito.nombre_parroquia}, {hito.nombre_municipio}, {hito.nombre_estado}
                      </span>
                    </label>
                  </div>
                );
              })}
              {hitosFiltrados.length === 0 && (
                <span className="text-muted small">No hay hitos que coincidan con la búsqueda.</span>
              )}
            </div>
          </section>

          <div className="d-flex justify-content-end gap-2 border-top pt-3">
            <button type="button" className="btn btn-outline-secondary" onClick={onCancel}>
              Cancelar
            </button>
            <button
              type="submit"
              className="btn btn-primary"
              disabled={guardando || cargandoCatalogos}
            >
              {guardando
                ? 'Guardando...'
                : esEdicion
                ? 'Guardar Cambios'
                : 'Crear Parada'}
            </button>
          </div>
        </div>
      </form>
    </div>
  );
}
