// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { useEffect, useState } from 'react';
import { apiRequest } from '../services/api.js';
import DataTable from '../components/DataTable.jsx';
import HitoFormPage from './HitoFormPage.jsx';
import {
  ESTADOS_OPERATIVOS,
  LIBRE_ACCESO_OPTIONS,
  estadoOperativoInfo,
  estadoConservacionInfo,
  hitoKey,
  buildHitoQuery,
} from '../utils/hitoCatalogos.js';

const FILTROS_INICIALES = {
  estado: '',
  municipio: '',
  parroquia: '',
  categoria: '',
  estadoOperativo: '',
  libreAcceso: '',
};

function numero(value, decimales = 2) {
  if (value === null || value === undefined || value === '') return '—';
  const n = Number(value);
  return Number.isFinite(n) ? n.toFixed(decimales) : '—';
}

function FichaHito({ data }) {
  const hito = data.hito;
  const estadoInfo = estadoOperativoInfo(hito.estado_operativo);
  const conservacionInfo = estadoConservacionInfo(hito.estado_conservacion);

  return (
    <div className="d-flex flex-column gap-3">
      <div className="d-flex flex-wrap gap-2">
        <span className={`badge text-bg-${estadoInfo.color}`}>{estadoInfo.label}</span>
        <span className={`badge text-bg-${conservacionInfo.color}`}>
          Conservación: {conservacionInfo.label}
        </span>
        <span className={`badge text-bg-${hito.libre_acceso ? 'success' : 'secondary'}`}>
          {hito.libre_acceso ? 'Libre acceso' : 'Con horarios'}
        </span>
      </div>

      <p className="mb-0">{hito.descripcion || 'Sin descripción registrada.'}</p>

      <div className="row g-2">
        <div className="col-6 col-md-3">
          <div className="border rounded p-2 text-center h-100">
            <div className="h5 mb-0">{numero(hito.promedio_calificacion)}</div>
            <small className="text-muted">Calificación</small>
          </div>
        </div>
        <div className="col-6 col-md-3">
          <div className="border rounded p-2 text-center h-100">
            <div className="h5 mb-0">{numero(hito.promedio_seguridad)}</div>
            <small className="text-muted">Seguridad</small>
          </div>
        </div>
        <div className="col-6 col-md-3">
          <div className="border rounded p-2 text-center h-100">
            <div className="h5 mb-0">{hito.total_visitas ?? 0}</div>
            <small className="text-muted">Visitas</small>
          </div>
        </div>
        <div className="col-6 col-md-3">
          <div className="border rounded p-2 text-center h-100">
            <div className="h5 mb-0">{hito.incidencias_abiertas ?? 0}</div>
            <small className="text-muted">Incidencias abiertas</small>
          </div>
        </div>
      </div>

      <div>
        <h6 className="text-uppercase text-muted small mb-2">Territorio y coordenadas 3D</h6>
        <div className="row g-2 small">
          <div className="col-md-6">
            <strong>Parroquia:</strong> {hito.nombre_parroquia}
          </div>
          <div className="col-md-6">
            <strong>Municipio:</strong> {hito.nombre_municipio}
          </div>
          <div className="col-md-6">
            <strong>Estado:</strong> {hito.nombre_estado}
          </div>
          <div className="col-md-6">
            <strong>Anclajes RA:</strong> {hito.total_anclajes_ra ?? 0}
          </div>
          <div className="col-md-4">
            <strong>Latitud:</strong> {numero(hito.latitud, 6)}
          </div>
          <div className="col-md-4">
            <strong>Longitud:</strong> {numero(hito.longitud, 6)}
          </div>
          <div className="col-md-4">
            <strong>Elevación:</strong> {numero(hito.elevacion)} m
          </div>
        </div>
      </div>

      <div>
        <h6 className="text-uppercase text-muted small mb-2">
          Categorías ({data.categorias.length})
        </h6>
        {data.categorias.length === 0 ? (
          <span className="text-muted small">Sin categorías registradas.</span>
        ) : (
          <div className="d-flex flex-wrap gap-1">
            {data.categorias.map((categoria) => (
              <span key={categoria} className="badge text-bg-light border">
                {categoria}
              </span>
            ))}
          </div>
        )}
      </div>

      <div>
        <h6 className="text-uppercase text-muted small mb-2">Horarios de visita</h6>
        {hito.libre_acceso ? (
          <div className="alert alert-info py-2 mb-0 small">
            Hito de libre acceso: no requiere horarios de visita.
          </div>
        ) : data.horarios.length === 0 ? (
          <span className="text-muted small">Sin horarios registrados.</span>
        ) : (
          <div className="table-responsive">
            <table className="table table-sm table-striped mb-0">
              <thead className="table-light">
                <tr>
                  <th>Día</th>
                  <th>Apertura</th>
                  <th>Cierre</th>
                </tr>
              </thead>
              <tbody>
                {data.horarios.map((horario, index) => (
                  <tr key={`${horario.dia_semana}-${horario.hora_apertura}-${index}`}>
                    <td className="text-capitalize">{horario.dia_semana}</td>
                    <td>{horario.hora_apertura}</td>
                    <td>{horario.hora_cierre}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>

      <div>
        <h6 className="text-uppercase text-muted small mb-2">
          Puntos de Anclaje RA ({data.anclajes.length})
        </h6>
        {data.anclajes.length === 0 ? (
          <span className="text-muted small">Sin anclajes RA registrados.</span>
        ) : (
          <div className="table-responsive">
            <table className="table table-sm table-striped mb-0">
              <thead className="table-light">
                <tr>
                  <th>Nro</th>
                  <th>Recurso 3D</th>
                  <th>Radio (m)</th>
                  <th>Escala</th>
                </tr>
              </thead>
              <tbody>
                {data.anclajes.map((anclaje) => (
                  <tr key={anclaje.nro_anclaje}>
                    <td>{anclaje.nro_anclaje}</td>
                    <td>
                      <code className="small">{anclaje.id_recurso_3d}</code>
                    </td>
                    <td>{numero(anclaje.radio_activacion_m)}</td>
                    <td>{numero(anclaje.escala, 3)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </div>
  );
}

export default function HitosPage({ sessionInfo, onGoAnclajes }) {
  const esInstitucion = sessionInfo?.user?.tipoMiembro === 'INSTITUCION';

  const [vista, setVista] = useState('list');
  const [editando, setEditando] = useState(null);
  const [feedback, setFeedback] = useState(null);

  const [listado, setListado] = useState({
    rows: [],
    total: 0,
    page: 1,
    pageSize: 10,
    search: '',
    sortCol: 'nombre_hito',
    sortDir: 'ASC',
    loading: false,
  });
  const [searchInput, setSearchInput] = useState('');
  const [filtros, setFiltros] = useState(FILTROS_INICIALES);
  const [refreshKey, setRefreshKey] = useState(0);

  const [catalogos, setCatalogos] = useState({
    estados: [],
    municipios: [],
    parroquias: [],
    categorias: [],
  });

  const [ficha, setFicha] = useState({ open: false, loading: false, data: null, error: null });
  const [eliminando, setEliminando] = useState(null);
  const [borrando, setBorrando] = useState(false);

  // Catálogos base
  useEffect(() => {
    let activo = true;
    (async () => {
      try {
        const [estadosRes, categoriasRes] = await Promise.all([
          apiRequest('/territorio/estados'),
          apiRequest('/territorio/categorias'),
        ]);
        if (!activo) return;
        setCatalogos((prev) => ({
          ...prev,
          estados: estadosRes.rows,
          categorias: categoriasRes.rows,
        }));
      } catch (err) {
        if (activo) setFeedback({ type: 'danger', text: err.message });
      }
    })();
    return () => {
      activo = false;
    };
  }, []);

  // Municipios del filtro
  useEffect(() => {
    let activo = true;
    if (!filtros.estado) {
      setCatalogos((prev) => ({ ...prev, municipios: [], parroquias: [] }));
      return () => {
        activo = false;
      };
    }
    (async () => {
      try {
        const data = await apiRequest(
          `/territorio/municipios?estado=${encodeURIComponent(filtros.estado)}`
        );
        if (activo) setCatalogos((prev) => ({ ...prev, municipios: data.rows }));
      } catch (err) {
        if (activo) setFeedback({ type: 'danger', text: err.message });
      }
    })();
    return () => {
      activo = false;
    };
  }, [filtros.estado]);

  // Parroquias del filtro
  useEffect(() => {
    let activo = true;
    if (!filtros.estado || !filtros.municipio) {
      setCatalogos((prev) => ({ ...prev, parroquias: [] }));
      return () => {
        activo = false;
      };
    }
    (async () => {
      try {
        const data = await apiRequest(
          `/territorio/parroquias?estado=${encodeURIComponent(
            filtros.estado
          )}&municipio=${encodeURIComponent(filtros.municipio)}`
        );
        if (activo) setCatalogos((prev) => ({ ...prev, parroquias: data.rows }));
      } catch (err) {
        if (activo) setFeedback({ type: 'danger', text: err.message });
      }
    })();
    return () => {
      activo = false;
    };
  }, [filtros.estado, filtros.municipio]);

  // Debounce del buscador
  useEffect(() => {
    const timer = setTimeout(() => {
      setListado((prev) =>
        prev.search === searchInput ? prev : { ...prev, search: searchInput, page: 1 }
      );
    }, 350);
    return () => clearTimeout(timer);
  }, [searchInput]);

  // Carga del listado
  useEffect(() => {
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
        if (filtros.estado) params.set('estado', filtros.estado);
        if (filtros.municipio) params.set('municipio', filtros.municipio);
        if (filtros.parroquia) params.set('parroquia', filtros.parroquia);
        if (filtros.categoria) params.set('categoria', filtros.categoria);
        if (filtros.estadoOperativo) params.set('estadoOperativo', filtros.estadoOperativo);
        if (filtros.libreAcceso) params.set('libreAcceso', filtros.libreAcceso);

        const data = await apiRequest(`/hitos?${params.toString()}`);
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
    listado.page,
    listado.pageSize,
    listado.search,
    listado.sortCol,
    listado.sortDir,
    filtros.estado,
    filtros.municipio,
    filtros.parroquia,
    filtros.categoria,
    filtros.estadoOperativo,
    filtros.libreAcceso,
    refreshKey,
  ]);

  const actualizarFiltro = (campo, valor) => {
    setFiltros((prev) => {
      const siguiente = { ...prev, [campo]: valor };
      if (campo === 'estado') {
        siguiente.municipio = '';
        siguiente.parroquia = '';
      }
      if (campo === 'municipio') {
        siguiente.parroquia = '';
      }
      return siguiente;
    });
    setListado((prev) => ({ ...prev, page: 1 }));
  };

  const limpiarFiltros = () => {
    setFiltros(FILTROS_INICIALES);
    setSearchInput('');
    setListado((prev) => ({ ...prev, search: '', page: 1 }));
  };

  const abrirFicha = async (row) => {
    setFicha({ open: true, loading: true, data: null, error: null });
    try {
      const data = await apiRequest(`/hitos/detalle?${buildHitoQuery(row)}`);
      setFicha({ open: true, loading: false, data, error: null });
    } catch (err) {
      setFicha({ open: true, loading: false, data: null, error: err.message });
    }
  };

  const cerrarFicha = () => {
    setFicha({ open: false, loading: false, data: null, error: null });
  };

  const abrirFormulario = async (row) => {
    setFeedback(null);
    if (!row) {
      setEditando(null);
      setVista('form');
      return;
    }

    try {
      const data = await apiRequest(`/hitos/detalle?${buildHitoQuery(row)}`);
      setEditando(data);
      setVista('form');
    } catch (err) {
      setFeedback({ type: 'danger', text: err.message });
    }
  };

  const handleSaved = (res) => {
    setVista('list');
    setEditando(null);
    setFeedback({ type: 'success', text: res?.message || 'Hito guardado correctamente.' });
    setListado((prev) => ({ ...prev, page: 1 }));
    setRefreshKey((key) => key + 1);
  };

  const confirmarEliminar = async () => {
    if (!eliminando) return;
    setBorrando(true);
    try {
      const res = await apiRequest(`/hitos?${buildHitoQuery(eliminando)}`, {
        method: 'DELETE',
      });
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
      <HitoFormPage
        editing={editando}
        onSaved={handleSaved}
        onCancel={() => {
          setVista('list');
          setEditando(null);
        }}
        onGoAnclajes={onGoAnclajes}
      />
    );
  }

  const columnas = [
    {
      key: 'nombre_hito',
      label: 'Hito',
      sortable: true,
      render: (row) => (
        <div>
          <div className="fw-semibold">{row.nombre_hito}</div>
          <small className="text-muted d-block text-truncate" style={{ maxWidth: '300px' }}>
            {row.descripcion || 'Sin descripción'}
          </small>
        </div>
      ),
    },
    {
      key: 'nombre_estado',
      label: 'Territorio',
      sortable: true,
      render: (row) => (
        <div>
          <div>
            {row.nombre_municipio}, {row.nombre_estado}
          </div>
          <small className="text-muted">{row.nombre_parroquia}</small>
        </div>
      ),
    },
    {
      key: 'categorias',
      label: 'Categorías',
      render: (row) =>
        row.categorias ? (
          <div className="d-flex flex-wrap gap-1" style={{ maxWidth: '220px' }}>
            {row.categorias.split(', ').map((categoria) => (
              <span key={categoria} className="badge text-bg-light border">
                {categoria}
              </span>
            ))}
          </div>
        ) : (
          '—'
        ),
    },
    {
      key: 'estado_operativo',
      label: 'Estado',
      sortable: true,
      render: (row) => {
        const info = estadoOperativoInfo(row.estado_operativo);
        return <span className={`badge text-bg-${info.color}`}>{info.label}</span>;
      },
    },
    {
      key: 'estado_conservacion',
      label: 'Conservación',
      sortable: true,
      render: (row) => {
        const info = estadoConservacionInfo(row.estado_conservacion);
        return <span className={`badge text-bg-${info.color}`}>{info.label}</span>;
      },
    },
    {
      key: 'libre_acceso',
      label: 'Libre acceso',
      sortable: true,
      render: (row) => (
        <span className={`badge text-bg-${row.libre_acceso ? 'success' : 'secondary'}`}>
          {row.libre_acceso ? 'Sí' : 'No'}
        </span>
      ),
    },
    {
      key: 'total_anclajes',
      label: 'Anclajes RA',
      render: (row) => <span className="badge text-bg-dark">{row.total_anclajes ?? 0}</span>,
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
          <h2 className="h5 mb-1">Observatorio de Hitos (W-02)</h2>
          <p className="text-muted small mb-0">
            Listado paginado con búsqueda avanzada, filtros territoriales, categorías y métricas
            desde <code>v_hito_con_metricas</code>.
          </p>
        </div>
        {esInstitucion && (
          <button type="button" className="btn btn-primary" onClick={() => abrirFormulario()}>
            + Nuevo Hito
          </button>
        )}
      </div>

      {feedback && (
        <div className={`alert alert-${feedback.type} mb-0`} role="alert">
          {feedback.text}
        </div>
      )}

      <div className="card shadow-sm">
        <div className="card-header bg-white fw-semibold">Filtros avanzados</div>
        <div className="card-body">
          <div className="row g-2">
            <div className="col-md-3">
              <label className="form-label small mb-1">Estado</label>
              <select
                className="form-select form-select-sm"
                value={filtros.estado}
                onChange={(e) => actualizarFiltro('estado', e.target.value)}
              >
                <option value="">Todos</option>
                {catalogos.estados.map((estado) => (
                  <option key={estado.nombre_estado} value={estado.nombre_estado}>
                    {estado.nombre_estado}
                  </option>
                ))}
              </select>
            </div>
            <div className="col-md-3">
              <label className="form-label small mb-1">Municipio</label>
              <select
                className="form-select form-select-sm"
                value={filtros.municipio}
                onChange={(e) => actualizarFiltro('municipio', e.target.value)}
                disabled={!filtros.estado}
              >
                <option value="">Todos</option>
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
            <div className="col-md-3">
              <label className="form-label small mb-1">Parroquia</label>
              <select
                className="form-select form-select-sm"
                value={filtros.parroquia}
                onChange={(e) => actualizarFiltro('parroquia', e.target.value)}
                disabled={!filtros.municipio}
              >
                <option value="">Todas</option>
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
            <div className="col-md-3">
              <label className="form-label small mb-1">Categoría</label>
              <select
                className="form-select form-select-sm"
                value={filtros.categoria}
                onChange={(e) => actualizarFiltro('categoria', e.target.value)}
              >
                <option value="">Todas</option>
                {catalogos.categorias.map((categoria) => (
                  <option key={categoria.nombre_categoria} value={categoria.nombre_categoria}>
                    {categoria.nombre_categoria}
                  </option>
                ))}
              </select>
            </div>
            <div className="col-md-3">
              <label className="form-label small mb-1">Estado operativo</label>
              <select
                className="form-select form-select-sm"
                value={filtros.estadoOperativo}
                onChange={(e) => actualizarFiltro('estadoOperativo', e.target.value)}
              >
                <option value="">Todos</option>
                {ESTADOS_OPERATIVOS.map((estado) => (
                  <option key={estado.value} value={estado.value}>
                    {estado.label}
                  </option>
                ))}
              </select>
            </div>
            <div className="col-md-3">
              <label className="form-label small mb-1">Libre acceso</label>
              <select
                className="form-select form-select-sm"
                value={filtros.libreAcceso}
                onChange={(e) => actualizarFiltro('libreAcceso', e.target.value)}
              >
                {LIBRE_ACCESO_OPTIONS.map((opcion) => (
                  <option key={opcion.value} value={opcion.value}>
                    {opcion.label}
                  </option>
                ))}
              </select>
            </div>
            <div className="col-md-6 d-flex align-items-end">
              <button
                type="button"
                className="btn btn-sm btn-outline-secondary"
                onClick={limpiarFiltros}
              >
                Limpiar filtros
              </button>
            </div>
          </div>
        </div>
      </div>

      <DataTable
        columns={columnas}
        rows={listado.rows.map((row) => ({ ...row, id: hitoKey(row) }))}
        total={listado.total}
        page={listado.page}
        pageSize={listado.pageSize}
        search={searchInput}
        sortCol={listado.sortCol}
        sortDir={listado.sortDir}
        loading={listado.loading}
        searchPlaceholder="Buscar por nombre o descripción..."
        emptyMessage="No hay hitos para los filtros seleccionados."
        onSearchChange={setSearchInput}
        onSortChange={(sortCol, sortDir) =>
          setListado((prev) => ({ ...prev, sortCol, sortDir, page: 1 }))
        }
        onPageChange={(page) => setListado((prev) => ({ ...prev, page }))}
        onPageSizeChange={(pageSize) => setListado((prev) => ({ ...prev, pageSize, page: 1 }))}
      />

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
                      {ficha.data?.hito?.nombre_hito || 'Ficha del hito'}
                    </h5>
                    {ficha.data?.hito && (
                      <small className="text-muted">
                        {ficha.data.hito.nombre_parroquia} ·{' '}
                        {ficha.data.hito.nombre_municipio} · {ficha.data.hito.nombre_estado}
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
                  {ficha.data && <FichaHito data={ficha.data} />}
                </div>
                <div className="modal-footer">
                  {ficha.data && esInstitucion && (
                    <button
                      type="button"
                      className="btn btn-outline-dark"
                      onClick={() => {
                        const hito = ficha.data.hito;
                        cerrarFicha();
                        onGoAnclajes?.(hito);
                      }}
                    >
                      Gestionar Anclajes RA
                    </button>
                  )}
                  {ficha.data && esInstitucion && (
                    <button
                      type="button"
                      className="btn btn-outline-primary"
                      onClick={() => {
                        const hito = ficha.data.hito;
                        cerrarFicha();
                        abrirFormulario(hito);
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
            <div
              className="modal-dialog"
              role="document"
              onClick={(e) => e.stopPropagation()}
            >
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
                    ¿Eliminar el hito <strong>{eliminando.nombre_hito}</strong>?
                  </p>
                  <p className="text-muted small mb-0">
                    Si tiene incidencias, visitas, evaluaciones o rutas asociadas, PostgreSQL
                    impedirá el borrado y se mostrará el motivo.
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
