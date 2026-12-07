// Local, headless startup check; does not control an existing browser session.
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const os = require('node:os');
const { spawn } = require('node:child_process');
const build = process.env.HORDE_WEB_BUILD ? path.resolve(process.env.HORDE_WEB_BUILD) : path.resolve(__dirname, '../build/web');
const chrome = process.env.HORDE_CHROME || 'C:/Program Files/Google/Chrome/Application/chrome.exe';
const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'horde-browser-'));
const types = { '.html': 'text/html', '.js': 'application/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream', '.png': 'image/png' };
const server = http.createServer((req, res) => {
  const filename = path.basename(decodeURIComponent((req.url || '/').split('?')[0])) || 'index.html';
  const file = path.join(build, filename);
  fs.readFile(file, (err, bytes) => {
    if (err) { res.writeHead(404); res.end(); return; }
    res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream' });
    res.end(bytes);
  });
});
server.listen(0, '127.0.0.1', () => {
  const url = `http://127.0.0.1:${server.address().port}/index.html`;
  const child = spawn(chrome, ['--headless=new', '--disable-background-networking', '--disable-extensions', '--disable-sync', '--no-first-run', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--virtual-time-budget=25000', `--user-data-dir=${profile}`, '--dump-dom', url], { windowsHide: true });
  let html = '', errors = '';
  child.stdout.on('data', x => html += x);
  child.stderr.on('data', x => errors += x);
  const timeout = setTimeout(() => child.kill(), 45000);
  child.on('error', e => { console.error(e.message); process.exitCode = 1; server.close(); });
  child.on('close', code => {
    clearTimeout(timeout);
    server.close();
    const stillLoading = /<div\s+id="status"/.test(html);
    if (code === 0 && html.includes('<canvas') && !stillLoading) console.log('PASS: Web engine initialized and status overlay removed');
    else { console.error('Web initialization not confirmed; exit:', code, 'status element remains:', stillLoading); console.error(errors.slice(-2000)); process.exitCode = 1; }
    // Only remove the exact temporary profile created above, after checking its real path.
    try {
      const resolved = fs.realpathSync(profile);
      const temp = fs.realpathSync(os.tmpdir());
      if (path.dirname(resolved).toLowerCase() === temp.toLowerCase() && path.basename(resolved).startsWith('horde-browser-')) fs.rmSync(resolved, { recursive: true, force: true });
    } catch (e) { console.error('Temporary profile cleanup:', e.message); }
  });
});
server.on('error', e => { console.error('Local server:', e.message); process.exitCode = 1; });
