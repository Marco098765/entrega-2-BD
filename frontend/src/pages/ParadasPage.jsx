// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { useEffect, useState } from 'react';
import { apiRequest } from '../services/api.js';
import DataTable from '../components/DataTable.jsx';
import ParadaFormPage from './ParadaFormPage.jsx';
import ViasPanel from './ViasPanel.jsx';
import {
  MODALIDADES,
  ESTADOS_DISPONIBILIDAD,
  EQUIPAMIENTO,
  modalidadInfo,
  nivelAccesibilidadInfo,
  estadoDisponibilidadInfo,
  estadoViaInfo,
  tipoViaLabel,
  formatoNumero,
} from '../utils/paradaCatalogos.js';

const FILTROS_INICIALES = { modalidad: '', estado: '' };

function FichaParada({ data }) {
  const parada = data.parada;
  const modalidad = modalidadInfo(parada.modalidad);
  const estado = estadoDisponibilidadInfo(parada.estado_disponibilidad);
  const accesibilidad = nivelAccesibilidadInfo(parada.nivel_accesibilidad);

  return (
    <div className="d-flex flex-column gap-3">
      <div className="d-flex flex-wrap gap-2">
        <span className={`badge text-bg-${modalidad.color}`}>{modalidad.label}</span>
        <span className={`badge text-bg-${estado.color}`}>{estado.label}</span>
        <span className={`badge text-bg-${accesibilidad.color}`}>
          Accesibilidad: {accesibilidad.label}
        </span>
      </div>

      <div className="row g-2">
        <div className="col-6 col-md-3">
          <div className="border rounded p-2 text-center h-100">
            <div className="h6 mb-0">Bs. {formatoNumero(parada.tarifa_basica)}</div>
            <small className="text-muted">Tarifa</small>
          </div>
        </div>
        <div className="col-6 col-md-3">
          <div className="border rounded p-2 text-center h-100">
            <div className="h6 mb-0">{parada.frecuencia_paso_min} min</div>
            <small className="text-muted">Frecuencia</small>
          </div>
        </div>
        <div className="col-6 col-md-3">
          <div className="border rounded p-2 text-center h-100">
            <div className="h6 mb-0">{parada.aforo_maximo}</div>
            <small className="text-muted">Aforo máximo</small>
          </div>
        </div>
        <div className="col-6 col-md-3">
          <div className="border rounded p-2 text-center h-100">
            <div className="h6 mb-0">
              {parada.hora_apertura}–{parada.hora_cierre}
            </div>
            <small className="text-muted">Horario</small>
          </div>
        </div>
      </div>

      <div>
        <h6 className="text-uppercase text-muted small mb-2">Ubicación 3D</h6>
        <div className="row g-2 small">
          <div className="col-md-4">
            <strong>Latitud:</strong> {formatoNumero(parada.latitud, 6)}
          </div>
          <div className="col-md-4">
            <strong>Longitud:</strong> {formatoNumero(parada.longitud, 6)}
          </div>
          <div className="col-md-4">
            <strong>Elevación:</strong> {formatoNumero(parada.elevacion)} m
          </div>
        </div>
      </div>

      <div>
        <h6 className="text-uppercase text-muted small mb-2">Equipamiento</h6>
        <div className="d-flex flex-wrap gap-1">
          {EQUIPAMIENTO.map((item) => (
            <span
              key={item.field}
              className={`badge ${
                parada[item.field] ? 'text-bg-success' : 'text-bg-light border text-muted'
              }`}
            >
              {item.label}: {parada[item.field] ? 'Sí' : 'No'}
            </span>
          ))}
        </div>
      </div>

      <div>
        <h6 className="text-uppercase text-muted small mb-2">
          Vías asociadas ({data.vias.length})
        </h6>
        {data.vias.length === 0 ? (
          <span className="text-muted small">Sin vías asociadas.</span>
        ) : (
          <div className="table-responsive">
            <table className="table table-sm table-striped mb-0">
              <thead className="table-light">
                <tr>
                  <th>Vía</th>
                  <th>Territorio</th>
                  <th>Tipo</th>
                  <th>Estado</th>
                </tr>
              </thead>
              <tbody>
                {data.vias.map((via) => {
                  const info = estadoViaInfo(via.estado_operativo);
                  return (
                    <tr key={`${via.nombre_via}-${via.nombre_municipio}-${via.nombre_estado}`}>
                      <td>{via.nombre_via}</td>
                      <td className="small text-muted">
                        {via.nombre_municipio}, {via.nombre_estado}
                      </td>
                      <td>{tipoViaLabel(via.tipo_via)}</td>
                      <td>
                        <span className={`badge text-bg-${info.color}`}>{info.label}</span>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}
      </div>

      <div>
        <h6 className="text-uppercase text-muted small mb-2">
          Hitos asociados ({data.hitos.length})
        </h6>
        {data.hitos.length === 0 ? (
          <span className="text-muted small">Sin hitos asociados.</span>
        ) : (
          <ul className="list-group list-group-flush">
            {data.hitos.map((hito) => (
              <li
                key={`${hito.nombre_hito}-${hito.nombre_parroquia}-${hito.nombre_estado}`}
                className="list-group-item px-0 py-1"
              >
                <div className="small fw-semibold">{hito.nombre_hito}</div>
                <div className="small text-muted">
                  {hito.nombre_parroquia}, {hito.nombre_municipio}, {hito.nombre_estado}
                </div>
              </li>
            ))}
          </ul>
        )}
      </div>
    </div>
  );
}

export default function ParadasPage({ sessionInfo }) {
  const esInstitucion = sessionInfo?.user?.tipoMiembro === 'INSTITUCION';

  const [tab, setTab] = useState('paradas');
  const [vista, setVista] = useState('list');
  const [editando, setEditando] = useState(null);
  const [feedback, setFeedback] = useState(null);
  const [refreshKey, setRefreshKey] = useState(0);

  const [listado, setListado] = useState({
    rows: [],
    total: 0,
    page: 1,
    pageSize: 10,
    search: '',
    sortCol: 'nombre',
    sortDir: 'ASC',
    loading: false,
  });
  const [searchInput, setSearchInput] = useState('');
  const [filtros, setFiltros] = useState(FILTROS_INICIALES);

  const [ficha, setFicha] = useState({ open: false, loading: false, data: null, error: null });
  const [eliminando, setEliminando] = useState(null);
  const [borrando, setBorrando] = useState(false);

  useEffect(() => {
    const timer = setTimeout(() => {
      setListado((prev) =>
        prev.search === searchInput ? prev : { ...prev, search: searchInput, page: 1 }
      );
    }, 350);
    return () => clearTimeout(timer);
  }, [searchInput]);

  useEffect(() => {
    if (tab !== 'paradas') return undefined;

    let activo = true;

    const cargar = async () => {
      setListado((prev) => ({ ...prev, loading: true }));
      try {
        const params = new URLSearchParams({
          page: String(listado.page),
          pageSize: String(listado.pageSize),
          sortCol: listado.sortCol,
          sortDir: listado.sortDir,
        });
        if (listado.search) params.set('search', listado.search);
        if (filtros.modalidad) params.set('modalidad', filtros.modalidad);
        if (filtros.estado) params.set('estado', filtros.estado);

        const data = await apiRequest(`/paradas?${params.toString()}`);
        if (!activo) return;
        setListado((prev) => ({
          ...prev,
          rows: data.rows,
          total: data.total,
          loading: false,
        }));
      } catch (err) {
        if (!activo) return;
        setListado((prev) => ({ ...prev, rows: [], total: 0, loading: false }));
        setFeedback({ type: 'danger', text: err.message });
      }
    };

    cargar();
    return () => {
      activo = false;
    };
  }, [
    tab,
    listado.page,
    listado.pageSize,
    listado.search,
    listado.sortCol,
    listado.sortDir,
    filtros.modalidad,
    filtros.estado,
    refreshKey,
  ]);

  const abrirFicha = async (parada) => {
    setFicha({ open: true, loading: true, data: null, error: null });
    try {
      const data = await apiRequest(
        `/paradas/detalle?cod_terminal=${encodeURIComponent(parada.cod_terminal)}`
      );
      setFicha({ open: true, loading: false, data, error: null });
    } catch (err) {
      setFicha({ open: true, loading: false, data: null, error: err.message });
    }
  };

  const cerrarFicha = () => {
    setFicha({ open: false, loading: false, data: null, error: null });
  };

  const abrirFormulario = async (parada) => {
    setFeedback(null);
    if (!parada) {
      setEditando(null);
      setVista('form');
      return;
    }

    try {
      const data = await apiRequest(
        `/paradas/detalle?cod_terminal=${encodeURIComponent(parada.cod_terminal)}`
      );
      setEditando(data);
      setVista('form');
    } catch (err) {
      setFeedback({ type: 'danger', text: err.message });
    }
  };

  const handleSaved = (res) => {
    setVista('list');
    setEditando(null);
    setFeedback({ type: 'success', text: res?.message || 'Parada guardada correctamente.' });
    setListado((prev) => ({ ...prev, page: 1 }));
    setRefreshKey((key) => key + 1);
  };

  const confirmarEliminar = async () => {
    if (!eliminando) return;
    setBorrando(true);
    try {
      const res = await apiRequest(
        `/paradas?cod_terminal=${encodeURIComponent(eliminando.cod_terminal)}`,
        { method: 'DELETE' }
      );
      setFeedback({ type: 'success', text: res.message });
      setEliminando(null);

      if (listado.rows.length === 1 && listado.page > 1) {
        setListado((prev) => ({ ...prev, page: prev.page - 1 }));
      } else {
        setRefreshKey((key) => key + 1);
      }
    } catch (err) {
      setFeedback({ type: 'danger', text: err.message });
      setEliminando(null);
    } finally {
      setBorrando(false);
    }
  };

  if (vista === 'form') {
    return (
      <ParadaFormPage
        editing={editando}
        onSaved={handleSaved}
        onCancel={() => {
          setVista('list');
          setEditando(null);
        }}
      />
    );
  }

  const columnas = [
    {
      key: 'cod_terminal',
      label: 'Código',
      sortable: true,
      render: (row) => <code className="small">{row.cod_terminal}</code>,
    },
    {
      key: 'nombre',
      label: 'Parada',
      sortable: true,
      render: (row) => <span className="fw-semibold">{row.nombre}</span>,
    },
    {
      key: 'modalidad',
      label: 'Modalidad',
      sortable: true,
      render: (row) => {
        const info = modalidadInfo(row.modalidad);
        return <span className={`badge text-bg-${info.color}`}>{info.label}</span>;
      },
    },
    {
      key: 'estado_disponibilidad',
      label: 'Estado',
      sortable: true,
      render: (row) => {
        const info = estadoDisponibilidadInfo(row.estado_disponibilidad);
        return <span className={`badge text-bg-${info.color}`}>{info.label}</span>;
      },
    },
    {
      key: 'nivel_accesibilidad',
      label: 'Accesibilidad',
      render: (row) => {
        const info = nivelAccesibilidadInfo(row.nivel_accesibilidad);
        return <span className={`badge text-bg-${info.color}`}>{info.label}</span>;
      },
    },
    {
      key: 'tarifa_basica',
      label: 'Tarifa',
      sortable: true,
      render: (row) => `Bs. ${formatoNumero(row.tarifa_basica)}`,
    },
    {
      key: 'servicio',
      label: 'Servicio',
      render: (row) => (
        <div>
          <div className="small">Cada {row.frecuencia_paso_min} min</div>
          <small className="text-muted">Aforo {row.aforo_maximo}</small>
        </div>
      ),
    },
    {
      key: 'equipamiento',
      label: 'Equipamiento',
      render: (row) => {
        const activos = EQUIPAMIENTO.filter((item) => row[item.field]);
        if (activos.length === 0) return <span className="text-muted small">—</span>;
        return (
          <div className="d-flex flex-wrap gap-1" style={{ maxWidth: '190px' }}>
            {activos.map((item) => (
              <span key={item.field} className="badge text-bg-light border" title={item.label}>
                {item.short}
              </span>
            ))}
          </div>
        );
      },
    },
    {
      key: 'vias_asociadas',
      label: 'Vías',
      render: (row) => <span className="badge text-bg-dark">{row.vias_asociadas ?? 0}</span>,
    },
    {
      key: 'acciones',
      label: 'Acciones',
      render: (row) => (
        <div className="d-flex flex-wrap gap-1">
          <button
            type="button"
            className="btn btn-sm btn-outline-secondary"
            onClick={() => abrirFicha(row)}
          >
            Ver
          </button>
          {esInstitucion && (
            <>
              <button
                type="button"
                className="btn btn-sm btn-outline-primary"
                onClick={() => abrirFormulario(row)}
              >
                Editar
              </button>
              <button
                type="button"
                className="btn btn-sm btn-outline-danger"
                onClick={() => setEliminando(row)}
              >
                Eliminar
              </button>
            </>
          )}
        </div>
      ),
    },
  ];

  return (
    <div className="d-flex flex-column gap-3">
      <div className="d-flex flex-wrap justify-content-between align-items-start gap-2">
        <div>
          <h2 className="h5 mb-1">Paradas de Transporte (Módulo 1B)</h2>
          <p className="text-muted small mb-0">
            RF-CRUD-06 y RF-CRUD-07: paradas, equipamiento, vías habilitadas e hitos asociados.
          </p>
        </div>
        {esInstitucion && tab === 'paradas' && (
          <button type="button" className="btn btn-primary" onClick={() => abrirFormulario()}>
            + Nueva Parada
          </button>
        )}
      </div>

      {feedback && (
        <div className={`alert alert-${feedback.type} mb-0`} role="alert">
          {feedback.text}
        </div>
      )}

      <ul className="nav nav-pills">
        <li className="nav-item">
          <button
            type="button"
            className={`nav-link ${tab === 'paradas' ? 'active' : ''}`}
            onClick={() => setTab('paradas')}
          >
            Paradas ({listado.total})
          </button>
        </li>
        <li className="nav-item">
          <button
            type="button"
            className={`nav-link ${tab === 'vias' ? 'active' : ''}`}
            onClick={() => setTab('vias')}
          >
            Panel de Vías
          </button>
        </li>
      </ul>

      {tab === 'vias' ? (
        <ViasPanel
          sessionInfo={sessionInfo}
          refreshKey={refreshKey}
          onViaStateChanged={() => setRefreshKey((key) => key + 1)}
        />
      ) : (
        <>
          <div className="card shadow-sm">
            <div className="card-body">
              <div className="row g-2">
                <div className="col-md-3">
                  <label className="form-label small mb-1">Modalidad</label>
                  <select
                    className="form-select form-select-sm"
                    value={filtros.modalidad}
                    onChange={(e) => {
                      setFiltros((prev) => ({ ...prev, modalidad: e.target.value }));
                      setListado((prev) => ({ ...prev, page: 1 }));
                    }}
                  >
                    <option value="">Todas</option>
                    {MODALIDADES.map((modalidad) => (
                      <option key={modalidad.value} value={modalidad.value}>
                        {modalidad.label}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="col-md-3">
                  <label className="form-label small mb-1">Estado</label>
                  <select
                    className="form-select form-select-sm"
                    value={filtros.estado}
                    onChange={(e) => {
                      setFiltros((prev) => ({ ...prev, estado: e.target.value }));
                      setListado((prev) => ({ ...prev, page: 1 }));
                    }}
                  >
                    <option value="">Todos</option>
                    {ESTADOS_DISPONIBILIDAD.map((estado) => (
                      <option key={estado.value} value={estado.value}>
                        {estado.label}
                      </option>
                    ))}
                  </select>
                </div>
              </div>
            </div>
          </div>

          <DataTable
            columns={columnas}
            rows={listado.rows.map((row) => ({ ...row, id: row.cod_terminal }))}
            total={listado.total}
            page={listado.page}
            pageSize={listado.pageSize}
            search={searchInput}
            sortCol={listado.sortCol}
            sortDir={listado.sortDir}
            loading={listado.loading}
            searchPlaceholder="Buscar por código o nombre de la parada..."
            emptyMessage="No hay paradas para los filtros seleccionados."
            onSearchChange={setSearchInput}
            onSortChange={(sortCol, sortDir) =>
              setListado((prev) => ({ ...prev, sortCol, sortDir, page: 1 }))
            }
            onPageChange={(page) => setListado((prev) => ({ ...prev, page }))}
            onPageSizeChange={(pageSize) =>
              setListado((prev) => ({ ...prev, pageSize, page: 1 }))
            }
          />
        </>
      )}

      {ficha.open && (
        <>
          <div
            className="modal fade show d-block"
            tabIndex={-1}
            role="dialog"
            aria-modal="true"
            onClick={cerrarFicha}
          >
            <div
              className="modal-dialog modal-lg modal-dialog-scrollable"
              role="document"
              onClick={(e) => e.stopPropagation()}
            >
              <div className="modal-content">
                <div className="modal-header">
                  <div>
                    <h5 className="modal-title">
                      {ficha.data?.parada?.nombre || 'Ficha de la parada'}
                    </h5>
                    {ficha.data?.parada && (
                      <small className="text-muted">
                        <code>{ficha.data.parada.cod_terminal}</code>
                      </small>
                    )}
                  </div>
                  <button
                    type="button"
                    className="btn-close"
                    aria-label="Cerrar"
                    onClick={cerrarFicha}
                  />
                </div>
                <div className="modal-body">
                  {ficha.loading && <p className="text-muted mb-0">Cargando ficha...</p>}
                  {ficha.error && <div className="alert alert-danger mb-0">{ficha.error}</div>}
                  {ficha.data && <FichaParada data={ficha.data} />}
                </div>
                <div className="modal-footer">
                  {ficha.data && esInstitucion && (
                    <button
                      type="button"
                      className="btn btn-outline-primary"
                      onClick={() => {
                        const parada = ficha.data.parada;
                        cerrarFicha();
                        abrirFormulario(parada);
                      }}
                    >
                      Editar
                    </button>
                  )}
                  <button type="button" className="btn btn-secondary" onClick={cerrarFicha}>
                    Cerrar
                  </button>
                </div>
              </div>
            </div>
          </div>
          <div className="modal-backdrop fade show" />
        </>
      )}

      {eliminando && (
        <>
          <div
            className="modal fade show d-block"
            tabIndex={-1}
            role="dialog"
            aria-modal="true"
            onClick={() => !borrando && setEliminando(null)}
          >
            <div className="modal-dialog" role="document" onClick={(e) => e.stopPropagation()}>
              <div className="modal-content">
                <div className="modal-header">
                  <h5 className="modal-title">Confirmar eliminación</h5>
                  <button
                    type="button"
                    className="btn-close"
                    aria-label="Cerrar"
                    onClick={() => setEliminando(null)}
                    disabled={borrando}
                  />
                </div>
                <div className="modal-body">
                  <p className="mb-2">
                    ¿Eliminar la parada <strong>{eliminando.nombre}</strong> (
                    <code>{eliminando.cod_terminal}</code>)?
                  </p>
                  <p className="text-muted small mb-0">
                    Si la parada tiene pasos de ruta asociados, PostgreSQL impedirá el borrado y se
                    mostrará el motivo.
                  </p>
                </div>
                <div className="modal-footer">
                  <button
                    type="button"
                    className="btn btn-outline-secondary"
                    onClick={() => setEliminando(null)}
                    disabled={borrando}
                  >
                    Cancelar
                  </button>
                  <button
                    type="button"
                    className="btn btn-danger"
                    onClick={confirmarEliminar}
                    disabled={borrando}
                  >
                    {borrando ? 'Eliminando...' : 'Eliminar'}
                  </button>
                </div>
              </div>
            </div>
          </div>
          <div className="modal-backdrop fade show" />
        </>
      )}
    </div>
  );
}
