// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { useEffect, useState } from 'react';
import { apiRequest } from '../services/api.js';
import DataTable from '../components/DataTable.jsx';
import IncidenciaFormPage from './IncidenciaFormPage.jsx';
import {
  TIPOS_INCIDENCIA,
  ESTADOS_INCIDENCIA,
  SEVERIDADES,
  DESTINO_TIPOS,
  tipoIncidenciaInfo,
  estadoIncidenciaInfo,
  severidadInfo,
  destinoTipoLabel,
  formatoFecha,
  formatoIntervalo,
  hoyISO,
  sumarDias,
  textoCorto,
} from '../utils/incidenciaCatalogos.js';

const FILTROS_INICIALES = {
  estado: '',
  severidad: '',
  tipo: '',
  destinoTipo: '',
  soloVencidas: false,
};

const TITULOS_ACCION = {
  confirmar: 'Confirmar incidencia',
  prorroga: 'Registrar prórroga',
  rechazar: 'Rechazar incidencia',
  cerrar: 'Cerrar incidencia',
};

function fechaMinimaProrroga(incidencia) {
  const candidatos = [
    incidencia.fecha_estimada_resolucion,
    incidencia.ultima_prorroga,
    hoyISO(),
  ]
    .filter(Boolean)
    .sort();
  return sumarDias(candidatos[candidatos.length - 1], 1);
}

function DetalleIncidencia({ data }) {
  const incidencia = data.incidencia;
  const estado = estadoIncidenciaInfo(incidencia.estado_reporte);
  const severidad = severidadInfo(incidencia.nivel_severidad);
  const tipo = tipoIncidenciaInfo(incidencia.tipo_incidencia);

  return (
    <div className="d-flex flex-column gap-3">
      <div className="d-flex flex-wrap gap-2">
        <span className={`badge text-bg-${estado.color}`}>{estado.label}</span>
        <span className={`badge text-bg-${severidad.color}`}>{severidad.label}</span>
        <span className="badge text-bg-light border">{tipo.label}</span>
        {incidencia.vencida && (
          <span className="badge text-bg-danger">
            Vencida {incidencia.dias_vencida} día(s)
          </span>
        )}
        {!incidencia.vencida && incidencia.fecha_vencida && (
          <span className="badge text-bg-warning">Fecha estimada vencida</span>
        )}
      </div>

      <p className="mb-0">{incidencia.descripcion}</p>

      <div className="row g-2 small">
        <div className="col-md-6">
          <strong>Destino:</strong> {incidencia.destino}{' '}
          <span className="text-muted">({destinoTipoLabel(incidencia.destino_tipo)})</span>
        </div>
        <div className="col-md-6">
          <strong>Reportante:</strong> {incidencia.reportante || '—'}
        </div>
        <div className="col-md-6">
          <strong>Detección:</strong> {formatoFecha(incidencia.fecha_hora_deteccion, true)}
        </div>
        <div className="col-md-6">
          <strong>Estimada:</strong> {formatoFecha(incidencia.fecha_estimada_resolucion)}
        </div>
        <div className="col-md-6">
          <strong>Confirmación:</strong>{' '}
          {formatoFecha(incidencia.fecha_hora_confirmacion, true)}
          {incidencia.institucion_confirma ? ` · ${incidencia.institucion_confirma}` : ''}
        </div>
        <div className="col-md-6">
          <strong>Cierre:</strong> {formatoFecha(incidencia.fecha_hora_cierre, true)}
          {incidencia.institucion_cierra ? ` · ${incidencia.institucion_cierra}` : ''}
        </div>
        <div className="col-md-6">
          <strong>Tiempo de resolución:</strong>{' '}
          {formatoIntervalo(incidencia.tiempo_resolucion)}
        </div>
        <div className="col-md-6">
          <strong>Prórrogas:</strong> {incidencia.cantidad_prorrogas}
          {incidencia.ultima_prorroga
            ? ` · última: ${formatoFecha(incidencia.ultima_prorroga)}`
            : ''}
        </div>
      </div>

      <div>
        <h6 className="text-uppercase text-muted small mb-2">Historial</h6>
        <ul className="list-group list-group-flush small">
          <li className="list-group-item px-0">
            <strong>Reportada</strong> · {formatoFecha(incidencia.fecha_hora_deteccion, true)} ·{' '}
            {incidencia.reportante || '—'}
          </li>
          {incidencia.fecha_hora_confirmacion && (
            <li className="list-group-item px-0">
              <strong>Confirmada</strong> ·{' '}
              {formatoFecha(incidencia.fecha_hora_confirmacion, true)}
              {incidencia.institucion_confirma ? ` · ${incidencia.institucion_confirma}` : ''}
            </li>
          )}
          {data.prorrogas.map((prorroga) => (
            <li
              key={`${prorroga.fecha_registro}-${prorroga.nueva_fecha_resolucion}`}
              className="list-group-item px-0"
            >
              <strong>Prórroga</strong> · {formatoFecha(prorroga.fecha_registro, true)} · nueva
              fecha {formatoFecha(prorroga.nueva_fecha_resolucion)}
              <div className="text-muted">{prorroga.justificacion}</div>
            </li>
          ))}
          {incidencia.fecha_hora_cierre && (
            <li className="list-group-item px-0">
              <strong>
                {incidencia.estado_reporte === 'rechazado' ? 'Rechazada' : 'Cerrada'}
              </strong>{' '}
              · {formatoFecha(incidencia.fecha_hora_cierre, true)}
              {incidencia.institucion_cierra ? ` · ${incidencia.institucion_cierra}` : ''}
            </li>
          )}
        </ul>
      </div>
    </div>
  );
}

