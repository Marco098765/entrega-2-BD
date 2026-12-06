// Autor: Azael Charco (Grupo 7 — RutasVenezuela)

export const ESTADOS_OPERATIVOS = [
  { value: 'disponible', label: 'Disponible', color: 'success' },
  { value: 'en_restauracion', label: 'En restauración', color: 'warning' },
  { value: 'clausurado_temporalmente', label: 'Clausurado temporalmente', color: 'secondary' },
  { value: 'cerrado_permanentemente', label: 'Cerrado permanentemente', color: 'danger' },
];

export const ESTADOS_CONSERVACION = [
  { value: 'excelente', label: 'Excelente', color: 'success' },
  { value: 'bueno', label: 'Bueno', color: 'info' },
  { value: 'regular', label: 'Regular', color: 'warning' },
  { value: 'deficiente', label: 'Deficiente', color: 'danger' },
  { value: 'critico', label: 'Crítico', color: 'dark' },
];

export const DIAS_SEMANA = [
  { value: 'lunes', label: 'Lunes' },
  { value: 'martes', label: 'Martes' },
  { value: 'miercoles', label: 'Miércoles' },
  { value: 'jueves', label: 'Jueves' },
  { value: 'viernes', label: 'Viernes' },
  { value: 'sabado', label: 'Sábado' },
  { value: 'domingo', label: 'Domingo' },
];

export const LIBRE_ACCESO_OPTIONS = [
  { value: '', label: 'Todos' },
  { value: 'true', label: 'Sí' },
  { value: 'false', label: 'No' },
];

export const COORDENADAS_DEMO = {
  latitud: '10.506000',
  longitud: '-66.914600',
  elevacion: '900.00',
};

const ESTADO_OPERATIVO_MAP = Object.fromEntries(
  ESTADOS_OPERATIVOS.map((item) => [item.value, item])
);
const ESTADO_CONSERVACION_MAP = Object.fromEntries(
  ESTADOS_CONSERVACION.map((item) => [item.value, item])
);

export function estadoOperativoInfo(value) {
  return ESTADO_OPERATIVO_MAP[value] || { value, label: value || '—', color: 'secondary' };
}

export function estadoConservacionInfo(value) {
  return ESTADO_CONSERVACION_MAP[value] || { value, label: value || '—', color: 'secondary' };
}

export function hitoKey(row) {
  return [
    row.nombre_hito,
    row.nombre_parroquia,
    row.nombre_municipio,
    row.nombre_estado,
  ].join('||');
}

export function buildHitoQuery(row) {
  return new URLSearchParams({
    nombre_hito: row.nombre_hito,
    nombre_parroquia: row.nombre_parroquia,
    nombre_municipio: row.nombre_municipio,
    nombre_estado: row.nombre_estado,
  }).toString();
}
