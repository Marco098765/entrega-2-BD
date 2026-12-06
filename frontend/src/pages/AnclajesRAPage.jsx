// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { useEffect, useState } from 'react';
import { apiRequest } from '../services/api.js';
import DataTable from '../components/DataTable.jsx';
import AnclajeFormPage from './AnclajeFormPage.jsx';
import BuscadorCercania from './BuscadorCercania.jsx';
import { claveHito } from '../utils/paradaCatalogos.js';
import {
  claveAnclaje,
  buildAnclajeQuery,
  formatoCoordenada,
  formatoMedida,
} from '../utils/anclajeCatalogos.js';

export default function AnclajesRAPage({ sessionInfo, hitoSeleccionado, onLimpiarHito }) {
  const esInstitucion = sessionInfo?.user?.tipoMiembro === 'INSTITUCION';

  const [tab, setTab] = useState('anclajes');
  const [vista, setVista] = useState('list');
  const [editando, setEditando] = useState(null);
  const [feedback, setFeedback] = useState(null);
  const [refreshKey, setRefreshKey] = useState(0);

  const [hitos, setHitos] = useState([]);
  const [filtroHito, setFiltroHito] = useState(hitoSeleccionado || null);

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

  const [ficha, setFicha] = useState(null);
  const [eliminando, setEliminando] = useState(null);
  const [borrando, setBorrando] = useState(false);

  useEffect(() => {
    let activo = true;
    (async () => {
      try {
        const data = await apiRequest('/hitos?pageSize=100&sortCol=nombre_hito&sortDir=ASC');
        if (activo) setHitos(data.rows);
      } catch (err) {
        if (activo) setFeedback({ type: 'danger', text: err.message });
      }
    })();
    return () => {
      activo = false;
    };
  }, []);

  useEffect(() => {
    if (hitoSeleccionado) setFiltroHito(hitoSeleccionado);
  }, [hitoSeleccionado]);

  useEffect(() => {
    const timer = setTimeout(() => {
      setListado((prev) =>
        prev.search === searchInput ? prev : { ...prev, search: searchInput, page: 1 }
      );
    }, 350);
    return () => clearTimeout(timer);
  }, [searchInput]);

  useEffect(() => {
    if (tab !== 'anclajes') return undefined;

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
        if (filtroHito?.nombre_hito) params.set('nombre_hito', filtroHito.nombre_hito);

        const data = await apiRequest(`/anclajes-ra?${params.toString()}`);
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
    filtroHito?.nombre_hito,
    refreshKey,
  ]);

  const handleHitoFilterChange = (e) => {
    const key = e.target.value;
    const hito = hitos.find((item) => claveHito(item) === key) || null;
    setFiltroHito(hito);
    setListado((prev) => ({ ...prev, page: 1 }));
  };

  const quitarFiltro = () => {
    setFiltroHito(null);
    onLimpiarHito?.();
    setListado((prev) => ({ ...prev, page: 1 }));
  };

  const abrirFormulario = (anclaje) => {
    setFeedback(null);
    setEditando(anclaje || null);
    setVista('form');
  };

  const handleSaved = (res) => {
    setVista('list');
    setEditando(null);
    setFeedback({
      type: 'success',
      text: res?.message || 'Anclaje RA guardado correctamente.',
    });
    setListado((prev) => ({ ...prev, page: 1 }));
    setRefreshKey((key) => key + 1);
  };

  const confirmarEliminar = async () => {
    if (!eliminando) return;
    setBorrando(true);
    try {
      const res = await apiRequest(`/anclajes-ra?${buildAnclajeQuery(eliminando)}`, {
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
      <AnclajeFormPage
        editing={editando}
        hitoInicial={filtroHito}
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
      key: 'nombre_hito',
      label: 'Hito',
      sortable: true,
      render: (row) => (
        <div style={{ maxWidth: '220px' }}>
          <div className="fw-semibold">{row.nombre_hito}</div>
          <small className="text-muted">
            {row.nombre_parroquia}, {row.nombre_municipio}, {row.nombre_estado}
          </small>
        </div>
      ),
    },
    {
      key: 'nro_anclaje',
      label: 'Nro',
      sortable: true,
      render: (row) => <span className="badge text-bg-secondary">#{row.nro_anclaje}</span>,
    },
    {
      key: 'id_recurso_3d',
      label: 'Recurso 3D',
      sortable: true,
      render: (row) => <code className="small">{row.id_recurso_3d}</code>,
    },
    {
      key: 'coordenadas',
      label: 'Coordenadas 3D',
      render: (row) => (
        <div className="small">
          <div>Lat: {formatoCoordenada(row.latitud, 6)}</div>
          <div>Lon: {formatoCoordenada(row.longitud, 6)}</div>
          <div>Alt: {formatoMedida(row.altitud)} m</div>
        </div>
      ),
    },
    {
      key: 'orientacion',
      label: 'Orientación',
      render: (row) => (
        <div className="small">
          <div>Az: {formatoMedida(row.azimut)}°</div>
          <div>Inc: {formatoMedida(row.inclinacion)}°</div>
          <div>Rot: {formatoMedida(row.rotacion)}°</div>
        </div>
      ),
    },
    {
      key: 'radio_activacion_m',
      label: 'Radio',
      sortable: true,
      render: (row) => `${formatoMedida(row.radio_activacion_m)} m`,
    },
    {
      key: 'escala',
      label: 'Escala',
      render: (row) => formatoMedida(row.escala, 3),
    },
    {
      key: 'acciones',
      label: 'Acciones',
      render: (row) => (
        <div className="d-flex flex-wrap gap-1">
          <button
            type="button"
            className="btn btn-sm btn-outline-secondary"
            onClick={() => setFicha(row)}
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
          <h2 className="h5 mb-1">Puntos de Anclaje RA (Módulo 3)</h2>
          <p className="text-muted small mb-0">
            RF-CRUD-05: anclajes 3D por hito y búsqueda de cercanía por distancia 3D.
          </p>
        </div>
        {esInstitucion && tab === 'anclajes' && (
          <button type="button" className="btn btn-primary" onClick={() => abrirFormulario()}>
            + Nuevo Anclaje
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
            className={`nav-link ${tab === 'anclajes' ? 'active' : ''}`}
            onClick={() => setTab('anclajes')}
          >
            Anclajes ({listado.total})
          </button>
        </li>
        <li className="nav-item">
          <button
            type="button"
            className={`nav-link ${tab === 'cercania' ? 'active' : ''}`}
            onClick={() => setTab('cercania')}
          >
            Cercanía 3D
          </button>
        </li>
      </ul>

      {tab === 'cercania' ? (
        <BuscadorCercania />
      ) : (
        <>
          {filtroHito && (
            <div className="alert alert-light border d-flex flex-wrap justify-content-between align-items-center gap-2 mb-0">
              <div className="small">
                Hito seleccionado: <strong>{filtroHito.nombre_hito}</strong>{' '}
                <span className="text-muted">
                  ({filtroHito.nombre_parroquia}, {filtroHito.nombre_municipio},{' '}
                  {filtroHito.nombre_estado})
                </span>
              </div>
              <button type="button" className="btn btn-sm btn-outline-secondary" onClick={quitarFiltro}>
                Quitar filtro
              </button>
            </div>
          )}

          <div className="card shadow-sm">
            <div className="card-body">
              <div className="row g-2">
                <div className="col-md-6">
                  <label className="form-label small mb-1">Filtrar por hito</label>
                  <select
                    className="form-select form-select-sm"
                    value={filtroHito ? claveHito(filtroHito) : ''}
                    onChange={handleHitoFilterChange}
                  >
                    <option value="">Todos los hitos</option>
                    {hitos.map((hito) => (
                      <option key={claveHito(hito)} value={claveHito(hito)}>
                        {hito.nombre_hito} — {hito.nombre_parroquia}, {hito.nombre_municipio},{' '}
                        {hito.nombre_estado}
                      </option>
                    ))}
                  </select>
                </div>
              </div>
            </div>
          </div>

          <DataTable
            columns={columnas}
            rows={listado.rows.map((row) => ({ ...row, id: claveAnclaje(row) }))}
            total={listado.total}
            page={listado.page}
            pageSize={listado.pageSize}
            search={searchInput}
            sortCol={listado.sortCol}
            sortDir={listado.sortDir}
            loading={listado.loading}
            searchPlaceholder="Buscar por hito o recurso 3D..."
            emptyMessage="No hay anclajes para los filtros seleccionados."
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

      {ficha && (
        <>
          <div
            className="modal fade show d-block"
            tabIndex={-1}
            role="dialog"
            aria-modal="true"
            onClick={() => setFicha(null)}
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
                      Anclaje #{ficha.nro_anclaje} · {ficha.nombre_hito}
                    </h5>
                    <small className="text-muted">
                      {ficha.nombre_parroquia}, {ficha.nombre_municipio}, {ficha.nombre_estado}
                    </small>
                  </div>
                  <button
                    type="button"
                    className="btn-close"
                    aria-label="Cerrar"
                    onClick={() => setFicha(null)}
                  />
                </div>
                <div className="modal-body">
                  <div className="row g-3 small">
                    <div className="col-md-6">
                      <strong>Recurso 3D:</strong>
                      <div>
                        <code>{ficha.id_recurso_3d}</code>
                      </div>
                    </div>
                    <div className="col-md-6">
                      <strong>Radio de activación:</strong> {formatoMedida(ficha.radio_activacion_m)} m
                    </div>
                    <div className="col-md-6">
                      <strong>Latitud:</strong> {formatoCoordenada(ficha.latitud, 6)}
                    </div>
                    <div className="col-md-6">
                      <strong>Longitud:</strong> {formatoCoordenada(ficha.longitud, 6)}
                    </div>
                    <div className="col-md-6">
                      <strong>Altitud:</strong> {formatoMedida(ficha.altitud)} m
                    </div>
                    <div className="col-md-6">
                      <strong>Escala:</strong> {formatoMedida(ficha.escala, 3)}
                    </div>
                    <div className="col-md-4">
                      <strong>Azimut:</strong> {formatoMedida(ficha.azimut)}°
                    </div>
                    <div className="col-md-4">
                      <strong>Inclinación:</strong> {formatoMedida(ficha.inclinacion)}°
                    </div>
                    <div className="col-md-4">
                      <strong>Rotación:</strong> {formatoMedida(ficha.rotacion)}°
                    </div>
                  </div>
                </div>
                <div className="modal-footer">
                  {esInstitucion && (
                    <button
                      type="button"
                      className="btn btn-outline-primary"
                      onClick={() => {
                        const anclaje = ficha;
                        setFicha(null);
                        abrirFormulario(anclaje);
                      }}
                    >
                      Editar
                    </button>
                  )}
                  <button type="button" className="btn btn-secondary" onClick={() => setFicha(null)}>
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
                    ¿Eliminar el anclaje <strong>#{eliminando.nro_anclaje}</strong> del hito{' '}
                    <strong>{eliminando.nombre_hito}</strong>?
                  </p>
                  <p className="text-muted small mb-0">
                    Se eliminará el punto de anclaje RA y su recurso 3D asociado.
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
