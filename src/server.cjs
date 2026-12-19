'use strict';
// SYNTH.M5 FLASHER: static page served on loopback only. No uploads, no write paths on the server.
// The browser talks to the device over WebUSB / Web Serial; this server only hands out the page
// and lists verified backup files (names + sizes) so the page can refuse to write without one.
const http = require('node:http'), fs = require('node:fs'), path = require('node:path'), os = require('node:os');
const PORT = Number(process.env.SYNTH_M5_FLASHER_PORT) || 37860;
const HOSTS = ['127.0.0.1:' + PORT, 'localhost:' + PORT];
const pub = path.join(__dirname, '..', 'public');
const backups = process.env.SYNTH_M5_BACKUPS || path.join(process.env.HOME || os.homedir(), '.synth-m5', 'backups');
const types = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8' };

function handler(req, res) {
  const h = req.headers;
  if (req.method !== 'GET' || !HOSTS.includes(h.host)) { res.writeHead(403); return res.end('403'); }
  const url = req.url.split('?')[0];
  if (url === '/backups') {
    let list = [];
    try {
      list = fs.readdirSync(backups).filter(f => /^[A-Za-z0-9._-]+\.bin$/.test(f)).map(f => {
        const s = fs.statSync(path.join(backups, f));
        return { name: f, size: s.size, time: s.mtimeMs };
      });
    } catch { /* no backup folder yet */ }
    res.writeHead(200, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' });
    return res.end(JSON.stringify({ list }));
  }
  const name = url === '/' ? 'index.html' : url.slice(1);
  if (!/^[a-z0-9.]+$/.test(name) || !types[path.extname(name)]) { res.writeHead(404); return res.end('404'); }
  fs.readFile(path.join(pub, name), (e, b) => {
    if (e) { res.writeHead(404); return res.end('404'); }
    res.writeHead(200, {
      'Content-Type': types[path.extname(name)], 'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff',
      'Content-Security-Policy': "default-src 'none'; script-src 'self' 'unsafe-inline'; style-src 'unsafe-inline'; connect-src 'self'; img-src data:; frame-ancestors 'none'; base-uri 'none'; form-action 'none'"
    });
    res.end(b);
  });
}

if (require.main === module) {
  http.createServer(handler)
    .on('error', e => { console.error('Flasher: ' + e.code); process.exit(1); })
    .listen(PORT, '127.0.0.1', () => console.log('Flasher ready at http://' + HOSTS[0]));
}
module.exports = { handler, PORT };
