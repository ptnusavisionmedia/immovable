/* Menyalin isi versi web ke proyek Godot, supaya angka, naskah, bentuk turret, dan suara satu sumber.
   1. node godot/tools/export-web-assets.cjs
   2. buka http://localhost:4180 di browser (mesh, gambar, dan efek suara butuh canvas dan Web Audio), tunggu "Selesai".
   3. godot --headless --path godot --script res://tools/build_mesh.gd
   Langkah 1 saja sudah cukup bila yang berubah hanya misi, naskah, balistik, atau klip suara. */
const fs = require('fs');
const path = require('path');
const http = require('http');

const web = path.resolve(__dirname, '..', '..');
const godot = path.resolve(__dirname, '..');
const radio = require(path.join(web, 'radio-lines.js'));
const {missions, shells, sites} = require(path.join(web, 'missions.js'));
const ballistics = require(path.join(web, 'ballistics.js'));
const convoyRules = require(path.join(web, 'convoy.js'));
const weatherRules = require(path.join(web, 'weather.js'));

for (const dir of ['scripts', 'audio', 'sfx', 'assets/raw', 'assets/icons', 'tests']) fs.mkdirSync(path.join(godot, dir), {recursive: true});
// Bahan mentah mesh tidak ikut diimpor atau diekspor Godot.
fs.writeFileSync(path.join(godot, 'assets', 'raw', '.gdignore'), '');

const keys = Object.keys(radio.lines);
const lines = Object.fromEntries(keys.map(key => [key, radio.lines[key][0]]));
for (const key of keys) fs.copyFileSync(path.join(web, 'audio', key + '.mp3'), path.join(godot, 'audio', key + '.mp3'));
fs.copyFileSync(path.join(web, 'greyford-cover.jpg'), path.join(godot, 'assets', 'cover.jpg'));
fs.copyFileSync(path.join(web, 'insignia.svg'), path.join(godot, 'icon.svg'));

const gd = value => JSON.stringify(value, null, '\t');
fs.writeFileSync(path.join(godot, 'scripts', 'content.gd'),
  '# Dibuat oleh tools/export-web-assets.cjs. Jangan diubah dengan tangan.\nclass_name Content\nextends RefCounted\n\n' +
  'const MISSIONS := ' + gd(missions) + '\n\nconst SHELLS := ' + gd(shells) + '\n\nconst SITES := ' + gd(sites) + '\n\nconst LINES := ' + gd(lines) + '\n');

/* Angka acuan dari aturan web, dipakai uji GDScript. */
const still = () => .5;
const impacts = [];
for (const az of [0, 37.5, 90, 221.4, 359]) for (const el of [15, 27.3, 45]) for (const charge of [1, 2, 3]) {
  const wind = {x: az > 90 ? 1 : 0, y: az > 90 ? 0 : -1, drift: charge === 2 ? 160 : 80};
  const hit = ballistics.impact({az, el, charge}, wind, still);
  const off = ballistics.offset(hit, missions[0].target);
  const polar = ballistics.polar(...ballistics.toMap(hit));
  impacts.push({az, el, charge, wind, x: hit.x, y: hit.y, along: off.along, cross: off.cross, bearing: polar.bearing, range: polar.range});
}

/* Satu perjalanan konvoi dengan tembakan berjadwal; hasil tiap saat harus sama di Godot. */
const escort = JSON.parse(JSON.stringify(missions.find(m => m.escort)));
const convoy = convoyRules.create(escort);
const convoyLog = [];
const shotsPlan = [];
let now = 0;
for (let tick = 0; tick < 2400 && convoy.trucks > 0 && convoy.s < convoyRules.length(escort); tick++) {
  now += 250;
  if (tick % 120 === 0) {
    const n = shotsPlan.length;
    const spot = n % 5 === 4 ? escort.target : n % 5 === 3 ? convoyRules.pointAt(escort, convoy.s) : convoyRules.pointAt(escort, convoy.s + 300);
    const shell = ['Lentera', 'Lentera', 'Tirai', 'Godam', 'Godam'][n % 5];
    const scale = n % 2 ? .65 : 1;
    const result = convoyRules.land(convoy, escort, shell, spot, now, scale);
    shotsPlan.push({tick, shell, at: spot, scale, report: result.report, events: result.events});
  }
  const events = convoyRules.step(convoy, escort, .25, now);
  if (events.length || tick % 200 === 0) convoyLog.push({tick, events, s: convoy.s, trucks: convoy.trucks, lit: convoy.lit, covered: convoy.covered});
}

