'use strict';

const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');

const assets = new Set([
  'index.html', 'style.css', 'game.js', 'interior.js', 'audio.js', 'ballistics.js', 'radio-lines.js', 'missions.js', 'convoy.js', 'weather.js',
  'insignia.svg', 'greyford-map.svg', 'greyford-cover.jpg',
  ...fs.readdirSync(path.join(__dirname, 'audio')).filter(name => name.endsWith('.mp3')).map(name => 'audio/' + name)
]);
const types = {
  '.html':'text/html; charset=utf-8', '.css':'text/css; charset=utf-8', '.js':'text/javascript; charset=utf-8',
  '.svg':'image/svg+xml', '.jpg':'image/jpeg', '.mp3':'audio/mpeg'
};
const server = http.createServer((req, res) => {
  const pathname = (req.url || '/').split('?')[0];
  const name = pathname === '/' ? 'index.html' : pathname.slice(1);
  if (!['GET','HEAD'].includes(req.method) || !assets.has(name)) {
    res.writeHead(404).end();
    return;
  }
  fs.readFile(path.join(__dirname, name), (error, data) => {
    if (error) { res.writeHead(404).end(); return; }
    res.writeHead(200, {'Content-Type':types[path.extname(name)], 'Content-Length':data.length});
    res.end(req.method === 'HEAD' ? undefined : data);
  });
});
const port = Number(process.env.PORT || 4173);
server.listen(port, '127.0.0.1', () => console.log('Immovable: http://127.0.0.1:' + server.address().port));
