export default function DataTable({
  columns,
  rows,
  total = 0,
  page = 1,
  pageSize = 10,
  search = '',
  sortCol = '',
  sortDir = 'ASC',
  loading = false,
  searchPlaceholder = 'Buscar...',
  emptyMessage = 'No hay registros para mostrar.',
  onSearchChange,
  onSortChange,
  onPageChange,
  onPageSizeChange,
}) {
  const totalPages = Math.max(1, Math.ceil(total / pageSize));

  const handleSort = (colKey) => {
    if (!onSortChange) return;
    const nextDir = sortCol === colKey && sortDir === 'ASC' ? 'DESC' : 'ASC';
    onSortChange(colKey, nextDir);
  };

  return (
    <div className="card shadow-sm">
      <div className="card-header bg-white d-flex flex-wrap gap-2 justify-content-between align-items-center">
        <div className="input-group" style={{ maxWidth: '340px' }}>
          <input
            type="search"
            className="form-control form-control-sm"
            placeholder={searchPlaceholder}
            value={search}
            onChange={(e) => onSearchChange?.(e.target.value)}
          />
        </div>
        <div className="d-flex align-items-center gap-2 small text-muted">
          <span>Mostrar:</span>
          <select
            className="form-select form-select-sm w-auto"
            value={pageSize}
            onChange={(e) => onPageSizeChange?.(Number(e.target.value))}
          >
            {[5, 10, 20, 50].map((size) => (
              <option key={size} value={size}>
                {size}
              </option>
            ))}
          </select>
          <span>Total: {total}</span>
        </div>
      </div>

      <div className="table-responsive">
        <table className="table table-hover table-striped align-middle mb-0">
          <thead className="table-dark">
            <tr>
              {columns.map((col) => (
                <th
                  key={col.key}
                  role={col.sortable ? 'button' : undefined}
                  onClick={() => col.sortable && handleSort(col.key)}
                  className={col.sortable ? 'user-select-none' : ''}
                >
                  {col.label}
                  {col.sortable && sortCol === col.key && (
                    <span className="ms-1">{sortDir === 'ASC' ? '▲' : '▼'}</span>
                  )}
                </th>
              ))}
            </tr>
          </thead>
          <tbody>
            {loading ? (
              <tr>
                <td colSpan={columns.length} className="text-center py-4 text-muted">
                  Cargando datos...
                </td>
              </tr>
            ) : rows.length === 0 ? (
              <tr>
                <td colSpan={columns.length} className="text-center py-4 text-muted">
                  {emptyMessage}
                </td>
              </tr>
            ) : (
              rows.map((row, idx) => (
                <tr key={row.id ?? idx}>
                  {columns.map((col) => (
                    <td key={col.key}>
                      {col.render ? col.render(row) : row[col.key] ?? '—'}
                    </td>
                  ))}
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>

      <div className="card-footer bg-white d-flex justify-content-between align-items-center">
        <small className="text-muted">
          Página {page} de {totalPages}
        </small>
        <div className="btn-group btn-group-sm">
          <button
            type="button"
            className="btn btn-outline-secondary"
            disabled={page <= 1}
            onClick={() => onPageChange?.(page - 1)}
          >
            Anterior
          </button>
          <button
            type="button"
            className="btn btn-outline-secondary"
            disabled={page >= totalPages}
            onClick={() => onPageChange?.(page + 1)}
          >
            Siguiente
          </button>
        </div>
      </div>
    </div>
  );
}