/* Cuaca memakai deret acak tetap supaya bisa diulang di Godot. */
const sequence = Array.from({length: 97}, (_, i) => ((i * 7919 + 1234) % 9973) / 9973);
const stream = () => { let i = 0; return () => sequence[i++ % sequence.length]; };
const random = stream();
const sky = weatherRules.create({...ballistics.randomWind(() => .1)}, random);
const weatherLog = [];
for (let tick = 0; tick < 1200; tick++) {
  const events = weatherRules.step(sky, .5, tick * 500, ballistics.randomWind, random);
  if (events.length || tick % 100 === 0) weatherLog.push({tick, events, wind: sky.wind.from + ' ' + sky.wind.strength,
    at: [[120, 110], [360, 240], [600, 380]].map(p => weatherRules.density(sky, p))});
}

fs.writeFileSync(path.join(godot, 'tests', 'web_cases.gd'),
  '# Dibuat oleh tools/export-web-assets.cjs dari aturan versi web.\nextends RefCounted\n\nconst IMPACTS := ' + JSON.stringify(impacts) +
  '\nconst CONVOY_SHOTS := ' + JSON.stringify(shotsPlan) + '\nconst CONVOY := ' + JSON.stringify(convoyLog) +
  '\nconst SEQUENCE := ' + JSON.stringify(sequence) + '\nconst WEATHER := ' + JSON.stringify(weatherLog) + '\n');

console.log('content.gd: ' + missions.length + ' misi, ' + keys.length + ' klip. web_cases.gd: ' + impacts.length + ' balistik, ' + convoyLog.length + ' konvoi, ' + weatherLog.length + ' cuaca.');

const page = `<!doctype html><meta charset="utf-8"><title>Ekspor aset Immovable</title><body style="font:16px sans-serif">
<p id="log">Mengekspor...</p><canvas id="c" style="width:640px;height:360px"></canvas>
<script src="/ballistics.js"></script><script src="/interior.js"></script><script src="/audio.js"></script>
<script>
const save = (name, body) => fetch('/save/' + name, {method: 'POST', body}).then(r => { if (!r.ok) throw new Error(name); });
const png = canvas => new Promise(done => canvas.toBlob(done, 'image/png'));
const picture = async (url, width, height) => {
  const image = new Image(); image.src = url; await image.decode();
  const canvas = document.createElement('canvas'); canvas.width = width; canvas.height = height;
  canvas.getContext('2d').drawImage(image, 0, 0, width, height);
  return png(canvas);
};
function wav(samples, rate) {
  const view = new DataView(new ArrayBuffer(44 + samples.length * 2));
  const text = (at, value) => [...value].forEach((c, i) => view.setUint8(at + i, c.charCodeAt(0)));
  text(0, 'RIFF'); view.setUint32(4, 36 + samples.length * 2, true); text(8, 'WAVEfmt ');
  view.setUint32(16, 16, true); view.setUint16(20, 1, true); view.setUint16(22, 1, true); view.setUint32(24, rate, true);
  view.setUint32(28, rate * 2, true); view.setUint16(32, 2, true); view.setUint16(34, 16, true); text(36, 'data'); view.setUint32(40, samples.length * 2, true);
  samples.forEach((s, i) => view.setInt16(44 + i * 2, Math.max(-1, Math.min(1, s)) * 32767, true));
  return view.buffer;
}
/* Efek dan dengung ruang dirender oleh kelas TurretAudio versi web, tanpa diubah. */
async function sound(seconds, from, setup) {
  const rate = 44100, context = new OfflineAudioContext(1, rate * seconds, rate);
  const audio = new window.TurretAudio();
  audio.context = context; audio.unlocked = true; audio.volume = 1;
  audio.buildRoom();
  audio.master.gain.value = 1;
  setup(audio);
  const data = (await context.startRendering()).getChannelData(0);
  return wav(data.slice(rate * from), rate);
}
(async () => {
  new window.TurretScene(document.querySelector('#c'));
  const mesh = window.__mesh;
  const atlas = mesh.atlas.canvas, pixels = atlas.getContext('2d').getImageData(0, 0, atlas.width, atlas.height).data;
  /* Nama gambar yang punya piksel tembus pandang: mukanya masuk permukaan alpha. */
  const alpha = Object.entries(mesh.atlas.regions).filter(([, [x, y, w, h]]) => {
    for (let j = y + 2; j < y + h - 2; j += 2) for (let i = x + 2; i < x + w - 2; i += 2) if (pixels[(j * atlas.width + i) * 4 + 3] < 250) return true;
    return false;
  }).map(([name]) => name);
  /* Nomor segitiga yang teksturnya tembus pandang, dibaca dari UV tengahnya. */
  const v = mesh.vertices, see = [];
  for (let t = 0; t < v.length / 36; t++) {
    const uv = axis => (v[t * 36 + 9 + axis] + v[t * 36 + 21 + axis] + v[t * 36 + 33 + axis]) / 3;
    const x = uv(0) * atlas.width, y = uv(1) * atlas.height;
    if (alpha.some(name => { const [rx, ry, rw, rh] = mesh.atlas.regions[name]; return x > rx && x < rx + rw && y > ry && y < ry + rh; })) see.push(t);
  }
  await save('turret.bin', new Float32Array(v));
  await save('turret.json', JSON.stringify({groups: mesh.groups.map(g => ({name: g.name, axis: g.axis, pivot: g.pivot, vertex: g.vertex})), see}));
  await save('areas.json', JSON.stringify(window.__areas));
  await save('atlas.png', await png(atlas));
  await save('map.png', await picture('/greyford-map.svg', 1400, 960));

  /* Ikon tombol dari simbol SVG di index.html. */
  const doc = new DOMParser().parseFromString(await (await fetch('/index.html')).text(), 'text/html');
  const symbols = [...doc.querySelectorAll('symbol')];
  for (const symbol of symbols) {
    const svg = '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="' + symbol.getAttribute('viewBox') +
      '" fill="none" stroke="#fff" stroke-width="1.65" stroke-linecap="round" stroke-linejoin="round" color="#fff">' + symbol.innerHTML + '</svg>';
    await save(symbol.id + '.png', await picture('data:image/svg+xml;charset=utf-8,' + encodeURIComponent(svg), 96, 96));
  }

  for (const name of ['clunk', 'settle', 'squelch', 'tick', 'ram', 'click', 'latch', 'return', 'ring', 'shot']) {
    await save(name + '.wav', await sound(1.3, 0, audio => { audio.room.gain.value = 0; audio.effect(name); }));
  }
  /* Dengung berulang: 4 detik terakhir dari 8, setelah filternya tenang. */
  await save('room.wav', await sound(8, 4, () => {}));
  await save('hiss.wav', await sound(8, 4, audio => { audio.room.gain.value = 0; audio.hiss.gain.value = .021; }));
  await save('traverse.wav', await sound(8, 4, audio => { audio.room.gain.value = 0; audio.traverse.gain.value = .34; }));
  await save('elevate.wav', await sound(8, 4, audio => { audio.room.gain.value = 0; audio.elevate.gain.value = .2; }));
  document.querySelector('#log').textContent = 'Selesai: ' + v.length / 12 + ' titik, ' + see.length + ' segitiga tembus pandang, ' + symbols.length + ' ikon, 14 suara.';
})().catch(error => { document.querySelector('#log').textContent = 'Gagal: ' + error.message; });
</script>`;

