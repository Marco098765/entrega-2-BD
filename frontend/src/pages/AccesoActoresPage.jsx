// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { useEffect, useState } from 'react';
import { apiRequest } from '../services/api.js';
import DataTable from '../components/DataTable.jsx';

const GRUPOS_SANGUINEOS = ['O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-'];

export default function AccesoActoresPage({ sessionInfo, onRefreshSession }) {
  const { user, db_user, active_role, perfil, accesibilidades = [] } = sessionInfo;

  const [feedback, setFeedback] = useState(null);
  const [pwdForm, setPwdForm] = useState({ contrasena_actual: '', contrasena_nueva: '' });
  const [savingPwd, setSavingPwd] = useState(false);

  // Estado perfil visitante
  const [visPerfil, setVisPerfil] = useState({
    nombres: perfil?.nombres || '',
    apellidos: perfil?.apellidos || '',
    pais_origen: perfil?.pais_origen || '',
    idioma_nativo: perfil?.idioma_nativo || '',
    telefono_emergencia: perfil?.telefono_emergencia || '',
    grupo_sanguineo: perfil?.grupo_sanguineo || 'O+',
  });
  const [nuevaAccesibilidad, setNuevaAccesibilidad] = useState('');
  const [secTestResult, setSecTestResult] = useState(null);

  // Estado perfil institución
  const [instPerfil, setInstPerfil] = useState({
    denominacion_oficial: perfil?.denominacion_oficial || '',
    nivel_territorial: perfil?.nivel_territorial || 'nacional',
    funcionario_enlace: perfil?.funcionario_enlace || '',
    decreto_adscripcion: perfil?.decreto_adscripcion || '',
  });

  // Directorios paginados (solo institución)
  const [dirTab, setDirTab] = useState('instituciones');
  const [instTable, setInstTable] = useState({
    rows: [],
    total: 0,
    page: 1,
    pageSize: 5,
    search: '',
    nivel: '',
    sortCol: 'denominacion_oficial',
    sortDir: 'ASC',
    loading: false,
  });
  const [visTable, setVisTable] = useState({
    rows: [],
    total: 0,
    page: 1,
    pageSize: 5,
    search: '',
    sortCol: 'apellidos',
    sortDir: 'ASC',
    loading: false,
  });

  useEffect(() => {
    if (user?.tipoMiembro === 'VISITANTE' && perfil) {
      setVisPerfil({
        nombres: perfil.nombres,
        apellidos: perfil.apellidos,
        pais_origen: perfil.pais_origen,
        idioma_nativo: perfil.idioma_nativo,
        telefono_emergencia: perfil.telefono_emergencia,
        grupo_sanguineo: perfil.grupo_sanguineo,
      });
    } else if (user?.tipoMiembro === 'INSTITUCION' && perfil) {
      setInstPerfil({
        denominacion_oficial: perfil.denominacion_oficial,
        nivel_territorial: perfil.nivel_territorial,
        funcionario_enlace: perfil.funcionario_enlace,
        decreto_adscripcion: perfil.decreto_adscripcion,
      });
    }
  }, [perfil, user?.tipoMiembro]);

  useEffect(() => {
    if (user?.tipoMiembro !== 'INSTITUCION') return;
    const loadInst = async () => {
      setInstTable((prev) => ({ ...prev, loading: true }));
      try {
        const params = new URLSearchParams({
          page: String(instTable.page),
          pageSize: String(instTable.pageSize),
          sortCol: instTable.sortCol,
          sortDir: instTable.sortDir,
        });
        if (instTable.search) params.set('search', instTable.search);
        if (instTable.nivel) params.set('nivel', instTable.nivel);

        const data = await apiRequest(`/instituciones?${params.toString()}`);
        setInstTable((prev) => ({
          ...prev,
          rows: data.rows,
          total: data.total,
          loading: false,
        }));
      } catch (err) {
        setInstTable((prev) => ({ ...prev, loading: false }));
        setFeedback({ type: 'danger', text: err.message });
      }
    };
    loadInst();
  }, [
    user?.tipoMiembro,
    instTable.page,
    instTable.pageSize,
    instTable.search,
    instTable.nivel,
    instTable.sortCol,
    instTable.sortDir,
  ]);

  useEffect(() => {
    if (user?.tipoMiembro !== 'INSTITUCION') return;
    const loadVis = async () => {
      setVisTable((prev) => ({ ...prev, loading: true }));
      try {
        const params = new URLSearchParams({
          page: String(visTable.page),
          pageSize: String(visTable.pageSize),
          sortCol: visTable.sortCol,
          sortDir: visTable.sortDir,
        });
        if (visTable.search) params.set('search', visTable.search);

        const data = await apiRequest(`/visitantes?${params.toString()}`);
        setVisTable((prev) => ({
          ...prev,
          rows: data.rows,
          total: data.total,
          loading: false,
        }));
      } catch (err) {
        setVisTable((prev) => ({ ...prev, loading: false }));
        setFeedback({ type: 'danger', text: err.message });
      }
    };
    loadVis();
  }, [
    user?.tipoMiembro,
    visTable.page,
    visTable.pageSize,
    visTable.search,
    visTable.sortCol,
    visTable.sortDir,
  ]);

  const handleChangePassword = async (e) => {
    e.preventDefault();
    setFeedback(null);
    setSavingPwd(true);
    try {
      const res = await apiRequest('/auth/change-password', {
        method: 'POST',
        body: JSON.stringify(pwdForm),
      });
      setFeedback({ type: 'success', text: res.message });
      setPwdForm({ contrasena_actual: '', contrasena_nueva: '' });
    } catch (err) {
      setFeedback({ type: 'danger', text: err.message });
    } finally {
      setSavingPwd(false);
    }
  };

  const handleSaveVisitante = async (e) => {
    e.preventDefault();
    setFeedback(null);
    try {
      const res = await apiRequest('/visitantes/me', {
        method: 'PUT',
        body: JSON.stringify(visPerfil),
      });
      setFeedback({ type: 'success', text: res.message });
      await onRefreshSession?.();
    } catch (err) {
      setFeedback({ type: 'danger', text: err.message });
    }
  };

  const handleAddAccesibilidad = async (e) => {
    e.preventDefault();
    if (!nuevaAccesibilidad.trim()) return;
    setFeedback(null);
    try {
      const res = await apiRequest('/visitantes/me/accesibilidad', {
        method: 'POST',
        body: JSON.stringify({ necesidad: nuevaAccesibilidad.trim() }),
      });
      setFeedback({ type: 'success', text: res.message });
      setNuevaAccesibilidad('');
      await onRefreshSession?.();
    } catch (err) {
      setFeedback({ type: 'danger', text: err.message });
    }
  };

  const handleDeleteAccesibilidad = async (necesidad) => {
    setFeedback(null);
    try {
      const res = await apiRequest('/visitantes/me/accesibilidad', {
        method: 'DELETE',
        body: JSON.stringify({ necesidad }),
      });
      setFeedback({ type: 'success', text: res.message });
      await onRefreshSession?.();
    } catch (err) {
      setFeedback({ type: 'danger', text: err.message });
    }
  };

  const handleSaveInstitucion = async (e) => {
    e.preventDefault();
    setFeedback(null);
    try {
      const res = await apiRequest('/instituciones/me', {
        method: 'PUT',
        body: JSON.stringify(instPerfil),
      });
      setFeedback({ type: 'success', text: res.message });
      await onRefreshSession?.();
    } catch (err) {
      setFeedback({ type: 'danger', text: err.message });
    }
  };

  const probarBloqueoPostgreSQL = async () => {
    setSecTestResult(null);
    try {
      await apiRequest('/visitantes');
      setSecTestResult({ ok: false, text: 'Inesperado: permitió consultar visitantes.' });
    } catch (err) {
      setSecTestResult({
        ok: true,
        text: `Bloqueo real de PostgreSQL verificado — HTTP ${err.status}, SQLSTATE ${err.code || 'N/A'}: ${err.message}`,
      });
    }
  };

  return (
    <div className="d-flex flex-column gap-4">
      {feedback && (
        <div className={`alert alert-${feedback.type} mb-0`} role="alert">
          {feedback.text}
        </div>
      )}

      {/* Tarjeta de sesión y cambio de contraseña */}
      <div className="row g-4">
        <div className="col-lg-6">
          <div className="card shadow-sm h-100">
            <div className="card-header bg-white fw-semibold">
              Sesión Activa y Seguridad Lógica en PostgreSQL
            </div>
            <div className="card-body">
              <dl className="row mb-0">
                <dt className="col-sm-5">Usuario</dt>
                <dd className="col-sm-7">{user?.nombreVisible}</dd>
                <dt className="col-sm-5">Tipo de Miembro</dt>
                <dd className="col-sm-7">
                  <span className="badge text-bg-primary">{user?.tipoMiembro}</span>
                </dd>
                <dt className="col-sm-5">Cuenta BD (pool)</dt>
                <dd className="col-sm-7">
                  <code>{db_user}</code>
                </dd>
                <dt className="col-sm-5">Rol PostgreSQL activo</dt>
                <dd className="col-sm-7">
                  <span className="badge text-bg-dark">{active_role}</span>
                </dd>
              </dl>
            </div>
          </div>
        </div>

        <div className="col-lg-6">
          <div className="card shadow-sm h-100">
            <div className="card-header bg-white fw-semibold">
              Cambiar Contraseña (<code>sp_cambiar_contrasena</code>)
            </div>
            <div className="card-body">
              <form onSubmit={handleChangePassword} className="row g-2">
                <div className="col-md-6">
                  <label className="form-label small">Contraseña Actual</label>
                  <input
                    type="password"
                    className="form-control form-control-sm"
                    value={pwdForm.contrasena_actual}
                    onChange={(e) =>
                      setPwdForm((prev) => ({ ...prev, contrasena_actual: e.target.value }))
                    }
                    required
                  />
                </div>
                <div className="col-md-6">
                  <label className="form-label small">Nueva Contraseña (mín. 8)</label>
                  <input
                    type="password"
                    className="form-control form-control-sm"
                    minLength={8}
                    value={pwdForm.contrasena_nueva}
                    onChange={(e) =>
                      setPwdForm((prev) => ({ ...prev, contrasena_nueva: e.target.value }))
                    }
                    required
                  />
                </div>
                <div className="col-12 text-end mt-2">
                  <button type="submit" className="btn btn-sm btn-outline-primary" disabled={savingPwd}>
                    {savingPwd ? 'Actualizando...' : 'Actualizar Contraseña'}
                  </button>
                </div>
              </form>
            </div>
          </div>
        </div>
      </div>

      {/* Vista Visitante */}
      {user?.tipoMiembro === 'VISITANTE' && (
        <>
          <div className="row g-4">
            <div className="col-lg-7">
              <div className="card shadow-sm">
                <div className="card-header bg-white fw-semibold">
                  Mi Perfil de Visitante ({perfil?.tipo_documento}: {perfil?.numero_documento})
                </div>
                <div className="card-body">
                  <form onSubmit={handleSaveVisitante} className="row g-3">
                    <div className="col-md-6">
                      <label className="form-label">Nombres</label>
                      <input
                        type="text"
                        className="form-control"
                        value={visPerfil.nombres}
                        onChange={(e) =>
                          setVisPerfil((prev) => ({ ...prev, nombres: e.target.value }))
                        }
                        required
                      />
                    </div>
                    <div className="col-md-6">
                      <label className="form-label">Apellidos</label>
                      <input
                        type="text"
                        className="form-control"
                        value={visPerfil.apellidos}
                        onChange={(e) =>
                          setVisPerfil((prev) => ({ ...prev, apellidos: e.target.value }))
                        }
                        required
                      />
                    </div>
                    <div className="col-md-6">
                      <label className="form-label">País de Origen</label>
                      <input
                        type="text"
                        className="form-control"
                        value={visPerfil.pais_origen}
                        onChange={(e) =>
                          setVisPerfil((prev) => ({ ...prev, pais_origen: e.target.value }))
                        }
                        required
                      />
                    </div>
                    <div className="col-md-6">
                      <label className="form-label">Idioma Nativo</label>
                      <input
                        type="text"
                        className="form-control"
                        value={visPerfil.idioma_nativo}
                        onChange={(e) =>
                          setVisPerfil((prev) => ({ ...prev, idioma_nativo: e.target.value }))
                        }
                        required
                      />
                    </div>
                    <div className="col-md-6">
                      <label className="form-label">Teléfono de Emergencia</label>
                      <input
                        type="text"
                        className="form-control"
                        value={visPerfil.telefono_emergencia}
                        onChange={(e) =>
                          setVisPerfil((prev) => ({
                            ...prev,
                            telefono_emergencia: e.target.value,
                          }))
                        }
                        required
                      />
                    </div>
                    <div className="col-md-6">
                      <label className="form-label">Grupo Sanguíneo</label>
                      <select
                        className="form-select"
                        value={visPerfil.grupo_sanguineo}
                        onChange={(e) =>
                          setVisPerfil((prev) => ({ ...prev, grupo_sanguineo: e.target.value }))
                        }
                      >
                        {GRUPOS_SANGUINEOS.map((g) => (
                          <option key={g} value={g}>
                            {g}
                          </option>
                        ))}
                      </select>
                    </div>
                    <div className="col-12 d-flex justify-content-between align-items-center">
                      <span className="small text-muted">
                        Puntos de experiencia: <strong>{perfil?.puntos_experiencia ?? 0}</strong>
                      </span>
                      <button type="submit" className="btn btn-primary">
                        Guardar Cambios
                      </button>
                    </div>
                  </form>
                </div>
              </div>
            </div>

            <div className="col-lg-5">
              <div className="card shadow-sm h-100">
                <div className="card-header bg-white fw-semibold">
                  Especificaciones de Accesibilidad
                </div>
                <div className="card-body d-flex flex-column gap-3">
                  <form onSubmit={handleAddAccesibilidad} className="input-group input-group-sm">
                    <input
                      type="text"
                      className="form-control"
                      placeholder="Ej. Requiere rampa de acceso"
                      value={nuevaAccesibilidad}
                      onChange={(e) => setNuevaAccesibilidad(e.target.value)}
                    />
                    <button type="submit" className="btn btn-outline-success">
                      Agregar
                    </button>
                  </form>

                  {accesibilidades.length === 0 ? (
                    <p className="text-muted small mb-0">Sin especificaciones registradas.</p>
                  ) : (
                    <ul className="list-group list-group-flush">
                      {accesibilidades.map((item) => (
                        <li
                          key={item}
                          className="list-group-item d-flex justify-content-between align-items-center px-0"
                        >
                          <span className="small">{item}</span>
                          <button
                            type="button"
                            className="btn btn-sm btn-outline-danger"
                            onClick={() => handleDeleteAccesibilidad(item)}
                          >
                            Quitar
                          </button>
                        </li>
                      ))}
                    </ul>
                  )}
                </div>
              </div>
            </div>
          </div>

          <div className="card shadow-sm border-warning">
            <div className="card-body d-flex flex-wrap justify-content-between align-items-center gap-2">
              <div>
                <strong>Demostración de Seguridad Lógica (SGBD):</strong>{' '}
                <span className="text-muted small">
                  Como visitante (<code>rol_visitante</code>), PostgreSQL debe impedir listar el
                  directorio completo de visitantes.
                </span>
              </div>
              <button
                type="button"
                className="btn btn-sm btn-warning"
                onClick={probarBloqueoPostgreSQL}
              >
                Probar restricción en PostgreSQL
              </button>
            </div>
            {secTestResult && (
              <div className="card-footer bg-white">
                <span className={secTestResult.ok ? 'text-success small' : 'text-danger small'}>
                  {secTestResult.text}
                </span>
              </div>
            )}
          </div>
        </>
      )}

      {/* Vista Institución */}
      {user?.tipoMiembro === 'INSTITUCION' && (
        <>
          <div className="card shadow-sm">
            <div className="card-header bg-white fw-semibold">
              Ficha Institucional ({perfil?.rif_institucional})
            </div>
            <div className="card-body">
              <form onSubmit={handleSaveInstitucion} className="row g-3">
                <div className="col-md-8">
                  <label className="form-label">Denominación Oficial</label>
                  <input
                    type="text"
                    className="form-control"
                    value={instPerfil.denominacion_oficial}
                    onChange={(e) =>
                      setInstPerfil((prev) => ({ ...prev, denominacion_oficial: e.target.value }))
                    }
                    required
                  />
                </div>
                <div className="col-md-4">
                  <label className="form-label">Nivel Territorial</label>
                  <select
                    className="form-select"
                    value={instPerfil.nivel_territorial}
                    onChange={(e) =>
                      setInstPerfil((prev) => ({ ...prev, nivel_territorial: e.target.value }))
                    }
                  >
                    <option value="nacional">Nacional</option>
                    <option value="estadal">Estadal</option>
                    <option value="municipal">Municipal</option>
                  </select>
                </div>
                <div className="col-md-6">
                  <label className="form-label">Funcionario de Enlace</label>
                  <input
                    type="text"
                    className="form-control"
                    value={instPerfil.funcionario_enlace}
                    onChange={(e) =>
                      setInstPerfil((prev) => ({ ...prev, funcionario_enlace: e.target.value }))
                    }
                    required
                  />
                </div>
                <div className="col-md-6">
                  <label className="form-label">Decreto de Adscripción</label>
                  <input
                    type="text"
                    className="form-control"
                    value={instPerfil.decreto_adscripcion}
                    onChange={(e) =>
                      setInstPerfil((prev) => ({ ...prev, decreto_adscripcion: e.target.value }))
                    }
                    required
                  />
                </div>
                <div className="col-12 text-end">
                  <button type="submit" className="btn btn-primary">
                    Actualizar Ficha Institucional
                  </button>
                </div>
              </form>
            </div>
          </div>

          <div>
            <ul className="nav nav-pills mb-3">
              <li className="nav-item">
                <button
                  type="button"
                  className={`nav-link ${dirTab === 'instituciones' ? 'active' : ''}`}
                  onClick={() => setDirTab('instituciones')}
                >
                  Directorio de Instituciones ({instTable.total})
                </button>
              </li>
              <li className="nav-item">
                <button
                  type="button"
                  className={`nav-link ${dirTab === 'visitantes' ? 'active' : ''}`}
                  onClick={() => setDirTab('visitantes')}
                >
                  Directorio de Visitantes ({visTable.total})
                </button>
              </li>
            </ul>

            {dirTab === 'instituciones' ? (
              <div className="d-flex flex-column gap-2">
                <div className="d-flex align-items-center gap-2">
                  <label className="small text-muted mb-0">Filtrar por nivel:</label>
                  <select
                    className="form-select form-select-sm w-auto"
                    value={instTable.nivel}
                    onChange={(e) =>
                      setInstTable((prev) => ({ ...prev, nivel: e.target.value, page: 1 }))
                    }
                  >
                    <option value="">Todos</option>
                    <option value="nacional">Nacional</option>
                    <option value="estadal">Estadal</option>
                    <option value="municipal">Municipal</option>
                  </select>
                </div>

                <DataTable
                  columns={[
                    { key: 'rif_institucional', label: 'RIF', sortable: true },
                    { key: 'denominacion_oficial', label: 'Denominación Oficial', sortable: true },
                    {
                      key: 'nivel_territorial',
                      label: 'Nivel',
                      sortable: true,
                      render: (r) => (
                        <span className="badge text-bg-secondary">{r.nivel_territorial}</span>
                      ),
                    },
                    { key: 'funcionario_enlace', label: 'Enlace' },
                    { key: 'decreto_adscripcion', label: 'Decreto' },
                  ]}
                  rows={instTable.rows.map((r) => ({ ...r, id: r.rif_institucional }))}
                  total={instTable.total}
                  page={instTable.page}
                  pageSize={instTable.pageSize}
                  search={instTable.search}
                  sortCol={instTable.sortCol}
                  sortDir={instTable.sortDir}
                  loading={instTable.loading}
                  searchPlaceholder="Buscar por RIF, nombre o enlace..."
                  onSearchChange={(v) =>
                    setInstTable((prev) => ({ ...prev, search: v, page: 1 }))
                  }
                  onSortChange={(col, dir) =>
                    setInstTable((prev) => ({ ...prev, sortCol: col, sortDir: dir, page: 1 }))
                  }
                  onPageChange={(p) => setInstTable((prev) => ({ ...prev, page: p }))}
                  onPageSizeChange={(s) =>
                    setInstTable((prev) => ({ ...prev, pageSize: s, page: 1 }))
                  }
                />
              </div>
            ) : (
              <DataTable
                columns={[
                  { key: 'numero_documento', label: 'Documento', sortable: true },
                  {
                    key: 'apellidos',
                    label: 'Visitante',
                    sortable: true,
                    render: (r) => `${r.apellidos}, ${r.nombres}`,
                  },
                  { key: 'pais_origen', label: 'País', sortable: true },
                  { key: 'idioma_nativo', label: 'Idioma' },
                  { key: 'grupo_sanguineo', label: 'Sangre' },
                  { key: 'puntos_experiencia', label: 'Puntos', sortable: true },
                ]}
                rows={visTable.rows.map((r) => ({
                  ...r,
                  id: `${r.tipo_documento}-${r.numero_documento}`,
                }))}
                total={visTable.total}
                page={visTable.page}
                pageSize={visTable.pageSize}
                search={visTable.search}
                sortCol={visTable.sortCol}
                sortDir={visTable.sortDir}
                loading={visTable.loading}
                searchPlaceholder="Buscar por documento, nombre o país..."
                onSearchChange={(v) => setVisTable((prev) => ({ ...prev, search: v, page: 1 }))}
                onSortChange={(col, dir) =>
                  setVisTable((prev) => ({ ...prev, sortCol: col, sortDir: dir, page: 1 }))
                }
                onPageChange={(p) => setVisTable((prev) => ({ ...prev, page: p }))}
                onPageSizeChange={(s) =>
                  setVisTable((prev) => ({ ...prev, pageSize: s, page: 1 }))
                }
              />
            )}
          </div>
        </>
      )}
    </div>
  );
}
