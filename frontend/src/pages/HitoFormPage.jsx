// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { useEffect, useState } from 'react';
import { apiRequest } from '../services/api.js';
import {
  ESTADOS_OPERATIVOS,
  ESTADOS_CONSERVACION,
  DIAS_SEMANA,
  COORDENADAS_DEMO,
} from '../utils/hitoCatalogos.js';

const HORARIO_BASE = { dia_semana: 'lunes', hora_apertura: '09:00', hora_cierre: '17:00' };

function formInicial(editing) {
  if (editing?.hito) {
    const hito = editing.hito;
    return {
      nombre_hito: hito.nombre_hito || '',
      nombre_parroquia: hito.nombre_parroquia || '',
      nombre_municipio: hito.nombre_municipio || '',
      nombre_estado: hito.nombre_estado || '',
      descripcion: hito.descripcion || '',
      estado_operativo: hito.estado_operativo || 'disponible',
      estado_conservacion: hito.estado_conservacion || 'bueno',
      libre_acceso: Boolean(hito.libre_acceso),
      latitud: hito.latitud === null || hito.latitud === undefined ? '' : String(hito.latitud),
      longitud: hito.longitud === null || hito.longitud === undefined ? '' : String(hito.longitud),
      elevacion: hito.elevacion === null || hito.elevacion === undefined ? '' : String(hito.elevacion),
    };
  }

  return {
    nombre_hito: '',
    nombre_parroquia: '',
    nombre_municipio: '',
    nombre_estado: '',
    descripcion: '',
    estado_operativo: 'disponible',
    estado_conservacion: 'bueno',
    libre_acceso: false,
    latitud: '',
    longitud: '',
    elevacion: '',
  };
}

function horariosIniciales(editing) {
  if (editing?.horarios?.length) {
    return editing.horarios.map((horario) => ({ ...horario }));
  }
  if (editing?.hito?.libre_acceso) {
    return [];
  }
  return [{ ...HORARIO_BASE }];
}

