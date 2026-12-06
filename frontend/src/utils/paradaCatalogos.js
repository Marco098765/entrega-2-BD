// Autor: Azael Charco (Grupo 7 — RutasVenezuela)

export const MODALIDADES = [
  { value: 'metro', label: 'Metro', color: 'primary' },
  { value: 'autobus_urbano', label: 'Autobús urbano', color: 'success' },
  { value: 'embarcadero', label: 'Embarcadero', color: 'info' },
  { value: 'teleferico', label: 'Teleférico', color: 'warning' },
];

export const NIVELES_ACCESIBILIDAD = [
  { value: 'total', label: 'Total', color: 'success' },
  { value: 'parcial', label: 'Parcial', color: 'warning' },
  { value: 'ninguna', label: 'Ninguna', color: 'danger' },
];

export const ESTADOS_DISPONIBILIDAD = [
  { value: 'activa', label: 'Activa', color: 'success' },
  { value: 'en_mantenimiento', label: 'En mantenimiento', color: 'warning' },
  { value: 'fuera_de_servicio', label: 'Fuera de servicio', color: 'danger' },
];

export const TIPOS_VIA = [
  { value: 'calle', label: 'Calle' },
  { value: 'avenida', label: 'Avenida' },
  { value: 'bulevar', label: 'Bulevar' },
  { value: 'camineria', label: 'Caminería' },
  { value: 'sendero', label: 'Sendero' },
  { value: 'puente', label: 'Puente' },
];

export const ESTADOS_VIA = [
  { value: 'operativa', label: 'Operativa', color: 'success' },
  { value: 'cierre_parcial', label: 'Cierre parcial', color: 'warning' },
  { value: 'cierre_total', label: 'Cierre total', color: 'danger' },
];

export const EQUIPAMIENTO = [
  { field: 'tiene_techo', label: 'Techo', short: 'Techo' },
  { field: 'tiene_iluminacion', label: 'Iluminación', short: 'Ilum.' },
  { field: 'tiene_taquilla', label: 'Taquilla', short: 'Taquilla' },
  { field: 'tiene_vigilancia', label: 'Vigilancia', short: 'Vigil.' },
  { field: 'tiene_estacionamiento', label: 'Estacionamiento', short: 'Estac.' },
  { field: 'tiene_resguardo_bicicletas', label: 'Resguardo de bicicletas', short: 'Bici' },
];

const MODALIDAD_MAP = Object.fromEntries(MODALIDADES.map((item) => [item.value, item]));
const ACCESIBILIDAD_MAP = Object.fromEntries(
  NIVELES_ACCESIBILIDAD.map((item) => [item.value, item])
);
const ESTADO_DISPONIBILIDAD_MAP = Object.fromEntries(
  ESTADOS_DISPONIBILIDAD.map((item) => [item.value, item])
);
const TIPO_VIA_MAP = Object.fromEntries(TIPOS_VIA.map((item) => [item.value, item]));
const ESTADO_VIA_MAP = Object.fromEntries(ESTADOS_VIA.map((item) => [item.value, item]));

export function modalidadInfo(value) {
  return MODALIDAD_MAP[value] || { value, label: value || '—', color: 'secondary' };
}

export function nivelAccesibilidadInfo(value) {
  return ACCESIBILIDAD_MAP[value] || { value, label: value || '—', color: 'secondary' };
}

export function estadoDisponibilidadInfo(value) {
  return (
    ESTADO_DISPONIBILIDAD_MAP[value] || { value, label: value || '—', color: 'secondary' }
  );
}

export function tipoViaLabel(value) {
  return TIPO_VIA_MAP[value]?.label || value || '—';
}

export function estadoViaInfo(value) {
  return ESTADO_VIA_MAP[value] || { value, label: value || '—', color: 'secondary' };
}

export function claveVia(via = {}) {
  return [via.nombre_via, via.nombre_municipio, via.nombre_estado].join('||');
}

export function claveHito(hito = {}) {
  return [
    hito.nombre_hito,
    hito.nombre_parroquia,
    hito.nombre_municipio,
    hito.nombre_estado,
  ].join('||');
}

export function buildViaQuery(via) {
  return new URLSearchParams({
    nombre_via: via.nombre_via,
    nombre_municipio: via.nombre_municipio,
    nombre_estado: via.nombre_estado,
  }).toString();
}

export function formatoNumero(value, decimales = 2) {
  if (value === null || value === undefined || value === '') return '—';
  const numero = Number(value);
  return Number.isFinite(numero) ? numero.toFixed(decimales) : '—';
}