export default function IncidenciasPage({ sessionInfo }) {
  const esInstitucion = sessionInfo?.user?.tipoMiembro === 'INSTITUCION';

  const [vista, setVista] = useState('list');
  const [feedback, setFeedback] = useState(null);
  const [refreshKey, setRefreshKey] = useState(0);

  const [listado, setListado] = useState({
    rows: [],
    total: 0,
    page: 1,
    pageSize: 10,
    search: '',
    sortCol: 'fecha_hora_deteccion',
    sortDir: 'DESC',
    loading: false,
  });
  const [searchInput, setSearchInput] = useState('');
  const [filtros, setFiltros] = useState(FILTROS_INICIALES);

  const [ficha, setFicha] = useState({ open: false, loading: false, data: null, error: null });
  const [accion, setAccion] = useState(null);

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
        if (filtros.estado) params.set('estado', filtros.estado);
        if (filtros.severidad) params.set('severidad', filtros.severidad);
        if (filtros.tipo) params.set('tipo', filtros.tipo);
        if (filtros.destinoTipo) params.set('destinoTipo', filtros.destinoTipo);
        if (filtros.soloVencidas) params.set('soloVencidas', 'true');

        const data = await apiRequest(`/incidencias?${params.toString()}`);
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
    filtros.severidad,
    filtros.tipo,
    filtros.destinoTipo,
    filtros.soloVencidas,
    refreshKey,
  ]);

  const actualizarFiltro = (campo, valor) => {
    setFiltros((prev) => ({ ...prev, [campo]: valor }));
    setListado((prev) => ({ ...prev, page: 1 }));
  };

  const limpiarFiltros = () => {
    setFiltros(FILTROS_INICIALES);
    setSearchInput('');
    setListado((prev) => ({ ...prev, search: '', page: 1 }));
  };

  const abrirFicha = async (incidencia) => {
    setFicha({ open: true, loading: true, data: null, error: null });
    try {
      const data = await apiRequest(
        `/incidencias/detalle?numero_reporte=${incidencia.numero_reporte}`
      );
      setFicha({ open: true, loading: false, data, error: null });
    } catch (err) {
      setFicha({ open: true, loading: false, data: null, error: err.message });
    }
  };

  const cerrarFicha = () => {
    setFicha({ open: false, loading: false, data: null, error: null });
  };

  const abrirAccion = (tipo, incidencia) => {
    cerrarFicha();
    setAccion({
      open: true,
      tipo,
      incidencia,
      severidad: incidencia.nivel_severidad,
      fecha: tipo === 'prorroga' ? fechaMinimaProrroga(incidencia) : '',
      justificacion: '',
      guardando: false,
      error: null,
    });
  };

  const cerrarAccion = () => {
    if (accion?.guardando) return;
    setAccion(null);
  };

  const confirmarAccion = async () => {
    if (!accion) return;
    setAccion((prev) => ({ ...prev, guardando: true, error: null }));

    const numero = accion.incidencia.numero_reporte;
    const rutas = {
      confirmar: 'confirmar',
      prorroga: 'prorroga',
      rechazar: 'rechazar',
      cerrar: 'cerrar',
    };

    let body = null;
    if (accion.tipo === 'confirmar') {
      body = { nivel_severidad: accion.severidad };
    } else if (accion.tipo === 'prorroga') {
      body = {
        nueva_fecha_resolucion: accion.fecha,
        justificacion: accion.justificacion,
      };
    }

    try {
      const res = await apiRequest(`/incidencias/${numero}/${rutas[accion.tipo]}`, {
        method: 'POST',
        ...(body ? { body: JSON.stringify(body) } : {}),
      });
      setAccion(null);
      cerrarFicha();
      setFeedback({ type: 'success', text: res.message });
      setRefreshKey((key) => key + 1);
    } catch (err) {
      setAccion((prev) => ({ ...prev, guardando: false, error: err.message }));
    }
  };

  const handleSaved = (res) => {
    setVista('list');
    setFeedback({
      type: 'success',
      text: res?.message || 'Incidencia reportada correctamente.',
    });
    setListado((prev) => ({ ...prev, page: 1 }));
    setRefreshKey((key) => key + 1);
  };

  if (vista === 'form') {
    return (
      <IncidenciaFormPage
        onSaved={handleSaved}
        onCancel={() => {
          setVista('list');
        }}
      />
    );
  }

  const columnas = [
    {
      key: 'numero_reporte',
      label: 'Nro',
      sortable: true,
      render: (row) => <code className="small">#{row.numero_reporte}</code>,
    },
    {
      key: 'descripcion',
      label: 'Incidencia',
      render: (row) => {
        const tipo = tipoIncidenciaInfo(row.tipo_incidencia);
        return (
          <div style={{ maxWidth: '300px' }}>
            <div className="small">{textoCorto(row.descripcion, 110)}</div>
            <span className={`badge text-bg-${tipo.color}`}>{tipo.label}</span>
          </div>
        );
      },
    },
    {
      key: 'destino',
      label: 'Destino',
      render: (row) => (
        <div style={{ maxWidth: '200px' }}>
          <div className="small">{row.destino}</div>
          <small className="text-muted">{destinoTipoLabel(row.destino_tipo)}</small>
        </div>
      ),
    },
    {
      key: 'fecha_hora_deteccion',
      label: 'Detección',
      sortable: true,
      render: (row) => formatoFecha(row.fecha_hora_deteccion, true),
    },
    {
      key: 'fecha_estimada_resolucion',
      label: 'Estimada',
      sortable: true,
      render: (row) => (
        <div>
          {formatoFecha(row.fecha_estimada_resolucion)}
          {row.vencida && <span className="badge text-bg-danger ms-1">Vencida</span>}
          {!row.vencida && row.fecha_vencida && (
            <span className="badge text-bg-warning ms-1">Vencida</span>
          )}
        </div>
      ),
    },
    {
      key: 'estado_reporte',
      label: 'Estado',
      sortable: true,
      render: (row) => {
        const info = estadoIncidenciaInfo(row.estado_reporte);
        return <span className={`badge text-bg-${info.color}`}>{info.label}</span>;
      },
    },
    {
      key: 'nivel_severidad',
      label: 'Severidad',
      sortable: true,
      render: (row) => {
        const info = severidadInfo(row.nivel_severidad);
        return <span className={`badge text-bg-${info.color}`}>{info.label}</span>;
      },
    },
    {
      key: 'cantidad_prorrogas',
      label: 'Prórrogas',
      render: (row) => (
        <span className="badge text-bg-secondary">{row.cantidad_prorrogas ?? 0}</span>
      ),
    },
    ...(esInstitucion
      ? [
          {
            key: 'reportante',
            label: 'Reportante',
            render: (row) => <span className="small">{row.reportante || '—'}</span>,
          },
        ]
      : []),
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
          {esInstitucion && row.estado_reporte === 'preliminar' && (
            <>
              <button
                type="button"
                className="btn btn-sm btn-outline-success"
                onClick={() => abrirAccion('confirmar', row)}
              >
                Confirmar
              </button>
              <button
                type="button"
                className="btn btn-sm btn-outline-danger"
                onClick={() => abrirAccion('rechazar', row)}
              >
                Rechazar
              </button>
            </>
          )}
          {esInstitucion && row.estado_reporte === 'activo' && (
            <>
              <button
                type="button"
                className="btn btn-sm btn-outline-warning"
                onClick={() => abrirAccion('prorroga', row)}
              >
                Prórroga
              </button>
              <button
                type="button"
                className="btn btn-sm btn-outline-primary"
                onClick={() => abrirAccion('cerrar', row)}
              >
                Cerrar
              </button>
            </>
          )}
        </div>
      ),
    },
  ];

  const requiereProrroga =
    accion?.tipo === 'confirmar' &&
    accion.incidencia.estado_reporte === 'preliminar' &&
    accion.incidencia.fecha_vencida &&
    (!accion.incidencia.ultima_prorroga || accion.incidencia.ultima_prorroga < hoyISO());

  return (
    <div className="d-flex flex-column gap-3">
      <div className="d-flex flex-wrap justify-content-between align-items-start gap-2">
        <div>
          <h2 className="h5 mb-1">Panel de Incidencias (W-05)</h2>
          <p className="text-muted small mb-0">
            RF-CRUD-13 y RF-CRUD-14: reporte, verificación, prórrogas y cierre institucional.
          </p>
        </div>
        <button type="button" className="btn btn-primary" onClick={() => setVista('form')}>
          + Nueva Incidencia
        </button>
      </div>

      {feedback && (
        <div className={`alert alert-${feedback.type} mb-0`} role="alert">
          {feedback.text}
        </div>
      )}

      {!esInstitucion && (
        <div className="alert alert-light border py-2 mb-0 small">
          Mostrando únicamente tus reportes. Las instituciones son las encargadas de confirmar,
          prorrogar, rechazar o cerrar las incidencias.
        </div>
      )}

      <div className="card shadow-sm">
        <div className="card-header bg-white fw-semibold">Filtros</div>
        <div className="card-body">
          <div className="row g-2">
            <div className="col-md-2">
              <label className="form-label small mb-1">Estado</label>
              <select
                className="form-select form-select-sm"
                value={filtros.estado}
                onChange={(e) => actualizarFiltro('estado', e.target.value)}
              >
                <option value="">Todos</option>
                {ESTADOS_INCIDENCIA.map((estado) => (
                  <option key={estado.value} value={estado.value}>
                    {estado.label}
                  </option>
                ))}
              </select>
            </div>
            <div className="col-md-2">
              <label className="form-label small mb-1">Severidad</label>
              <select
                className="form-select form-select-sm"
                value={filtros.severidad}
                onChange={(e) => actualizarFiltro('severidad', e.target.value)}
              >
                <option value="">Todas</option>
                {SEVERIDADES.map((severidad) => (
                  <option key={severidad.value} value={severidad.value}>
                    {severidad.label}
                  </option>
                ))}
              </select>
            </div>
            <div className="col-md-3">
              <label className="form-label small mb-1">Tipo</label>
              <select
                className="form-select form-select-sm"
                value={filtros.tipo}
                onChange={(e) => actualizarFiltro('tipo', e.target.value)}
              >
                <option value="">Todos</option>
                {TIPOS_INCIDENCIA.map((tipo) => (
                  <option key={tipo.value} value={tipo.value}>
                    {tipo.label}
                  </option>
                ))}
              </select>
            </div>
            <div className="col-md-2">
              <label className="form-label small mb-1">Destino</label>
              <select
                className="form-select form-select-sm"
                value={filtros.destinoTipo}
                onChange={(e) => actualizarFiltro('destinoTipo', e.target.value)}
              >
                <option value="">Todos</option>
                {DESTINO_TIPOS.map((destino) => (
                  <option key={destino.value} value={destino.value}>
                    {destino.label}
                  </option>
                ))}
              </select>
            </div>
            {esInstitucion && (
              <div className="col-md-2">
                <label className="form-label small mb-1 d-block">&nbsp;</label>
                <div className="form-check">
                  <input
                    className="form-check-input"
                    type="checkbox"
                    id="solo-vencidas"
                    checked={filtros.soloVencidas}
                    onChange={(e) => actualizarFiltro('soloVencidas', e.target.checked)}
                  />
                  <label className="form-check-label small" htmlFor="solo-vencidas">
                    Solo vencidas
                  </label>
                </div>
              </div>
            )}
            <div className="col-md-1 d-flex align-items-end">
              <button
                type="button"
                className="btn btn-sm btn-outline-secondary"
                onClick={limpiarFiltros}
              >
                Limpiar
              </button>
            </div>
          </div>
        </div>
      </div>

      <DataTable
        columns={columnas}
        rows={listado.rows.map((row) => ({ ...row, id: row.numero_reporte }))}
        total={listado.total}
        page={listado.page}
        pageSize={listado.pageSize}
        search={searchInput}
        sortCol={listado.sortCol}
        sortDir={listado.sortDir}
        loading={listado.loading}
        searchPlaceholder="Buscar por descripción, destino o reportante..."
        emptyMessage="No hay incidencias para los filtros seleccionados."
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
                      {ficha.data
                        ? `Incidencia #${ficha.data.incidencia.numero_reporte}`
                        : 'Detalle de la incidencia'}
                    </h5>
                    {ficha.data && (
                      <small className="text-muted">{ficha.data.incidencia.destino}</small>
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
                  {ficha.loading && <p className="text-muted mb-0">Cargando incidencia...</p>}
                  {ficha.error && <div className="alert alert-danger mb-0">{ficha.error}</div>}
                  {ficha.data && <DetalleIncidencia data={ficha.data} />}
                </div>
                <div className="modal-footer">
                  {ficha.data && esInstitucion && ficha.data.incidencia.estado_reporte === 'preliminar' && (
                    <>
                      <button
                        type="button"
                        className="btn btn-outline-success"
                        onClick={() => abrirAccion('confirmar', ficha.data.incidencia)}
                      >
                        Confirmar
                      </button>
                      <button
                        type="button"
                        className="btn btn-outline-danger"
                        onClick={() => abrirAccion('rechazar', ficha.data.incidencia)}
                      >
                        Rechazar
                      </button>
                    </>
                  )}
                  {ficha.data && esInstitucion && ficha.data.incidencia.estado_reporte === 'activo' && (
                    <>
                      <button
                        type="button"
                        className="btn btn-outline-warning"
                        onClick={() => abrirAccion('prorroga', ficha.data.incidencia)}
                      >
                        Prórroga
                      </button>
                      <button
                        type="button"
                        className="btn btn-outline-primary"
                        onClick={() => abrirAccion('cerrar', ficha.data.incidencia)}
                      >
                        Cerrar
                      </button>
                    </>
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

      {accion?.open && (
        <>
          <div
            className="modal fade show d-block"
            tabIndex={-1}
            role="dialog"
            aria-modal="true"
            onClick={cerrarAccion}
          >
            <div className="modal-dialog" role="document" onClick={(e) => e.stopPropagation()}>
              <div className="modal-content">
                <div className="modal-header">
                  <div>
                    <h5 className="modal-title">{TITULOS_ACCION[accion.tipo]}</h5>
                    <small className="text-muted">
                      Incidencia #{accion.incidencia.numero_reporte} ·{' '}
                      {accion.incidencia.destino}
                    </small>
                  </div>
                  <button
                    type="button"
                    className="btn-close"
                    aria-label="Cerrar"
                    onClick={cerrarAccion}
                    disabled={accion.guardando}
                  />
                </div>
                <div className="modal-body d-flex flex-column gap-3">
                  {accion.tipo === 'confirmar' && (
                    <>
                      <div>
                        <label className="form-label">Severidad al confirmar</label>
                        <select
                          className="form-select"
                          value={accion.severidad}
                          onChange={(e) =>
                            setAccion((prev) => ({ ...prev, severidad: e.target.value }))
                          }
                          disabled={accion.guardando}
                        >
                          {SEVERIDADES.map((severidad) => (
                            <option key={severidad.value} value={severidad.value}>
                              {severidad.label}
                            </option>
                          ))}
                        </select>
                      </div>
                      {requiereProrroga && (
                        <div className="alert alert-warning py-2 mb-0 small">
                          La fecha estimada está vencida y no hay prórroga vigente. Debes
                          registrar una prórroga antes de confirmar.
                          <div className="mt-2">
                            <button
                              type="button"
                              className="btn btn-sm btn-outline-warning"
                              onClick={() =>
                                setAccion((prev) => ({
                                  ...prev,
                                  tipo: 'prorroga',
                                  fecha: fechaMinimaProrroga(prev.incidencia),
                                  justificacion: '',
                                  error: null,
                                }))
                              }
                            >
                              Registrar prórroga
                            </button>
                          </div>
                        </div>
                      )}
                    </>
                  )}

                  {accion.tipo === 'prorroga' && (
                    <>
                      <div>
                        <label className="form-label">Nueva fecha de resolución</label>
                        <input
                          type="date"
                          className="form-control"
                          min={fechaMinimaProrroga(accion.incidencia)}
                          value={accion.fecha}
                          onChange={(e) =>
                            setAccion((prev) => ({ ...prev, fecha: e.target.value }))
                          }
                          disabled={accion.guardando}
                        />
                      </div>
                      <div>
                        <label className="form-label">Justificación</label>
                        <textarea
                          className="form-control"
                          rows={3}
                          value={accion.justificacion}
                          onChange={(e) =>
                            setAccion((prev) => ({ ...prev, justificacion: e.target.value }))
                          }
                          disabled={accion.guardando}
                          required
                        />
                      </div>
                    </>
                  )}

                  {accion.tipo === 'rechazar' && (
                    <p className="mb-0">
                      ¿Rechazar la incidencia #{accion.incidencia.numero_reporte}? Esta acción
                      cerrará el reporte como rechazado.
                    </p>
                  )}

                  {accion.tipo === 'cerrar' && (
                    <p className="mb-0">
                      ¿Cerrar la incidencia #{accion.incidencia.numero_reporte} como resuelta?
                    </p>
                  )}

                  {accion.error && (
                    <div className="alert alert-danger py-2 mb-0 small">{accion.error}</div>
                  )}
                </div>
                <div className="modal-footer">
                  <button
                    type="button"
                    className="btn btn-outline-secondary"
                    onClick={cerrarAccion}
                    disabled={accion.guardando}
                  >
                    Cancelar
                  </button>
                  <button
                    type="button"
                    className="btn btn-primary"
                    onClick={confirmarAccion}
                    disabled={
                      accion.guardando ||
                      (accion.tipo === 'prorroga' && !accion.justificacion.trim())
                    }
                  >
                    {accion.guardando
                      ? 'Procesando...'
                      : accion.tipo === 'confirmar'
                      ? 'Confirmar'
                      : accion.tipo === 'prorroga'
                      ? 'Registrar prórroga'
                      : accion.tipo === 'rechazar'
                      ? 'Rechazar'
                      : 'Cerrar incidencia'}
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