/* Nama yang boleh disimpan, beserta tempatnya di proyek Godot. */
function target(name) {
  if (name === 'turret.bin' || name === 'turret.json') return 'assets/raw/' + name;
  if (name === 'areas.json') return 'assets/raw/areas.json';
  if (name === 'atlas.png' || name === 'map.png') return 'assets/' + name;
  if (/^i-[a-z]+\.png$/.test(name)) return 'assets/icons/' + name.slice(2);
  if (/^[a-z]+\.wav$/.test(name)) return 'sfx/' + name;
  return null;
}
const served = {'/ballistics.js': 'text/javascript', '/audio.js': 'text/javascript', '/greyford-map.svg': 'image/svg+xml', '/index.html': 'text/html'};

http.createServer((request, response) => {
  const url = request.url.split('?')[0];
  if (request.method === 'POST') {
    const file = target(url.replace('/save/', ''));
    if (!file) return response.writeHead(404).end();
    const chunks = [];
    request.on('data', chunk => chunks.push(chunk));
    request.on('end', () => {
      let body = Buffer.concat(chunks);
      fs.writeFileSync(path.join(godot, file), body);
      // Area sentuh ruang 3D dipakai skrip, jadi ditulis sebagai konstanta GDScript.
      if (file === 'assets/raw/areas.json') fs.writeFileSync(path.join(godot, 'scripts', 'areas.gd'),
        '# Dibuat oleh tools/export-web-assets.cjs dari interior.js. Jangan diubah dengan tangan.\nextends RefCounted\n\nconst AREAS := ' + body + '\n');
      response.end('ok');
    });
    return;
  }
  if (url === '/') return response.writeHead(200, {'Content-Type': 'text/html; charset=utf-8'}).end(page);
  if (url === '/interior.js') {
    const marker = 'this.areas=buildRoom(mesh);';
    const source = fs.readFileSync(path.join(web, 'interior.js'), 'utf8');
    if (!source.includes(marker)) return response.writeHead(500).end('penanda mesh tidak ditemukan');
    return response.writeHead(200, {'Content-Type': 'text/javascript'}).end(source.replace(marker, marker + 'window.__mesh=mesh;window.__areas=this.areas;'));
  }
  if (served[url]) return response.writeHead(200, {'Content-Type': served[url]}).end(fs.readFileSync(path.join(web, url.slice(1))));
  response.writeHead(404).end();
}).listen(4180, '127.0.0.1', () => console.log('Buka http://localhost:4180 lalu tekan Ctrl+C setelah "Selesai".'));
