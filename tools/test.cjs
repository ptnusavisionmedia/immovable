'use strict';
// Uji balistik semua misi dan kelengkapan suara. Pakai: node tools/test.cjs
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');
const B = require('../ballistics.js');
const radio = require('../radio-lines.js');
const {missions, shells, sites} = require('../missions.js');

const half = v => Math.round(v * 2) / 2;
let seed = 7;
const random = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const calm = {x: 0, y: 0, drift: 0};
// Misi bertahap diuji tahap demi tahap.
const stagesOf = m => m.stages ? m.stages.map(s => ({...m, ...s})) : [m];
const defs = missions.flatMap(stagesOf);

/* Pemain yang membaca kartu angin dengan benar, dibulatkan ke setengah derajat. */
function solve(goal, wind, charge) {
  let range = Math.hypot(goal.x, goal.y), x = goal.x, y = goal.y;
  for (let i = 0; i < 4; i++) {
    const drift = wind.drift * range / 4000;
    x = goal.x - wind.x * drift; y = goal.y - wind.y * drift;
    range = Math.hypot(x, y);
  }
  const el = B.elevationFor(charge, range);
  return el === null ? null : {az: half(B.wrap(Math.atan2(x, y) * 180 / Math.PI)), el: half(el), charge};
}

for (const mission of defs) {
  if (mission.escort) continue;
  const goal = B.toMeters(mission.target);
  for (let w = 0; w < 300; w++) {
    const wind = B.randomWind(random);
    const shots = [1, 2, 3].map(charge => solve(goal, wind, charge)).filter(Boolean);
    assert(shots.length, mission.id + ': tidak ada isian yang sampai');
    for (const shot of shots) {
      const miss = B.offset(B.impact(shot, wind, random), mission.target);
      assert(miss.distance <= mission.radius, mission.id + ': bidikan benar meleset ' + miss.distance.toFixed(0) + ' m (isian ' + shot.charge + ')');
    }
  }
  // Mengabaikan angin sedang tidak boleh gratis.
  const blind = solve(goal, calm, [1, 2, 3].find(c => solve(goal, calm, c)));
  const worst = Math.max(...[[0, 1], [0, -1], [1, 0], [-1, 0]].map(([x, y]) =>
    B.offset(B.impact(blind, {x, y, drift: 160}, () => .5), mission.target).distance));
  assert(worst > mission.radius - 30, mission.id + ': angin tidak berpengaruh');
  // Tanda koreksi: laras ke kanan sasaran → cross positif, elevasi rendah → along negatif.
  assert(B.offset(B.impact({...blind, az: blind.az + 5}, calm, () => .5), mission.target).cross > 150);
  assert(B.offset(B.impact({...blind, el: blind.el - 4}, calm, () => .5), mission.target).along < -50);
  // Titik jatuh di peta = sasaran bila tembakan sempurna.
  const [mx, my] = B.toMap(B.impact(blind, calm, () => .5));
  assert(Math.hypot(mx - mission.target[0], my - mission.target[1]) < 6);
  // Naskah dan peluru yang dirujuk misi harus ada.
  for (const key of [mission.call, mission.order]) assert(radio.lines[key], 'naskah hilang: ' + key);
  for (const [shell, outcome] of Object.entries(mission.accepts)) {
    assert(shells[shell], 'peluru tidak dikenal: ' + shell);
    for (const key of outcome.keys) assert(radio.lines[key], 'naskah hilang: ' + key);
  }
}

