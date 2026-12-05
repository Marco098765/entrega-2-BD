// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { useEffect, useMemo, useState } from 'react';
import { apiRequest } from '../services/api.js';
import DataTable from '../components/DataTable.jsx';
import {
  ESTADOS_INCIDENCIA,
  SEVERIDADES,
  DESTINO_TIPOS,
  tipoIncidenciaInfo,
  estadoIncidenciaInfo,
  severidadInfo,
  destinoTipoLabel,
  formatoFecha,
  formatoIntervalo,
  formatoNumero,
} from '../utils/incidenciaCatalogos.js';

function Kpi({ label, value, color = 'dark' }) {
  return (
    <div className="col-6 col-md-3 col-xl">
      <div className="card shadow-sm h-100">
        <div className="card-body text-center py-3">
          <div className={`h4 mb-0 text-${color}`}>{value}</div>
          <small className="text-muted">{label}</small>
        </div>
      </div>
    </div>
  );
}

export default function ReporteIncidenciasPage({ sessionInfo }) {
  const esInstitucion = sessionInfo?.user?.tipoMiembro === 'INSTITUCION';

  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const [filtros, setFiltros] = useState({ severidad: '', estado: '', destinoTipo: '' });
  const [searchInput, setSearchInput] = useState('');
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState(20);
  const [sortCol, setSortCol] = useState('fecha_hora_deteccion');
  const [sortDir, setSortDir] = useState('DESC');

  useEffect(() => {
    if (!esInstitucion) {
      setLoading(false);
      return undefined;
    }

    let activo = true;
    (async () => {
      setLoading(true);
      try {
        const respuesta = await apiRequest('/reportes/incidencias');
        if (activo) setData(respuesta);
      } catch (err) {
        if (activo) setError(err.message);
      } finally {
        if (activo) setLoading(false);
      }
    })();

    return () => {
      activo = false;
    };
  }, [esInstitucion]);

  useEffect(() => {
    setPage(1);
  }, [filtros.severidad, filtros.estado, filtros.destinoTipo, searchInput]);

  const detalle = data?.detalle || [];

  const filtrado = useMemo(() => {
    const q = searchInput.trim().toLowerCase();
    return detalle.filter((row) => {
      if (filtros.severidad && row.nivel_severidad !== filtros.severidad) return false;
      if (filtros.estado && row.estado_reporte !== filtros.estado) return false;
      if (filtros.destinoTipo && row.destino_tipo !== filtros.destinoTipo) return false;
      if (!q) return true;
      return [
        row.numero_reporte,
        row.descripcion,
        row.destino,
        row.tipo_incidencia,
        row.institucion_confirma,
        row.institucion_cierra,
      ]
        .join(' ')
        .toLowerCase()
        .includes(q);
    });
  }, [detalle, filtros, searchInput]);

  const ordenado = useMemo(() => {
    const copia = [...filtrado];
    copia.sort((a, b) => {
      const va = a[sortCol];
      const vb = b[sortCol];
      if (va === vb) return 0;
      if (va === null || va === undefined) return 1;
      if (vb === null || vb === undefined) return -1;
      const comparacion = va < vb ? -1 : 1;
      return sortDir === 'ASC' ? comparacion : -comparacion;
    });
    return copia;
  }, [filtrado, sortCol, sortDir]);

  const pagina = ordenado.slice((page - 1) * pageSize, page * pageSize);
  const generado = new Date().toLocaleString('es-VE');

  if (!esInstitucion) {
    return (
      <div className="alert alert-warning">
        <h2 className="h6">Reporte 2 — Incidencias y Tiempos de Respuesta</h2>
        <p className="mb-0">Este reporte está disponible únicamente para instituciones.</p>
      </div>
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
      key: 'nivel_severidad',
      label: 'Severidad',
      sortable: true,
      render: (row) => {
        const info = severidadInfo(row.nivel_severidad);
        return <span className={`badge text-bg-${info.color}`}>{info.label}</span>;
      },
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
      key: 'tipo_incidencia',
      label: 'Tipo',
      render: (row) => tipoIncidenciaInfo(row.tipo_incidencia).label,
    },
    {
      key: 'destino',
      label: 'Destino',
      render: (row) => (
        <div style={{ maxWidth: '190px' }}>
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
      render: (row) => formatoFecha(row.fecha_estimada_resolucion),
    },
    {
      key: 'fecha_hora_confirmacion',
      label: 'Confirmación',
      render: (row) => formatoFecha(row.fecha_hora_confirmacion, true),
    },
    {
      key: 'fecha_hora_cierre',
      label: 'Cierre',
      render: (row) => formatoFecha(row.fecha_hora_cierre, true),
    },
    {
      key: 'tiempo_resolucion',
      label: 'Tiempo resolución',
      render: (row) => formatoIntervalo(row.tiempo_resolucion),
    },
    {
      key: 'cantidad_prorrogas',
      label: 'Prórrogas',
      render: (row) => (
        <span className="badge text-bg-secondary">{row.cantidad_prorrogas ?? 0}</span>
      ),
    },
    {
      key: 'institucion_confirma',
      label: 'Confirma',
      render: (row) => <span className="small">{row.institucion_confirma || '—'}</span>,
    },
    {
      key: 'institucion_cierra',
      label: 'Cierra',
      render: (row) => <span className="small">{row.institucion_cierra || '—'}</span>,
    },
  ];

  const kpis = data?.kpis || {};

  return (
    <div className="d-flex flex-column gap-3">
      <style>{`
        @page { size: landscape; margin: 10mm; }
        @media print {
          .navbar, .no-print { display: none !important; }
          .reporte-detalle .card-header, .reporte-detalle .card-footer { display: none !important; }
          .reporte-detalle .table-responsive { overflow: visible !important; }
          .card { break-inside: avoid; }
          body { font-size: 11px; }
        }
      `}</style>

      <div className="d-flex flex-wrap justify-content-between align-items-start gap-2">
        <div>
          <h2 className="h5 mb-1">Reporte 2 — Incidencias y Tiempos de Respuesta</h2>
          <p className="text-muted small mb-0">
            KPIs por severidad, detalle de tiempos y alertas de incidencias activas vencidas.
          </p>
          <p className="text-muted small mb-0">Generado el {generado}</p>
        </div>
        <button
          type="button"
          className="btn btn-outline-dark no-print"
          onClick={() => window.print()}
        >
          Imprimir / Guardar PDF
        </button>
      </div>

      {loading && <p className="text-muted mb-0">Cargando reporte...</p>}
      {error && <div className="alert alert-danger mb-0">{error}</div>}

      {data && (
        <>
          <div className="row g-3">
            <Kpi label="Total" value={formatoNumero(kpis.total)} />
            <Kpi label="Preliminares" value={formatoNumero(kpis.preliminares)} color="warning" />
            <Kpi label="Activas" value={formatoNumero(kpis.activas)} color="primary" />
            <Kpi label="Resueltas" value={formatoNumero(kpis.resueltas)} color="success" />
            <Kpi label="Rechazadas" value={formatoNumero(kpis.rechazadas)} color="danger" />
            <Kpi label="Vencidas" value={formatoNumero(kpis.vencidas)} color="danger" />
            <Kpi
              label="Tiempo promedio"
              value={formatoIntervalo(kpis.tiempo_promedio_resolucion)}
            />
          </div>

          <div className="card shadow-sm">
            <div className="card-header bg-white fw-semibold">
              Incidencias por severidad y tiempo de respuesta
            </div>
            <div className="table-responsive">
              <table className="table table-striped align-middle mb-0">
                <thead className="table-dark">
                  <tr>
                    <th>Severidad</th>
                    <th>Total</th>
                    <th>Preliminares</th>
                    <th>Activas</th>
                    <th>Resueltas</th>
                    <th>Rechazadas</th>
                    <th>Tiempo promedio de resolución</th>
                  </tr>
                </thead>
                <tbody>
                  {(data.resumenSeveridad || []).map((row) => {
                    const info = severidadInfo(row.nivel_severidad);
                    return (
                      <tr key={row.nivel_severidad}>
                        <td>
                          <span className={`badge text-bg-${info.color}`}>{info.label}</span>
                        </td>
                        <td>{row.total_incidencias}</td>
                        <td>{row.preliminares}</td>
                        <td>{row.activas}</td>
                        <td>{row.resueltas}</td>
                        <td>{row.rechazadas}</td>
                        <td>{formatoIntervalo(row.tiempo_promedio_resolucion)}</td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          </div>

          <div className="row g-3">
            <div className="col-lg-6">
              <div className="card shadow-sm h-100">
                <div className="card-header bg-white fw-semibold">Distribución por tipo</div>
                <div className="table-responsive">
                  <table className="table table-sm table-striped mb-0">
                    <thead className="table-light">
                      <tr>
                        <th>Tipo</th>
                        <th>Total</th>
                      </tr>
                    </thead>
                    <tbody>
                      {(data.porTipo || []).map((row) => (
                        <tr key={row.tipo_incidencia}>
                          <td>
                            <span
                              className={`badge text-bg-${
                                tipoIncidenciaInfo(row.tipo_incidencia).color
                              }`}
                            >
                              {tipoIncidenciaInfo(row.tipo_incidencia).label}
                            </span>
                          </td>
                          <td>{row.total}</td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              </div>
            </div>

            <div className="col-lg-6">
              <div className="card shadow-sm h-100">
                <div className="card-header bg-white fw-semibold">
                  Alertas de incidencias activas vencidas
                </div>
                <div className="card-body">
                  {(data.vencidas || []).length === 0 ? (
                    <div className="alert alert-success mb-0 small">
                      No hay incidencias activas vencidas sin prórroga vigente.
                    </div>
                  ) : (
                    <div className="table-responsive">
                      <table className="table table-sm table-striped mb-0">
                        <thead className="table-light">
                          <tr>
                            <th>Nro</th>
                            <th>Severidad</th>
                            <th>Destino</th>
                            <th>Estimada</th>
                            <th>Días vencida</th>
                          </tr>
                        </thead>
                        <tbody>
                          {data.vencidas.map((row) => {
                            const info = severidadInfo(row.nivel_severidad);
                            return (
                              <tr key={row.numero_reporte}>
                                <td>#{row.numero_reporte}</td>
                                <td>
                                  <span className={`badge text-bg-${info.color}`}>
                                    {info.label}
                                  </span>
                                </td>
                                <td className="small">{row.destino}</td>
                                <td>{formatoFecha(row.fecha_estimada_resolucion)}</td>
                                <td>
                                  <span className="badge text-bg-danger">
                                    {row.dias_vencida}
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
            </div>
          </div>

          <div className="card shadow-sm no-print">
            <div className="card-body">
              <div className="row g-2">
                <div className="col-md-2">
                  <label className="form-label small mb-1">Severidad</label>
                  <select
                    className="form-select form-select-sm"
                    value={filtros.severidad}
                    onChange={(e) =>
                      setFiltros((prev) => ({ ...prev, severidad: e.target.value }))
                    }
                  >
                    <option value="">Todas</option>
                    {SEVERIDADES.map((severidad) => (
                      <option key={severidad.value} value={severidad.value}>
                        {severidad.label}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="col-md-2">
                  <label className="form-label small mb-1">Estado</label>
                  <select
                    className="form-select form-select-sm"
                    value={filtros.estado}
                    onChange={(e) =>
                      setFiltros((prev) => ({ ...prev, estado: e.target.value }))
                    }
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
                  <label className="form-label small mb-1">Destino</label>
                  <select
                    className="form-select form-select-sm"
                    value={filtros.destinoTipo}
                    onChange={(e) =>
                      setFiltros((prev) => ({ ...prev, destinoTipo: e.target.value }))
                    }
                  >
                    <option value="">Todos</option>
                    {DESTINO_TIPOS.map((destino) => (
                      <option key={destino.value} value={destino.value}>
                        {destino.label}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="col-md-6 d-flex align-items-end justify-content-end">
                  <span className="small text-muted">
                    {ordenado.length} incidencia(s) en el detalle
                  </span>
                </div>
              </div>
            </div>
          </div>

          <div className="reporte-detalle">
            <DataTable
              columns={columnas}
              rows={pagina.map((row) => ({ ...row, id: row.numero_reporte }))}
              total={ordenado.length}
              page={page}
              pageSize={pageSize}
              search={searchInput}
              sortCol={sortCol}
              sortDir={sortDir}
              searchPlaceholder="Buscar en el detalle del reporte..."
              emptyMessage="No hay incidencias para los filtros seleccionados."
              onSearchChange={setSearchInput}
              onSortChange={(col, dir) => {
                setSortCol(col);
                setSortDir(dir);
                setPage(1);
              }}
              onPageChange={setPage}
              onPageSizeChange={(size) => {
                setPageSize(size);
                setPage(1);
              }}
            />
          </div>
        </>
      )}
    </div>
  );
}
