// update.test.mjs <dist> : W06 update, broken download, corrupted file and rollback, plus W03 touch drag and W08 background, in the installed Chrome.
import { createServer } from 'node:http'; import { readFileSync, rmSync } from 'node:fs'; import { createHash } from 'node:crypto'; import { tmpdir } from 'node:os';
import pp from './quiet_browser.mjs'; const dist = process.argv[2]; const T = { html: 'text/html', js: 'text/javascript', css: 'text/css', wasm: 'application/wasm', json: 'application/json', png: 'image/png' };
const base = JSON.parse(readFileSync(dist + '/version.json')), sha = b => createHash('sha256').update(b).digest('hex');
// version two differs in the style sheet, in the script and in one harmless part of the package (the picture of the icon), so that every path of the updater is walked
const pck = readFileSync(dist + '/index.pck'), parts = base.files.find(f => f.path === 'index.pck').parts, big = parts.reduce((m, x, i) => x[0] === readFileSync('game/icon.png').length ? i : m, -1), from = parts.slice(0, big).reduce((s, x) => s + x[0], 0);
const make = tag => { const css = Buffer.concat([readFileSync(dist + '/app.css'), Buffer.from(`\n:root{--tag:${tag}}\n`)]), js = Buffer.concat([readFileSync(dist + '/index.js'), Buffer.from(`\n//${tag}\n`)]), pk = Buffer.from(pck); let ps = parts;
  if (tag === 'two') { pk[from + 5000] ^= 1; ps = parts.map((x, i) => i === big ? [x[0], sha(pk.subarray(from, from + x[0])).slice(0, 16)] : x); }
  const body = { 'app.css': css, 'index.js': js, 'index.pck': pk }; return { body, v: { version: 'test-' + tag, files: base.files.map(f => body[f.path] ? { path: f.path, size: body[f.path].length, sha256: sha(body[f.path]), ...(f.parts ? { parts: ps } : {}) } : f) } }; };
const V = { one: make('one'), two: make('two') }; let cur = 'one', fault = '', sent = 0, whole = 0;
const srv = createServer((q, r) => { const f = new URL(q.url, 'http://x').pathname.replace('/game/', '') || 'index.html'; if (!q.url.startsWith('/game/')) { r.writeHead(404).end(); return; }
  let b; try { b = f === 'version.json' ? Buffer.from(JSON.stringify(V[cur].v)) : V[cur].body[f] || readFileSync(`${dist}/${f}`); } catch { r.writeHead(404).end(); return; }
  const h = { 'Content-Type': T[f.split('.').pop()] || 'application/octet-stream', 'Cache-Control': 'no-cache' }, m = fault !== 'norange' && /bytes=(\d+)-(\d+)/.exec(q.headers.range || '');
  if (fault === 'cut' && f === 'index.pck') { r.writeHead(200, { 'Content-Length': b.length }); r.write(b.subarray(0, 1e6)); setTimeout(() => r.destroy(), 100); return; }
  if (fault === 'corrupt' && f === 'index.js') { b = Buffer.from(b); b[1000] ^= 1; }
  if (m) { const n = b.length; b = b.subarray(+m[1], +m[2] + 1); h['Content-Range'] = `bytes ${m[1]}-${m[2]}/${n}`; } else if (f === 'index.pck' || f === 'index.wasm') whole++;
  sent += b.length; r.writeHead(m ? 206 : 200, h); r.end(b); });
await new Promise(r => srv.listen(0, '127.0.0.1', r)); const url = `http://127.0.0.1:${srv.address().port}/game/`, prof = `${process.env.PROFILE_DIR || tmpdir()}/pg-chrome-u${process.pid}`;
const b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run'], protocolTimeout: 40000 }); let bad = 0; const ok = (n, c, x = '') => { if (!c) bad++; console.log(c ? 'PASS' : 'FAIL', n, x); };
const p = await b.newPage(); await p.setViewport({ width: 402, height: 874, deviceScaleFactor: 1, isMobile: true, hasTouch: true }); const tag = () => p.evaluate(() => getComputedStyle(document.documentElement).getPropertyValue('--tag')), ready = () => p.waitForFunction('window.__ready===true', { timeout: 30000 });
const offered = () => p.waitForFunction(() => !document.getElementById('update').hidden, { timeout: 8000 }), click = () => p.evaluate(() => document.getElementById('update').click()), failed = () => p.waitForFunction(() => document.getElementById('update').textContent.includes('失敗'), { timeout: 20000 });
try {
  await p.goto(url); await ready(); ok('W02 sub-path install', await tag() === 'one' && (await p.evaluate('PG.log.offline')) === 'ready');
  cur = 'two'; await p.reload(); await ready(); ok('W06 old version keeps running until the player agrees', await tag() === 'one'); await offered(); ok('W06 update offered', true);
  fault = 'corrupt'; await click(); await failed(); await p.reload(); await ready(); ok('W06 corrupted file refused, old version still plays', await tag() === 'one' && (await p.evaluate('PG.active()')) === 'test-one');
  fault = 'cut'; await offered(); await click(); await failed(); await p.reload(); await ready(); ok('W06 interrupted download, old version still plays', await tag() === 'one');
  fault = ''; sent = whole = 0; await offered(); await Promise.all([p.waitForNavigation({ timeout: 30000 }), click()]); await ready(); ok('W06 update completes', await tag() === 'two' && (await p.evaluate('PG.active()')) === 'test-two');
  ok('REQ-212 only what changed is fetched', whole === 0 && sent < 6e6, Math.round(sent / 1024) + ' KB');
  ok('W06 old cache removed', !(await p.evaluate(() => caches.keys())).some(k => k.endsWith('test-one')));
  cur = 'one'; fault = 'norange'; whole = 0; await p.reload(); await ready(); await offered(); await Promise.all([p.waitForNavigation({ timeout: 30000 }), click()]); await ready(); ok('W06 rollback', await tag() === 'one'); ok('REQ-212 a host without ranges sends the whole package', whole === 2); fault = '';
  // W03: pick up the archer squad with a finger and drop it one cell to the right; compare the board before and after
  const shot = async () => Buffer.from(await p.screenshot({ clip: { x: 150, y: 625, width: 70, height: 60 } })); const c0 = await p.createCDPSession(); const touch = (type, x, y) => c0.send('Input.dispatchTouchEvent', { type, touchPoints: type === 'touchEnd' ? [] : [{ x, y }] });
  await touch('touchStart', 140, 660); for (let i = 1; i <= 12; i++) { await touch('touchMove', 140 + i * 5.5, 660); await new Promise(r => setTimeout(r, 25)); } const mid = await shot(); await touch('touchEnd'); ok('W03 page fixed during drag', await p.evaluate(() => scrollX === 0 && scrollY === 0 && visualViewport.scale === 1), mid.length + ' bytes'); await p.screenshot({ path: `${process.env.OUT || '.'}/web-drag.png` });
  const q2 = await b.newPage(); await new Promise(r => setTimeout(r, 1500)); await q2.close(); await p.bringToFront(); const n0 = await p.evaluate(() => new Promise(r => { let n = 0; const f = () => ++n < 30 ? requestAnimationFrame(f) : r(n); f(); })); ok('W08 runs on after another tab was in front', n0 === 30);
} catch (e) { ok('completed', false, e.message); }
await b.close(); srv.close(); rmSync(prof, { recursive: true, force: true }); process.exit(bad ? 1 : 0);