export default function HitoFormPage({ editing, onSaved, onCancel, onGoAnclajes }) {
  const esEdicion = Boolean(editing?.hito);

  const [form, setForm] = useState(() => formInicial(editing));
  const [categorias, setCategorias] = useState(() =>
    editing?.categorias ? [...editing.categorias] : []
  );
  const [horarios, setHorarios] = useState(() => horariosIniciales(editing));
  const [catalogos, setCatalogos] = useState({
    estados: [],
    municipios: [],
    parroquias: [],
    categorias: [],
  });
  const [cargandoCatalogos, setCargandoCatalogos] = useState(true);
  const [guardando, setGuardando] = useState(false);
  const [feedback, setFeedback] = useState(null);

  useEffect(() => {
    let activo = true;

    const cargar = async () => {
      setCargandoCatalogos(true);
      try {
        const [estadosRes, categoriasRes] = await Promise.all([
          apiRequest('/territorio/estados'),
          apiRequest('/territorio/categorias'),
        ]);
        if (!activo) return;

        setCatalogos({
          estados: estadosRes.rows,
          categorias: categoriasRes.rows,
          municipios: [],
          parroquias: [],
        });

        if (editing?.hito) {
          const municipiosRes = await apiRequest(
            `/territorio/municipios?estado=${encodeURIComponent(editing.hito.nombre_estado)}`
          );
          if (!activo) return;
          setCatalogos((prev) => ({ ...prev, municipios: municipiosRes.rows }));

          const parroquiasRes = await apiRequest(
            `/territorio/parroquias?estado=${encodeURIComponent(
              editing.hito.nombre_estado
            )}&municipio=${encodeURIComponent(editing.hito.nombre_municipio)}`
          );
          if (!activo) return;
          setCatalogos((prev) => ({ ...prev, parroquias: parroquiasRes.rows }));
        }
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
  }, [editing]);

  const handleChange = (e) => {
    const { name, value } = e.target;
    setForm((prev) => ({ ...prev, [name]: value }));
  };

  const handleEstadoChange = async (e) => {
    const estado = e.target.value;
    setForm((prev) => ({
      ...prev,
      nombre_estado: estado,
      nombre_municipio: '',
      nombre_parroquia: '',
    }));
    setCatalogos((prev) => ({ ...prev, municipios: [], parroquias: [] }));

    if (!estado) return;
    try {
      const data = await apiRequest(
        `/territorio/municipios?estado=${encodeURIComponent(estado)}`
      );
      setCatalogos((prev) => ({ ...prev, municipios: data.rows }));
    } catch (err) {
      setFeedback({ type: 'danger', text: err.message });
    }
  };

  const handleMunicipioChange = async (e) => {
    const municipio = e.target.value;
    setForm((prev) => ({ ...prev, nombre_municipio: municipio, nombre_parroquia: '' }));
    setCatalogos((prev) => ({ ...prev, parroquias: [] }));

    if (!municipio) return;
    try {
      const data = await apiRequest(
        `/territorio/parroquias?estado=${encodeURIComponent(
          form.nombre_estado
        )}&municipio=${encodeURIComponent(municipio)}`
      );
      setCatalogos((prev) => ({ ...prev, parroquias: data.rows }));
    } catch (err) {
      setFeedback({ type: 'danger', text: err.message });
    }
  };

  const handleLibreAccesoChange = (e) => {
    const checked = e.target.checked;
    setForm((prev) => ({ ...prev, libre_acceso: checked }));

    if (checked) {
      setHorarios([]);
    } else if (horarios.length === 0) {
      setHorarios([{ ...HORARIO_BASE }]);
    }
  };

  const toggleCategoria = (nombreCategoria) => {
    setCategorias((prev) =>
      prev.includes(nombreCategoria)
        ? prev.filter((categoria) => categoria !== nombreCategoria)
        : [...prev, nombreCategoria]
    );
  };

  const actualizarHorario = (index, campo, valor) => {
    setHorarios((prev) =>
      prev.map((horario, i) => (i === index ? { ...horario, [campo]: valor } : horario))
    );
  };

  const agregarHorario = () => {
    setHorarios((prev) => [...prev, { ...HORARIO_BASE }]);
  };

  const quitarHorario = (index) => {
    setHorarios((prev) => prev.filter((_, i) => i !== index));
  };

  const usarCoordenadasDemo = () => {
    setForm((prev) => ({
      ...prev,
      latitud: COORDENADAS_DEMO.latitud,
      longitud: COORDENADAS_DEMO.longitud,
      elevacion: COORDENADAS_DEMO.elevacion,
    }));
  };

  const validar = () => {
    if (!form.nombre_hito.trim()) return 'El nombre del hito es obligatorio.';
    if (!form.nombre_estado || !form.nombre_municipio || !form.nombre_parroquia) {
      return 'Debes seleccionar estado, municipio y parroquia.';
    }
    if (categorias.length === 0) return 'Debes seleccionar al menos una categoría.';
    if (!form.libre_acceso && horarios.length === 0) {
      return 'Debes registrar al menos un horario de visita.';
    }
    if (!form.latitud || !form.longitud || !form.elevacion) {
      return 'Las coordenadas 3D (latitud, longitud y elevación) son obligatorias.';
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
        libre_acceso: Boolean(form.libre_acceso),
        categorias,
        horarios: form.libre_acceso ? [] : horarios,
      };
      const res = await apiRequest('/hitos', {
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
          <h2 className="h5 mb-1">{esEdicion ? 'Editar Hito (W-03)' : 'Nuevo Hito (W-03)'}</h2>
          <p className="text-muted small mb-0">
            Coordenadas 3D decimales, categorías múltiples y libre acceso excluyente con horarios.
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
          {/* Identificación y territorio */}
          <section>
            <h3 className="h6 text-uppercase text-muted mb-3">Identificación y territorio</h3>
            <div className="row g-3">
              <div className="col-md-8">
                <label className="form-label">Nombre del hito</label>
                <input
                  type="text"
                  className="form-control"
                  name="nombre_hito"
                  maxLength={150}
                  value={form.nombre_hito}
                  onChange={handleChange}
                  disabled={esEdicion}
                  required
                />
              </div>
              <div className="col-md-4">
                <label className="form-label">Estado</label>
                <select
                  className="form-select"
                  value={form.nombre_estado}
                  onChange={handleEstadoChange}
                  disabled={esEdicion || cargandoCatalogos}
                  required
                >
                  <option value="">Selecciona un estado</option>
                  {catalogos.estados.map((estado) => (
                    <option key={estado.nombre_estado} value={estado.nombre_estado}>
                      {estado.nombre_estado}
                    </option>
                  ))}
                </select>
              </div>
              <div className="col-md-4">
                <label className="form-label">Municipio</label>
                <select
                  className="form-select"
                  value={form.nombre_municipio}
                  onChange={handleMunicipioChange}
                  disabled={esEdicion || !form.nombre_estado}
                  required
                >
                  <option value="">Selecciona un municipio</option>
                  {catalogos.municipios.map((municipio) => (
                    <option
                      key={`${municipio.nombre_municipio}-${municipio.nombre_estado}`}
                      value={municipio.nombre_municipio}
                    >
                      {municipio.nombre_municipio}
                    </option>
                  ))}
                </select>
              </div>
              <div className="col-md-4">
                <label className="form-label">Parroquia</label>
                <select
                  className="form-select"
                  value={form.nombre_parroquia}
                  onChange={handleChange}
                  name="nombre_parroquia"
                  disabled={esEdicion || !form.nombre_municipio}
                  required
                >
                  <option value="">Selecciona una parroquia</option>
                  {catalogos.parroquias.map((parroquia) => (
                    <option
                      key={`${parroquia.nombre_parroquia}-${parroquia.nombre_municipio}`}
                      value={parroquia.nombre_parroquia}
                    >
                      {parroquia.nombre_parroquia}
                    </option>
                  ))}
                </select>
              </div>
              <div className="col-12">
                <label className="form-label">Descripción</label>
                <textarea
                  className="form-control"
                  name="descripcion"
                  rows={3}
                  value={form.descripcion}
                  onChange={handleChange}
                  placeholder="Descripción patrimonial o turística del hito..."
                />
              </div>
              {esEdicion && (
                <div className="col-12">
                  <div className="alert alert-light border py-2 mb-0 small">
                    El nombre y la ubicación territorial forman la clave natural del hito y no se
                    editan en este sprint. Puedes modificar descripción, estado, conservación,
                    categorías, horarios y coordenadas.
                  </div>
                </div>
              )}
            </div>
          </section>

          {/* Estado y acceso */}
          <section>
            <h3 className="h6 text-uppercase text-muted mb-3">Estado y acceso</h3>
            <div className="row g-3">
              <div className="col-md-6">
                <label className="form-label">Estado operativo</label>
                <select
                  className="form-select"
                  name="estado_operativo"
                  value={form.estado_operativo}
                  onChange={handleChange}
                  required
                >
                  {ESTADOS_OPERATIVOS.map((estado) => (
                    <option key={estado.value} value={estado.value}>
                      {estado.label}
                    </option>
                  ))}
                </select>
              </div>
              <div className="col-md-6">
                <label className="form-label">Estado de conservación</label>
                <select
                  className="form-select"
                  name="estado_conservacion"
                  value={form.estado_conservacion}
                  onChange={handleChange}
                  required
                >
                  {ESTADOS_CONSERVACION.map((estado) => (
                    <option key={estado.value} value={estado.value}>
                      {estado.label}
                    </option>
                  ))}
                </select>
              </div>
              <div className="col-12">
                <div className="form-check form-switch">
                  <input
                    className="form-check-input"
                    type="checkbox"
                    role="switch"
                    id="libre_acceso"
                    checked={form.libre_acceso}
                    onChange={handleLibreAccesoChange}
                  />
                  <label className="form-check-label" htmlFor="libre_acceso">
                    Hito de libre acceso (no requiere horarios de visita)
                  </label>
                </div>
              </div>
            </div>

            {form.libre_acceso ? (
              <div className="alert alert-info py-2 mt-3 mb-0 small">
                Los hitos de libre acceso no pueden tener horarios registrados. Al activar esta
                opción se eliminarán los horarios actuales al guardar (disparadores de la BD).
              </div>
            ) : (
              <div className="mt-3">
                <div className="d-flex justify-content-between align-items-center mb-2">
                  <label className="form-label mb-0">Horarios de visita</label>
                  <button
                    type="button"
                    className="btn btn-sm btn-outline-primary"
                    onClick={agregarHorario}
                  >
                    + Agregar horario
                  </button>
                </div>
                <div className="table-responsive">
                  <table className="table table-sm align-middle mb-2">
                    <thead className="table-light">
                      <tr>
                        <th style={{ width: '30%' }}>Día</th>
                        <th style={{ width: '25%' }}>Apertura</th>
                        <th style={{ width: '25%' }}>Cierre</th>
                        <th className="text-end">Acción</th>
                      </tr>
                    </thead>
                    <tbody>
                      {horarios.map((horario, index) => (
                        <tr key={index}>
                          <td>
                            <select
                              className="form-select form-select-sm"
                              value={horario.dia_semana}
                              onChange={(e) =>
                                actualizarHorario(index, 'dia_semana', e.target.value)
                              }
                            >
                              {DIAS_SEMANA.map((dia) => (
                                <option key={dia.value} value={dia.value}>
                                  {dia.label}
                                </option>
                              ))}
                            </select>
                          </td>
                          <td>
                            <input
                              type="time"
                              className="form-control form-control-sm"
                              value={horario.hora_apertura}
                              onChange={(e) =>
                                actualizarHorario(index, 'hora_apertura', e.target.value)
                              }
                              required
                            />
                          </td>
                          <td>
                            <input
                              type="time"
                              className="form-control form-control-sm"
                              value={horario.hora_cierre}
                              onChange={(e) =>
                                actualizarHorario(index, 'hora_cierre', e.target.value)
                              }
                              required
                            />
                          </td>
                          <td className="text-end">
                            <button
                              type="button"
                              className="btn btn-sm btn-outline-danger"
                              onClick={() => quitarHorario(index)}
                              disabled={horarios.length <= 1}
                            >
                              Quitar
                            </button>
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
                {horarios.length === 0 && (
                  <p className="text-danger small mb-0">
                    Debes registrar al menos un horario o marcar el hito como libre acceso.
                  </p>
                )}
              </div>
            )}
          </section>

          {/* Categorías */}
          <section>
            <h3 className="h6 text-uppercase text-muted mb-3">Categorías del hito</h3>
            <div className="row g-2">
              {catalogos.categorias.map((categoria, index) => (
                <div className="col-md-4" key={categoria.nombre_categoria}>
                  <div className="form-check">
                    <input
                      className="form-check-input"
                      type="checkbox"
                      id={`categoria-${index}`}
                      checked={categorias.includes(categoria.nombre_categoria)}
                      onChange={() => toggleCategoria(categoria.nombre_categoria)}
                    />
                    <label className="form-check-label small" htmlFor={`categoria-${index}`}>
                      {categoria.nombre_categoria}
                    </label>
                  </div>
                </div>
              ))}
            </div>
            <p className="small text-muted mt-2 mb-0">
              Seleccionadas: <strong>{categorias.length}</strong> (mínimo 1, según
              <code> trg_hito_categoria_minimo_una_deferred</code>).
            </p>
          </section>

          {/* Coordenadas 3D */}
          <section>
            <div className="d-flex flex-wrap justify-content-between align-items-center mb-3 gap-2">
              <h3 className="h6 text-uppercase text-muted mb-0">Coordenadas 3D decimales</h3>
              <button
                type="button"
                className="btn btn-sm btn-outline-secondary"
                onClick={usarCoordenadasDemo}
              >
                Usar coordenadas demo (Plaza Bolívar)
              </button>
            </div>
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
                  placeholder="10.506000"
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
                  placeholder="-66.914600"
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
                  placeholder="900.00"
                  required
                />
              </div>
            </div>
          </section>

          <div className="d-flex flex-wrap justify-content-between align-items-center gap-2 border-top pt-3">
            <div>
              {esEdicion && (
                <button
                  type="button"
                  className="btn btn-outline-dark"
                  onClick={() => onGoAnclajes?.(editing.hito)}
                >
                  Gestionar Anclajes RA (Sprint 5)
                </button>
              )}
            </div>
            <div className="d-flex gap-2">
              <button type="button" className="btn btn-outline-secondary" onClick={onCancel}>
                Cancelar
              </button>
              <button
                type="submit"
                className="btn btn-primary"
                disabled={guardando || cargandoCatalogos}
              >
                {guardando ? 'Guardando...' : esEdicion ? 'Guardar Cambios' : 'Crear Hito'}
              </button>
            </div>
          </div>
        </div>
      </form>
    </div>
  );
}
