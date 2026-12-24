/* Balistik rekaan Greyford. Satu satuan gambar peta = 10 meter. Utara = atas peta. */
(() => {
  'use strict';
  const metersPerUnit = 10;
  const turret = [80, 425];
  const chargeRange = {1: 3000, 2: 4600, 3: 6500};
  const elevation = {min: 15, max: 45};
  const rangeLimit = {min: 500, max: 6500};
  const dispersion = 28;
  const rad = degrees => degrees * Math.PI / 180;
  const clamp = (v, min, max) => Math.max(min, Math.min(max, v));
  const wrap = degrees => ((degrees % 360) + 360) % 360;

  // Posisi dalam meter relatif terhadap turret: x ke timur, y ke utara.
  const toMeters = ([x, y]) => ({x: (x - turret[0]) * metersPerUnit, y: (turret[1] - y) * metersPerUnit});
  const vector = (bearing, range) => ({x: Math.sin(rad(bearing)) * range, y: Math.cos(rad(bearing)) * range});

  function polar(mapX, mapY) {
    const p = toMeters([mapX, mapY]);
    return {bearing: wrap(Math.atan2(p.x, p.y) * 180 / Math.PI), range: Math.hypot(p.x, p.y)};
  }
  function mapPoint(bearing, range) {
    const p = vector(bearing, range);
    return [turret[0] + p.x / metersPerUnit, turret[1] - p.y / metersPerUnit];
  }

  const rangeFor = (charge, el) => chargeRange[charge] * Math.sin(rad(2 * el));
  function elevationFor(charge, range) {
    const ratio = range / chargeRange[charge];
    if (ratio > 1) return null;
    const el = Math.asin(ratio) * 90 / Math.PI;
    return el >= elevation.min && el <= elevation.max ? el : null;
  }

  const winds = [
    {from: 'utara', to: 'selatan', x: 0, y: -1},
    {from: 'selatan', to: 'utara', x: 0, y: 1},
    {from: 'barat', to: 'timur', x: 1, y: 0},
    {from: 'timur', to: 'barat', x: -1, y: 0}
  ];
  function randomWind(random = Math.random) {
    const direction = winds[Math.floor(random() * winds.length)];
    const strong = random() < .5;
    return {...direction, strength: strong ? 'sedang' : 'lemah', drift: strong ? 160 : 80};
  }

  /* Titik jatuh: arah laras + isian + elevasi, digeser angin (sebanding jarak) dan sebaran kecil. */
  function impact(shot, wind, random = Math.random, spread = 1) {
    const range = rangeFor(shot.charge, shot.el);
    const p = vector(shot.az, range);
    const drift = wind.drift * range / 4000;
    const scatter = () => (random() * 2 - 1) * dispersion * spread;
    return {x: p.x + wind.x * drift + scatter(), y: p.y + wind.y * drift + scatter(), range};
  }

  /* Selisih dilihat searah garis turret → sasaran: along + berarti lewat, cross + berarti ke kanan. */
  function offset(point, target) {
    const goal = toMeters(target);
    const length = Math.hypot(goal.x, goal.y);
    const ux = goal.x / length, uy = goal.y / length;
    const dx = point.x - goal.x, dy = point.y - goal.y;
    return {along: dx * ux + dy * uy, cross: dx * uy - dy * ux, distance: Math.hypot(dx, dy)};
  }

  const toMap = point => [turret[0] + point.x / metersPerUnit, turret[1] - point.y / metersPerUnit];
  const api = {turret, metersPerUnit, chargeRange, elevation, rangeLimit,
    clamp, wrap, polar, mapPoint, toMap, toMeters, rangeFor, elevationFor, randomWind, impact, offset};
  if (typeof module === 'object' && module.exports) module.exports = api;
  else window.GreyfordBallistics = api;
})();
