// Autor: Azael Charco (Grupo 7 — RutasVenezuela)

export const TIPOS_INCIDENCIA = [
  { value: 'restauracion', label: 'Restauración', color: 'info' },
  { value: 'falla_suministro', label: 'Falla de suministro', color: 'warning' },
  { value: 'manifestacion', label: 'Manifestación', color: 'primary' },
  { value: 'derrumbe', label: 'Derrumbe', color: 'danger' },
  { value: 'otro', label: 'Otro', color: 'secondary' },
];

export const ESTADOS_INCIDENCIA = [
  { value: 'preliminar', label: 'Preliminar', color: 'warning' },
  { value: 'activo', label: 'Activo', color: 'primary' },
  { value: 'resuelto', label: 'Resuelto', color: 'success' },
  { value: 'rechazado', label: 'Rechazado', color: 'danger' },
];

export const SEVERIDADES = [
  { value: 'bajo', label: 'Bajo', color: 'info' },
  { value: 'medio', label: 'Medio', color: 'warning' },
  { value: 'critico', label: 'Crítico', color: 'danger' },
];

export const DESTINO_TIPOS = [
  { value: 'hito', label: 'Hito' },
  { value: 'tramo', label: 'Tramo de vía' },
];

const TIPO_MAP = Object.fromEntries(TIPOS_INCIDENCIA.map((item) => [item.value, item]));
const ESTADO_MAP = Object.fromEntries(ESTADOS_INCIDENCIA.map((item) => [item.value, item]));
const SEVERIDAD_MAP = Object.fromEntries(SEVERIDADES.map((item) => [item.value, item]));
const DESTINO_MAP = Object.fromEntries(DESTINO_TIPOS.map((item) => [item.value, item]));

export function tipoIncidenciaInfo(value) {
  return TIPO_MAP[value] || { value, label: value || '—', color: 'secondary' };
}

export function estadoIncidenciaInfo(value) {
  return ESTADO_MAP[value] || { value, label: value || '—', color: 'secondary' };
}

export function severidadInfo(value) {
  return SEVERIDAD_MAP[value] || { value, label: value || '—', color: 'secondary' };
}

export function destinoTipoLabel(value) {
  return DESTINO_MAP[value]?.label || value || '—';
}

export function hoyISO() {
  const hoy = new Date();
  return `${hoy.getFullYear()}-${String(hoy.getMonth() + 1).padStart(2, '0')}-${String(
    hoy.getDate()
  ).padStart(2, '0')}`;
}

export function sumarDias(fecha, dias) {
  const [anio, mes, dia] = String(fecha).slice(0, 10).split('-').map(Number);
  const resultado = new Date(Date.UTC(anio, mes - 1, dia));
  resultado.setUTCDate(resultado.getUTCDate() + dias);
  return `${resultado.getUTCFullYear()}-${String(resultado.getUTCMonth() + 1).padStart(
    2,
    '0'
  )}-${String(resultado.getUTCDate()).padStart(2, '0')}`;
}

export function formatoFecha(value, conHora = false) {
  if (!value) return '—';
  const texto = String(value);
  const [fecha, hora] = texto.split(' ');
  const [anio, mes, dia] = fecha.slice(0, 10).split('-');
  if (!anio || !mes || !dia) return texto;
  if (!conHora) return `${dia}/${mes}/${anio}`;
  const hhmm = (hora || '').slice(0, 5);
  return `${dia}/${mes}/${anio}${hhmm ? ` ${hhmm}` : ''}`;
}

export function formatoIntervalo(value) {
  if (!value) return '—';
  return String(value)
    .replace(/\bdays\b/g, 'días')
    .replace(/\bday\b/g, 'día')
    .replace(/\bhours\b/g, 'h')
    .replace(/\bhour\b/g, 'h')
    .replace(/\bmins\b/g, 'min')
    .replace(/\bmin\b/g, 'min')
    .replace(/\bsecs\b/g, 's')
    .replace(/\bsec\b/g, 's');
}

export function formatoNumero(value, decimales = 0) {
  if (value === null || value === undefined || value === '') return '—';
  const numero = Number(value);
  return Number.isFinite(numero) ? numero.toFixed(decimales) : '—';
}

export function textoCorto(value, maximo = 90) {
  if (!value) return '—';
  const texto = String(value);
  return texto.length > maximo ? `${texto.slice(0, maximo - 1)}…` : texto;
}
