/* Menyalin isi versi web ke proyek Godot, supaya angka, naskah, dan bentuk turret satu sumber.
   1. node godot/tools/export-web-assets.cjs
   2. buka http://localhost:4180 di browser (mesh, atlas, dan peta butuh canvas), tunggu "Selesai".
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

for (const dir of ['scripts', 'audio', 'assets/raw', 'tests']) fs.mkdirSync(path.join(godot, dir), {recursive: true});
// Bahan mentah mesh tidak ikut diimpor atau diekspor Godot.
fs.writeFileSync(path.join(godot, 'assets', 'raw', '.gdignore'), '');

/* Misi yang sudah dimainkan di Godot dan klip yang mungkin diputarnya. */
const mission = missions.find(m => m.id === 'lampu');
const shared = /^(interim\d|near\d|miss\d|far1|wrongShell|ceasefire|unsure\d|panic\d|again\d|last|out|photo|civ\w+|(short|long|left|right)(\d+|Far))$/;
const keys = Object.keys(radio.lines).filter(key => shared.test(key) || [mission.call, mission.order, 'success1', 'success2'].includes(key));
const lines = Object.fromEntries(keys.map(key => [key, radio.lines[key][0]]));
for (const key of keys) fs.copyFileSync(path.join(web, 'audio', key + '.mp3'), path.join(godot, 'audio', key + '.mp3'));

fs.writeFileSync(path.join(godot, 'scripts', 'content.gd'),
  '# Dibuat oleh tools/export-web-assets.cjs. Jangan diubah dengan tangan.\nclass_name Content\nextends RefCounted\n\n' +
  'const MISSION := ' + JSON.stringify(mission, null, '\t') + '\n\n' +
  'const SHELLS := ' + JSON.stringify(shells, null, '\t') + '\n\n' +
  'const SITES := ' + JSON.stringify(sites, null, '\t') + '\n\n' +
  'const LINES := ' + JSON.stringify(lines, null, '\t') + '\n');

/* Angka acuan dari balistik web, dipakai uji GDScript. */
const still = () => .5;
const cases = [];
for (const az of [0, 37.5, 90, 221.4, 359]) for (const el of [15, 27.3, 45]) for (const charge of [1, 2, 3]) {
  const wind = {x: az > 90 ? 1 : 0, y: az > 90 ? 0 : -1, drift: charge === 2 ? 160 : 80};
  const hit = ballistics.impact({az, el, charge}, wind, still);
  const off = ballistics.offset(hit, mission.target);
  const polar = ballistics.polar(...ballistics.toMap(hit));
  cases.push({az, el, charge, wind, x: hit.x, y: hit.y, along: off.along, cross: off.cross, bearing: polar.bearing, range: polar.range});
}
fs.writeFileSync(path.join(godot, 'tests', 'ballistics_cases.gd'),
  '# Dibuat oleh tools/export-web-assets.cjs dari ballistics.js.\nextends RefCounted\n\nconst CASES := ' + JSON.stringify(cases) + '\n');

console.log('content.gd, ' + keys.length + ' klip, dan ' + cases.length + ' kasus balistik ditulis.');

const page = `<!doctype html><meta charset="utf-8"><title>Ekspor aset Immovable</title><body style="font:16px sans-serif">
<p id="log">Mengekspor...</p><canvas id="c" style="width:640px;height:360px"></canvas>
<script src="/ballistics.js"></script><script src="/interior.js"></script>
<script>
const save = (name, body) => fetch('/save/' + name, {method: 'POST', body}).then(r => { if (!r.ok) throw new Error(name); });
const png = canvas => new Promise(done => canvas.toBlob(done, 'image/png'));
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
  await save('turret.bin', new Float32Array(mesh.vertices));
  await save('turret.json', JSON.stringify({groups: mesh.groups.map(g => ({name: g.name, axis: g.axis, pivot: g.pivot, vertex: g.vertex})), see}));
  await save('atlas.png', await png(atlas));
  const image = new Image(); image.src = '/greyford-map.svg'; await image.decode();
  const map = document.createElement('canvas'); map.width = 1400; map.height = 960;
  map.getContext('2d').drawImage(image, 0, 0, map.width, map.height);
  await save('map.png', await png(map));
  document.querySelector('#log').textContent = 'Selesai: ' + mesh.vertices.length / 12 + ' titik, ' + see.length + ' segitiga tembus pandang (' + alpha.join(', ') + ')';
})().catch(error => { document.querySelector('#log').textContent = 'Gagal: ' + error.message; });
</script>`;

const outputs = {'turret.bin': 'raw/turret.bin', 'turret.json': 'raw/turret.json', 'atlas.png': 'atlas.png', 'map.png': 'map.png'};
const served = {'/ballistics.js': 'text/javascript', '/greyford-map.svg': 'image/svg+xml'};

http.createServer((request, response) => {
  const url = request.url.split('?')[0];
  if (request.method === 'POST') {
    const name = url.replace('/save/', '');
    if (!Object.hasOwn(outputs, name)) return response.writeHead(404).end();
    const chunks = [];
    request.on('data', chunk => chunks.push(chunk));
    request.on('end', () => {
      fs.writeFileSync(path.join(godot, 'assets', outputs[name]), Buffer.concat(chunks));
      console.log('assets/' + outputs[name]);
      response.end('ok');
    });
    return;
  }
  if (url === '/') return response.writeHead(200, {'Content-Type': 'text/html; charset=utf-8'}).end(page);
  if (url === '/interior.js') {
    const marker = 'this.areas=buildRoom(mesh);';
    const source = fs.readFileSync(path.join(web, 'interior.js'), 'utf8');
    if (!source.includes(marker)) return response.writeHead(500).end('penanda mesh tidak ditemukan');
    return response.writeHead(200, {'Content-Type': 'text/javascript'}).end(source.replace(marker, marker + 'window.__mesh=mesh;'));
  }
  if (served[url]) return response.writeHead(200, {'Content-Type': served[url]}).end(fs.readFileSync(path.join(web, url.slice(1))));
  response.writeHead(404).end();
}).listen(4180, '127.0.0.1', () => console.log('Buka http://localhost:4180 lalu tekan Ctrl+C setelah "Selesai".'));