// Kawal konvoi: aturan di convoy.js.
const C = require('../convoy.js');
for (const escort of defs.filter(m => m.escort)) {
  for (const key of [escort.call, escort.order]) assert(radio.lines[key], 'naskah hilang: ' + key);
  for (const point of escort.route) assert([1, 2, 3].some(c => B.elevationFor(c, B.polar(...point).range) !== null), escort.id + ': titik rute di luar jangkauan');
  assert(B.elevationFor(3, B.polar(...escort.target).range) !== null, escort.id + ': meriam musuh di luar jangkauan');
  const play = policy => {
    const state = C.create(escort);
    for (let t = 0; t < escort.deadline; t += 250) {
      policy(state, t);
      const events = C.step(state, escort, .25, t);
      if (events.includes('arrive')) return {won: true, trucks: state.trucks, t};
      if (events.includes('lost')) return {won: false, trucks: 0, t};
    }
    return {won: false, trucks: state.trucks};
  };
  const light = (state, t) => { if (t % 55000 === 0) C.land(state, escort, 'Lentera', C.pointAt(escort, state.s + 300), t); };
  // Tanpa tembakan, konvoi tidak sampai sebelum kabut terangkat.
  assert(!play(() => {}).won, escort.id + ': menang tanpa menembak');
  // Hanya cahaya: sampai, tetapi kehilangan truk di daerah terbuka.
  const bare = play(light);
  assert(bare.trucks < escort.trucks, escort.id + ': daerah terbuka tidak berbahaya');
  // Cahaya terus-menerus dan asap di daerah terbuka: semua truk sampai.
  const smoked = play((state, t) => {
    light(state, t);
    if (state.s > escort.zone[0] - 500 && state.s < escort.zone[1] && t % 30000 === 0) C.land(state, escort, 'Tirai', C.pointAt(escort, state.s + 250), t);
  });
  assert(smoked.won && smoked.trucks === escort.trucks, escort.id + ': permainan sempurna gagal ' + JSON.stringify(smoked));
  // Membutakan atau menghancurkan meriam juga menyelamatkan semua truk.
  const blind = play((state, t) => { light(state, t); if (t % 80000 === 0) C.land(state, escort, 'Tirai', escort.target, t); });
  assert(blind.won && blind.trucks === escort.trucks, escort.id + ': asap di meriam tidak menolong');
  const killed = play((state, t) => { light(state, t); if (t === 0) C.land(state, escort, 'Godam', escort.target, t); });
  assert(killed.won && killed.trucks === escort.trucks, escort.id + ': menghancurkan meriam tidak menolong');
  // Peluru ledak di atas konvoi memakan korban.
  const own = C.create(escort);
  assert(C.land(own, escort, 'Godam', escort.route[0], 0).events[0] === 'own' && own.trucks === escort.trucks - 2);
  for (const key of ['cvLit', 'cvDark', 'cvAhead', 'cvFar', 'cvZone', 'cvHit', 'cvSmoke', 'cvGunDown', 'cvOwn', 'cvBoom', 'cvHalf', 'cvWin', 'cvWinSome', 'cvLost', 'cvLate']) assert(radio.lines[key], 'naskah hilang: ' + key);
}

// Tempat warga: ada klipnya, di dalam lembar peta, dan tidak menimpa sasaran misi mana pun.
for (const site of sites) {
  assert(radio.lines[site.clip], 'naskah hilang: ' + site.clip);
  assert(site.at[0] > 45 && site.at[0] < 675 && site.at[1] > 39 && site.at[1] < 449);
  for (const mission of defs) if (!mission.friendly) {
    const meters = Math.hypot(site.at[0] - mission.target[0], site.at[1] - mission.target[1]) * 10;
    // Misi dengan nearSite sengaja menaruh sasaran di dekat tempat warga, tetapi tidak di dalamnya.
    if (mission.nearSite === site.name) assert(meters > site.radius && meters < site.radius + 120, site.name + ': jarak sasaran ' + mission.id + ' tidak masuk akal');
    else assert(meters > site.radius + mission.radius, site.name + ' menimpa sasaran ' + mission.id);
  }
}

