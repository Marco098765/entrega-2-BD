// Autor: Azael Charco (Grupo 7 — RutasVenezuela)

export const COORDENADAS_PLAZA = {
  latitud: '10.506000',
  longitud: '-66.914600',
  elevacion: '900.00',
};

export const RADIO_DEMO = '50';

export function formatoCoordenada(value, decimales = 6) {
  if (value === null || value === undefined || value === '') return '—';
  const numero = Number(value);
  return Number.isFinite(numero) ? numero.toFixed(decimales) : '—';
}

export function formatoMedida(value, decimales = 2) {
  if (value === null || value === undefined || value === '') return '—';
  const numero = Number(value);
  return Number.isFinite(numero) ? numero.toFixed(decimales) : '—';
}

export function claveAnclaje(row = {}) {
  return [
    row.nombre_hito,
    row.nombre_parroquia,
    row.nombre_municipio,
    row.nombre_estado,
    row.nro_anclaje,
  ].join('||');
}

export function buildAnclajeQuery(row) {
  return new URLSearchParams({
    nombre_hito: row.nombre_hito,
    nombre_parroquia: row.nombre_parroquia,
    nombre_municipio: row.nombre_municipio,
    nombre_estado: row.nombre_estado,
    nro_anclaje: String(row.nro_anclaje),
  }).toString();
}
