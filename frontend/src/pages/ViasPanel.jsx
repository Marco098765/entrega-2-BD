// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { useEffect, useState } from 'react';
import { apiRequest } from '../services/api.js';
import DataTable from '../components/DataTable.jsx';
import {
  TIPOS_VIA,
  ESTADOS_VIA,
  estadoViaInfo,
  tipoViaLabel,
  buildViaQuery,
  formatoNumero,
} from '../utils/paradaCatalogos.js';

function DetalleVia({ data }) {
  const via = data.via;
  const info = estadoViaInfo(via.estado_operativo);

  return (
    <div className="d-flex flex-column gap-3">
      <div className="d-flex flex-wrap gap-2 align-items-center">
        <span className={`badge text-bg-${info.color}`}>{info.label}</span>
        <span className="badge text-bg-light border">{tipoViaLabel(via.tipo_via)}</span>
        <span className="text-muted small">
          {via.nombre_municipio}, {via.nombre_estado}
        </span>
      </div>

      <div>
        <h6 className="text-uppercase text-muted small mb-2">
          Tramos ({data.tramos.length})
        </h6>
        {data.tramos.length === 0 ? (
          <span className="text-muted small">Sin tramos registrados.</span>
        ) : (
          <div className="table-responsive">
            <table className="table table-sm table-striped mb-0">
              <thead className="table-light">
                <tr>
                  <th>Nro</th>
                  <th>Longitud (m)</th>
                  <th>Terreno</th>
                  <th>Escalinata</th>
                  <th>Desnivel (m)</th>
                  <th>Modos permitidos</th>
                </tr>
              </thead>
              <tbody>
                {data.tramos.map((tramo) => (
                  <tr key={tramo.nro_tramo}>
                    <td>{tramo.nro_tramo}</td>
                    <td>{formatoNumero(tramo.longitud_m)}</td>
                    <td className="text-capitalize">{tramo.condicion_terreno}</td>
                    <td>{tramo.tiene_escalinata ? 'Sí' : 'No'}</td>
                    <td>{formatoNumero(tramo.desnivel_m)}</td>
                    <td className="small">
                      {tramo.modos.length > 0 ? tramo.modos.join(', ') : '—'}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>

      <div>
        <h6 className="text-uppercase text-muted small mb-2">
          Paradas asociadas ({data.paradas.length})
        </h6>
        {data.paradas.length === 0 ? (
          <span className="text-muted small">Sin paradas asociadas.</span>
        ) : (
          <div className="table-responsive">
            <table className="table table-sm table-striped mb-0">
              <thead className="table-light">
                <tr>
                  <th>Código</th>
                  <th>Nombre</th>
                  <th>Estado</th>
                </tr>
              </thead>
              <tbody>
                {data.paradas.map((parada) => {
                  const paradaInfo = {
                    activa: { label: 'Activa', color: 'success' },
                    en_mantenimiento: { label: 'En mantenimiento', color: 'warning' },
                    fuera_de_servicio: { label: 'Fuera de servicio', color: 'danger' },
                  }[parada.estado_disponibilidad] || {
                    label: parada.estado_disponibilidad,
                    color: 'secondary',
                  };
                  return (
                    <tr key={parada.cod_terminal}>
                      <td>
                        <code className="small">{parada.cod_terminal}</code>
                      </td>
                      <td>{parada.nombre}</td>
                      <td>
                        <span className={`badge text-bg-${paradaInfo.color}`}>
                          {paradaInfo.label}
                        </span>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </div>
  );
}

export default function ViasPanel({ sessionInfo, refreshKey, onViaStateChanged }) {
  const esInstitucion = sessionInfo?.user?.tipoMiembro === 'INSTITUCION';

  const [listado, setListado] = useState({
    rows: [],
    total: 0,
    page: 1,
    pageSize: 10,
    search: '',
    sortCol: 'nombre_via',
    sortDir: 'ASC',
    loading: false,
  });
  const [searchInput, setSearchInput] = useState('');
  const [filtros, setFiltros] = useState({ estadoOperativo: '', tipo: '' });
  const [feedback, setFeedback] = useState(null);
  const [detalle, setDetalle] = useState({ open: false, loading: false, data: null, error: null });
  const [cambio, setCambio] = useState({
    open: false,
    via: null,
    nuevoEstado: '',
    guardando: false,
    resultado: null,
    error: null,
  });

  useEffect(() => {
    const timer = setTimeout(() => {
      setListado((prev) =>
        prev.search === searchInput ? prev : { ...prev, search: searchInput, page: 1 }
      );
    }, 350);
    return () => clearTimeout(timer);
  }, [searchInput]);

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
        if (filtros.estadoOperativo) params.set('estadoOperativo', filtros.estadoOperativo);
        if (filtros.tipo) params.set('tipo', filtros.tipo);

        const data = await apiRequest(`/vias?${params.toString()}`);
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
    filtros.estadoOperativo,
    filtros.tipo,
    refreshKey,
  ]);

  const abrirDetalle = async (via) => {
    setDetalle({ open: true, loading: true, data: null, error: null });
    try {
      const data = await apiRequest(`/vias/detalle?${buildViaQuery(via)}`);
      setDetalle({ open: true, loading: false, data, error: null });
    } catch (err) {
      setDetalle({ open: true, loading: false, data: null, error: err.message });
    }
  };

  const cerrarDetalle = () => {
    setDetalle({ open: false, loading: false, data: null, error: null });
  };

  const abrirCambio = (via) => {
    setCambio({
      open: true,
      via,
      nuevoEstado: via.estado_operativo,
      guardando: false,
      resultado: null,
      error: null,
    });
  };

  const cerrarCambio = () => {
    if (cambio.guardando) return;
    setCambio({
      open: false,
      via: null,
      nuevoEstado: '',
      guardando: false,
      resultado: null,
      error: null,
    });
  };

  const confirmarCambio = async () => {
    if (!cambio.via) return;
    setCambio((prev) => ({ ...prev, guardando: true, resultado: null, error: null }));
    try {
      const res = await apiRequest('/vias/estado', {
        method: 'PUT',
        body: JSON.stringify({
          nombre_via: cambio.via.nombre_via,
          nombre_municipio: cambio.via.nombre_municipio,
          nombre_estado: cambio.via.nombre_estado,
          estado_operativo: cambio.nuevoEstado,
        }),
      });
      setCambio((prev) => ({ ...prev, guardando: false, resultado: res }));
      setFeedback({ type: 'success', text: res.message });
      onViaStateChanged?.();
    } catch (err) {
      setCambio((prev) => ({ ...prev, guardando: false, error: err.message }));
    }
  };

  const columnas = [
    {
      key: 'nombre_via',
      label: 'Vía',
      sortable: true,
      render: (row) => (
        <div>
          <div className="fw-semibold">{row.nombre_via}</div>
          <small className="text-muted">
            {row.nombre_municipio}, {row.nombre_estado}
          </small>
        </div>
      ),
    },
    {
      key: 'tipo_via',
      label: 'Tipo',
      sortable: true,
      render: (row) => (
        <span className="badge text-bg-light border">{tipoViaLabel(row.tipo_via)}</span>
      ),
    },
    {
      key: 'estado_operativo',
      label: 'Estado',
      sortable: true,
      render: (row) => {
        const info = estadoViaInfo(row.estado_operativo);
        return <span className={`badge text-bg-${info.color}`}>{info.label}</span>;
      },
    },
    {
      key: 'total_tramos',
      label: 'Tramos',
      render: (row) => <span className="badge text-bg-secondary">{row.total_tramos ?? 0}</span>,
    },
    {
      key: 'total_paradas',
      label: 'Paradas',
      render: (row) => <span className="badge text-bg-dark">{row.total_paradas ?? 0}</span>,
    },
    {
      key: 'acciones',
      label: 'Acciones',
      render: (row) => (
        <div className="d-flex flex-wrap gap-1">
          <button
            type="button"
            className="btn btn-sm btn-outline-secondary"
            onClick={() => abrirDetalle(row)}
          >
            Ver
          </button>
          {esInstitucion && (
            <button
              type="button"
              className="btn btn-sm btn-outline-primary"
              onClick={() => abrirCambio(row)}
            >
              Cambiar estado
            </button>
          )}
        </div>
      ),
    },
  ];

  return (
    <div className="d-flex flex-column gap-3">
      <div>
        <h3 className="h6 mb-1">Panel de Vías</h3>
        <p className="text-muted small mb-0">
          Cambia el estado operativo de una vía y observa cómo el trigger de PostgreSQL pasa
          automáticamente a <code>en_mantenimiento</code> las paradas activas que queden sin otra
          vía habilitada.
        </p>
      </div>

      {feedback && (
        <div className={`alert alert-${feedback.type} mb-0`} role="alert">
          {feedback.text}
        </div>
      )}

      <div className="card shadow-sm">
        <div className="card-body">
          <div className="row g-2">
            <div className="col-md-4">
              <label className="form-label small mb-1">Estado operativo</label>
              <select
                className="form-select form-select-sm"
                value={filtros.estadoOperativo}
                onChange={(e) =>
                  setFiltros((prev) => ({ ...prev, estadoOperativo: e.target.value }))
                }
              >
                <option value="">Todos</option>
                {ESTADOS_VIA.map((estado) => (
                  <option key={estado.value} value={estado.value}>
                    {estado.label}
                  </option>
                ))}
              </select>
            </div>
            <div className="col-md-4">
              <label className="form-label small mb-1">Tipo de vía</label>
              <select
                className="form-select form-select-sm"
                value={filtros.tipo}
                onChange={(e) => setFiltros((prev) => ({ ...prev, tipo: e.target.value }))}
              >
                <option value="">Todos</option>
                {TIPOS_VIA.map((tipo) => (
                  <option key={tipo.value} value={tipo.value}>
                    {tipo.label}
                  </option>
                ))}
              </select>
            </div>
          </div>
        </div>
      </div>

      <DataTable
        columns={columnas}
        rows={listado.rows.map((row) => ({ ...row, id: buildViaQuery(row) }))}
        total={listado.total}
        page={listado.page}
        pageSize={listado.pageSize}
        search={searchInput}
        sortCol={listado.sortCol}
        sortDir={listado.sortDir}
        loading={listado.loading}
        searchPlaceholder="Buscar vía por nombre..."
        emptyMessage="No hay vías para los filtros seleccionados."
        onSearchChange={setSearchInput}
        onSortChange={(sortCol, sortDir) =>
          setListado((prev) => ({ ...prev, sortCol, sortDir, page: 1 }))
        }
        onPageChange={(page) => setListado((prev) => ({ ...prev, page }))}
        onPageSizeChange={(pageSize) => setListado((prev) => ({ ...prev, pageSize, page: 1 }))}
      />

      {detalle.open && (
        <>
          <div
            className="modal fade show d-block"
            tabIndex={-1}
            role="dialog"
            aria-modal="true"
            onClick={cerrarDetalle}
          >
            <div
              className="modal-dialog modal-lg modal-dialog-scrollable"
              role="document"
              onClick={(e) => e.stopPropagation()}
            >
              <div className="modal-content">
                <div className="modal-header">
                  <div>
                    <h5 className="modal-title">{detalle.data?.via?.nombre_via || 'Detalle de la vía'}</h5>
                    {detalle.data?.via && (
                      <small className="text-muted">
                        {detalle.data.via.nombre_municipio}, {detalle.data.via.nombre_estado}
                      </small>
                    )}
                  </div>
                  <button
                    type="button"
                    className="btn-close"
                    aria-label="Cerrar"
                    onClick={cerrarDetalle}
                  />
                </div>
                <div className="modal-body">
                  {detalle.loading && <p className="text-muted mb-0">Cargando vía...</p>}
                  {detalle.error && <div className="alert alert-danger mb-0">{detalle.error}</div>}
                  {detalle.data && <DetalleVia data={detalle.data} />}
                </div>
                <div className="modal-footer">
                  <button type="button" className="btn btn-secondary" onClick={cerrarDetalle}>
                    Cerrar
                  </button>
                </div>
              </div>
            </div>
          </div>
          <div className="modal-backdrop fade show" />
        </>
      )}

      {cambio.open && (
        <>
          <div
            className="modal fade show d-block"
            tabIndex={-1}
            role="dialog"
            aria-modal="true"
            onClick={cerrarCambio}
          >
            <div
              className="modal-dialog"
              role="document"
              onClick={(e) => e.stopPropagation()}
            >
              <div className="modal-content">
                <div className="modal-header">
                  <div>
                    <h5 className="modal-title">Cambiar estado de la vía</h5>
                    <small className="text-muted">
                      {cambio.via?.nombre_via} · {cambio.via?.nombre_municipio},{' '}
                      {cambio.via?.nombre_estado}
                    </small>
                  </div>
                  <button
                    type="button"
                    className="btn-close"
                    aria-label="Cerrar"
                    onClick={cerrarCambio}
                    disabled={cambio.guardando}
                  />
                </div>
                <div className="modal-body d-flex flex-column gap-3">
                  <div>
                    <label className="form-label">Nuevo estado operativo</label>
                    <select
                      className="form-select"
                      value={cambio.nuevoEstado}
                      onChange={(e) =>
                        setCambio((prev) => ({ ...prev, nuevoEstado: e.target.value }))
                      }
                      disabled={cambio.guardando}
                    >
                      {ESTADOS_VIA.map((estado) => (
                        <option key={estado.value} value={estado.value}>
                          {estado.label}
                        </option>
                      ))}
                    </select>
                  </div>

                  {cambio.nuevoEstado === 'cierre_total' && (
                    <div className="alert alert-warning py-2 mb-0 small">
                      Al aplicar <code>cierre_total</code>, las paradas activas asociadas que no
                      tengan otra vía habilitada pasarán automáticamente a{' '}
                      <code>en_mantenimiento</code>.
                    </div>
                  )}
                  {cambio.nuevoEstado !== 'cierre_total' && (
                    <div className="alert alert-info py-2 mb-0 small">
                      Volver a un estado habilitado no reactiva automáticamente las paradas; si
                      alguna quedó en mantenimiento, deberás editarla.
                    </div>
                  )}

                  {cambio.error && (
                    <div className="alert alert-danger py-2 mb-0 small">{cambio.error}</div>
                  )}

                  {cambio.resultado && (
                    <div className="alert alert-success py-2 mb-0 small">
                      <strong>Vía actualizada.</strong>
                      {cambio.resultado.cambios.length === 0 ? (
                        <div>No hubo paradas afectadas.</div>
                      ) : (
                        <ul className="mb-0 mt-1">
                          {cambio.resultado.cambios.map((item) => (
                            <li key={item.cod_terminal}>
                              <code>{item.cod_terminal}</code>: {item.estado_anterior} →{' '}
                              <strong>{item.estado_nuevo}</strong>
                            </li>
                          ))}
                        </ul>
                      )}
                    </div>
                  )}
                </div>
                <div className="modal-footer">
                  <button
                    type="button"
                    className="btn btn-outline-secondary"
                    onClick={cerrarCambio}
                    disabled={cambio.guardando}
                  >
                    Cerrar
                  </button>
                  <button
                    type="button"
                    className="btn btn-primary"
                    onClick={confirmarCambio}
                    disabled={
                      cambio.guardando || cambio.nuevoEstado === cambio.via?.estado_operativo
                    }
                  >
                    {cambio.guardando ? 'Actualizando...' : 'Aplicar cambio'}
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