// Cuaca: kabut hanyut searah angin, angin berubah, kerapatan selalu 0..2.
const Wx = require('../weather.js');
{
  const east = {from: 'barat', to: 'timur', x: 1, y: 0, strength: 'lemah', drift: 80};
  const sky = Wx.create(east, random);
  const before = sky.blobs.map(b => b.x);
  Wx.step(sky, 10, 0, B.randomWind, random);
  sky.blobs.forEach((b, i) => assert(b.x > before[i] || b.x < 0, 'kabut tidak hanyut ke timur'));
  let shifts = 0;
  for (let t = 0; t < 400000; t += 500) {
    if (Wx.step(sky, .5, t, B.randomWind, random).includes('shift')) shifts++;
    for (const b of sky.blobs) assert(b.x >= -b.r - 2 && b.x <= 700 + b.r + 2 && b.y >= -b.r - 2 && b.y <= 480 + b.r + 2, 'kabut keluar lembar');
    assert([0, 1, 2].includes(Wx.density(sky, [350, 240])));
  }
  assert(shifts >= 2 && shifts <= 4, 'angin berubah ' + shifts + ' kali dalam 400 detik');
  const one = {wind: east, blobs: [{kind: 'dense', x: 100, y: 100, r: 50}, {kind: 'clear', x: 400, y: 100, r: 50}], nextShift: 1e12};
  assert(Wx.density(one, [100, 100]) === 2 && Wx.density(one, [400, 100]) === 0 && Wx.density(one, [250, 300]) === 1);
  // Kabut pekat menyempitkan cahaya Lentera di misi konvoi.
  const escort = missions.find(m => m.escort), state = C.create(escort);
  C.land(state, escort, 'Lentera', escort.route[0], 0, .65);
  assert(Math.abs(state.effects[0].radius - escort.light.radius * .65) < 1e-9);
}

for (const key of ['windShift', 'windN', 'windS', 'windE', 'windW', 'windWeak', 'windStrong', 'fogDense', 'fogClear', 'unsure1', 'unsure2', 'panic1', 'panic2', 'photoSent', 'wrongShell', 'ceasefire', 'photo', 'last', 'out', 'again1', 'again2', 'interim1', 'interim2', 'interim3', 'near1', 'near2', 'miss1', 'miss2', 'far1']) assert(radio.lines[key], 'naskah hilang: ' + key);
for (const key of Object.keys(radio.lines)) assert(fs.existsSync(path.join(__dirname, '..', 'audio', key + '.mp3')), 'klip hilang: ' + key);
for (const axis of ['short', 'long', 'left', 'right']) for (const meters of [60, 175, 520, 900, 901, 4000]) assert(radio.lines[radio.fragment(axis, meters)]);


// Misi baru: batas waktu, tahap, dan laras panas.
for (const m of missions) {
  if (m.limit) { assert(m.timeUp && radio.lines[m.timeUpKey ?? 'timeUp'], m.id + ': batas waktu tanpa teks'); assert(m.limit >= 120000); }
  if (m.stages) {
    assert(m.stages.length >= 2 && m.stages.every(st => st.order && st.accepts && Object.keys(st.accepts).length), m.id + ': tahap tidak lengkap');
    for (const st of m.stages) assert(radio.lines[st.order], 'naskah hilang: ' + st.order);
  }
}
const longMission = missions.find(m => m.limit);
assert(B.polar(...longMission.target).range > 5000, 'misi batas waktu harus jauh');
{
  const shot = {az: 90, el: 30, charge: 3};
  const spread = (k) => { let max = 0; for (let i = 0; i < 400; i++) { const hit = B.impact(shot, calm, random, k), base = B.impact(shot, calm, () => .5, 1); max = Math.max(max, Math.hypot(hit.x - base.x, hit.y - base.y)); } return max; };
  assert(spread(2) > spread(1) * 1.5, 'laras panas tidak melebarkan sebaran');
  assert(Math.abs(B.impact(shot, calm, () => .5, 3).x - B.impact(shot, calm, () => .5, 1).x) < 1e-9, 'sebaran tengah bergeser');
}
const depot = missions.find(m => m.nearSite);
const site = sites.find(s => s.name === depot.nearSite);
{
  // Tembakan terburuk yang masih dihitung kena harus memakan korban, tembakan tengah tidak.
  const d = Math.hypot(site.at[0] - depot.target[0], site.at[1] - depot.target[1]) * 10;
  const worst = d - depot.radius;
  assert(worst < site.radius && Math.round(site.people * (1 - worst / site.radius)) >= 2, 'tidak ada taruhan di misi lumbung');
  assert(d > site.radius, 'tembakan tepat sasaran tidak boleh mengenai warga');
}
console.log('Semua uji lulus.');
