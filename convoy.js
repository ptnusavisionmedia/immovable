/* Aturan kawal konvoi. Murni hitungan, tanpa tampilan. Jarak dalam meter; titik dalam satuan peta (1 satuan = 10 m). */
(() => {
  'use strict';
  const UNIT = 10;
  const dist = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1]) * UNIT;

  /* Panjang kumulatif rute, dihitung sekali per misi. */
  function measure(def) {
    if (def.marks) return def.marks;
    const marks = [0];
    for (let i = 1; i < def.route.length; i++) marks.push(marks[i - 1] + dist(def.route[i], def.route[i - 1]));
    return def.marks = marks;
  }
  const length = def => measure(def)[def.route.length - 1];

  /* Titik peta pada jarak s meter dari awal rute. */
  function pointAt(def, s) {
    const marks = measure(def), route = def.route;
    if (s <= 0) return route[0];
    if (s >= length(def)) return route[route.length - 1];
    let i = 1;
    while (marks[i] < s) i++;
    const t = (s - marks[i - 1]) / (marks[i] - marks[i - 1]);
    return [route[i - 1][0] + (route[i][0] - route[i - 1][0]) * t, route[i - 1][1] + (route[i][1] - route[i - 1][1]) * t];
  }

  /* Potongan rute antara dua jarak, untuk digambar. */
  function slice(def, from, to) {
    const marks = measure(def);
    return [pointAt(def, from), ...def.route.filter((_, i) => marks[i] > from && marks[i] < to), pointAt(def, to)];
  }

  const create = def => ({
    s: 0, trucks: def.trucks, effects: [], gun: true,
    lit: false, covered: false, inZone: false, exposed: 0, nextHit: def.hit.first, half: false
  });

  const near = (state, kind, point, radius) => state.effects.some(e => e.kind === kind && dist(e.at, point) <= (radius ?? e.radius));

  /* Maju dt detik. now = waktu misi dalam ms. Mengembalikan daftar kejadian untuk radio. */
  function step(state, def, dt, now) {
    const events = [];
    state.effects = state.effects.filter(e => e.until > now);
    const head = pointAt(def, state.s);
    const lit = near(state, 'light', head);
    if (lit !== state.lit) { state.lit = lit; events.push(lit ? 'lit' : 'dark'); }
    state.s = Math.min(length(def), state.s + (lit ? def.speed.lit : def.speed.dark) * dt);

    const inZone = state.gun && state.s >= def.zone[0] && state.s < def.zone[1];
    const covered = near(state, 'smoke', head) || near(state, 'smoke', def.target, def.smoke.blind);
    if (inZone && !state.inZone) { state.exposed = 0; state.nextHit = def.hit.first; if (!covered) events.push('zone'); }
    if (inZone && covered && !state.covered) events.push('smoke');
    state.inZone = inZone; state.covered = covered;
    if (inZone && !covered) {
      state.exposed += dt;
      if (state.exposed >= state.nextHit) {
        state.nextHit += def.hit.every;
        state.trucks--;
        events.push(state.trucks > 0 ? 'hit' : 'lost');
      }
    }
    if (!state.half && state.s >= length(def) / 2) { state.half = true; events.push('half'); }
    if (state.trucks > 0 && state.s >= length(def)) events.push('arrive');
    return events;
  }

  /* Peluru mendarat di titik peta `at`. scale: penyempitan cahaya oleh kabut (1 = penuh).
     Mengembalikan kejadian dan catatan singkat untuk daftar tembakan. */
  function land(state, def, shell, at, now, scale = 1) {
    const head = pointAt(def, state.s);
    // Jalan yang masih akan dilewati: dari kepala konvoi sampai 1,2 km ke depan.
    const ahead = [];
    for (let s = state.s; s <= Math.min(length(def), state.s + 1200); s += 60) ahead.push(pointAt(def, s));
    const toRoad = Math.min(...ahead.map(p => dist(p, at)));
    const far = {events: ['far'], report: 'Jauh dari jalan konvoi', wanted: pointAt(def, state.s + def.lead)};
    if (shell === 'Lentera') {
      const radius = def.light.radius * scale;
      state.effects.push({kind: 'light', at, radius, until: now + def.light.seconds * 1000});
      if (dist(head, at) <= radius) return {events: [], report: 'Cahaya menerangi konvoi'};
      return toRoad <= radius ? {events: ['ahead'], report: 'Cahaya di jalan depan konvoi'} : far;
    }
    if (shell === 'Tirai') {
      state.effects.push({kind: 'smoke', at, radius: def.smoke.radius, until: now + def.smoke.seconds * 1000});
      if (state.gun && dist(def.target, at) <= def.smoke.blind) return {events: state.inZone ? [] : ['smoke'], report: 'Asap membutakan meriam musuh'};
      return toRoad <= def.smoke.radius ? {events: [], report: 'Asap menutup jalan konvoi'} : far;
    }
    // Peluru ledak.
    if (dist(head, at) <= def.blast.friendly) {
      state.trucks = Math.max(0, state.trucks - 2);
      return {events: [state.trucks > 0 ? 'own' : 'ownLost'], report: 'Peluru ledak jatuh di konvoi'};
    }
    if (state.gun && dist(def.target, at) <= def.blast.gun) {
      state.gun = false;
      return {events: ['gunDown'], report: 'Meriam musuh hancur'};
    }
    return {events: ['boom'], report: 'Ledakan, tidak mengenai apa-apa'};
  }

  const api = {length, pointAt, slice, create, step, land};
  if (typeof module === 'object' && module.exports) module.exports = api;
  else window.GreyfordConvoy = api;
})();
