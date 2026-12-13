/* Cuaca Greyford: gumpalan kabut yang hanyut searah angin, dan angin yang bisa berubah di tengah misi.
   Murni hitungan. Titik dalam satuan peta (lembar 700 × 480, y ke bawah = selatan). */
(() => {
  'use strict';
  const W = 700, H = 480;
  // Laju hanyut kabut, satuan peta per detik (1 satuan = 10 m).
  const drift = wind => wind.strength === 'sedang' ? 1.4 : .8;
  const between = (random, min, max) => min + random() * (max - min);

  function create(wind, random = Math.random) {
    const blob = (kind, min, max) => ({kind, x: between(random, 60, W - 60), y: between(random, 50, H - 50), r: between(random, min, max)});
    return {
      wind,
      // dense: kabut pekat. clear: celah kabut. Di luar keduanya kabut tebal biasa.
      blobs: [blob('dense', 95, 130), blob('dense', 85, 120), blob('dense', 80, 110), blob('clear', 85, 115), blob('clear', 75, 100)],
      nextShift: between(random, 100, 160) * 1000
    };
  }

  /* 0 tipis (celah), 1 tebal, 2 pekat. Celah yang tertutup gumpalan pekat jadi tebal. */
  function density(state, [x, y]) {
    const inside = kind => state.blobs.some(b => b.kind === kind && Math.hypot(b.x - x, b.y - y) <= b.r);
    const dense = inside('dense'), clear = inside('clear');
    return dense && clear ? 1 : dense ? 2 : clear ? 0 : 1;
  }

  /* Maju dt detik. pickWind memberi angin baru saat waktunya berubah. Mengembalikan ['shift'] bila angin berubah. */
  function step(state, dt, now, pickWind, random = Math.random) {
    const events = [];
    if (now >= state.nextShift) {
      let next = pickWind(random);
      for (let i = 0; i < 8 && next.from === state.wind.from && next.strength === state.wind.strength; i++) next = pickWind(random);
      if (next.from !== state.wind.from || next.strength !== state.wind.strength) { state.wind = next; events.push('shift'); }
      state.nextShift = now + between(random, 100, 160) * 1000;
    }
    const {wind} = state, move = drift(wind) * dt;
    for (const b of state.blobs) {
      b.x += wind.x * move;
      b.y -= wind.y * move;
      // Gumpalan yang keluar lembar masuk lagi dari sisi datangnya angin.
      if (b.x > W + b.r) { b.x = -b.r; b.y = between(random, 0, H); }
      else if (b.x < -b.r) { b.x = W + b.r; b.y = between(random, 0, H); }
      else if (b.y > H + b.r) { b.y = -b.r; b.x = between(random, 0, W); }
      else if (b.y < -b.r) { b.y = H + b.r; b.x = between(random, 0, W); }
    }
    return events;
  }

  const api = {create, density, step};
  if (typeof module === 'object' && module.exports) module.exports = api;
  else window.GreyfordWeather = api;
})();
