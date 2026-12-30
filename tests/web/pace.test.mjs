// How long a frame takes with and without the river: the work itself, not the wait for the screen.  node pace.test.mjs <url> <shots dir>
import { mkdtempSync, rmSync, mkdirSync } from 'node:fs'; import { tmpdir } from 'node:os'; import pp from './quiet_browser.mjs';
const [url, out] = process.argv.slice(2); mkdirSync(out, { recursive: true }); const prof = mkdtempSync(tmpdir() + '/pg-trek-');
const b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run'] });
const p = await b.newPage(), errs = [], W = 402, H = 874; let fails = 0, shots = 0; p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && errs.push(m.text()));
await p.setViewport({ width: W, height: H, deviceScaleFactor: 3, isMobile: true, hasTouch: true });
await p.evaluateOnNewDocument(() => { // the time from the start of a frame until the graphics card has truly finished it
  window.__work = []; const G = HTMLCanvasElement.prototype.getContext; let gl; HTMLCanvasElement.prototype.getContext = function (k, ...a) { const c = G.call(this, k, ...a); if (k === 'webgl2' && c) gl = c; return c; };
  const R = window.requestAnimationFrame.bind(window), px = new Uint8Array(4); window.requestAnimationFrame = f => R(t => { const z = performance.now(); f(t); if (gl && window.__weigh) { const b = gl.getParameter(gl.READ_FRAMEBUFFER_BINDING); gl.bindFramebuffer(gl.READ_FRAMEBUFFER, null); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px); gl.bindFramebuffer(gl.READ_FRAMEBUFFER, b); const d = performance.now() - z; if (d > 0.5) window.__work.push(d); } });
});
const ok = (id, c, note = '') => { fails += !c; console.log((c ? 'PASS ' : 'FAIL ') + id + (note ? '  ' + note : '')); }, wait = ms => new Promise(r => setTimeout(r, ms));
const st = () => p.evaluate(() => window.PG.state ? JSON.parse(window.PG.state) : {}), until = async (f, ms = 15000) => { for (let t = 0; t < ms; t += 150) { const s = await st(); if (f(s)) return s; await wait(150); } return st(); };
const tap = async q => { await p.touchscreen.touchStart(q[0] * W, q[1] * H); await wait(60); await p.touchscreen.touchEnd(); await wait(400); }, shot = t => p.screenshot({ path: `${out}/trek_${t}.png` });
const press = async k => { const q = ((await st()).buttons || {})[k]; if (!q) return ok('button ' + k, false); await tap(q); };
try {
  await p.goto(url + '?probe=1&sw=0', { waitUntil: 'load' }); await p.waitForFunction('window.__ready===true', { timeout: 90000 }); await wait(900);
  await p.evaluate(async () => { // a test save in this throwaway browser: the chapters before it are won
    const tales = {}; for (const l of 'HXY') for (let i = 1; i < 5; i++) tales[l + i] = 7; const body = JSON.stringify({ rev: 1, cloud_rev: 0, updated_at: 1, settings: {}, progress: { unlocked: [], best: {} }, tales });
    const sum = [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(body)))].map(x => x.toString(16).padStart(2, '0')).join('');
    await new Promise((y, n) => { const r = indexedDB.open('passguard', 1); r.onupgradeneeded = () => r.result.createObjectStore('save'); r.onsuccess = () => { const t = r.result.transaction('save', 'readwrite'); t.objectStore('save').put(JSON.stringify({ schema: 1, sum, body }), 'main'); t.oncomplete = () => { r.result.close(); y(); }; t.onerror = n; }; });
  });
  await p.reload({ waitUntil: 'load' }); await p.waitForFunction('window.__ready===true', { timeout: 90000 }); await wait(900); for (const [n, w] of [[1, '守夜人'], [2, '放火的人'], [3, '守夜人'], [4, '放火的人']]) {
    if (n > 1) { await p.reload({ waitUntil: 'load' }); await p.waitForFunction('window.__ready===true', { timeout: 90000 }); await wait(900); }
    await press('將星傳'); const B = (await st()).buttons || {}; const tab = Object.keys(B).find(k => k === '守關人'); if (tab) await press(tab); await press(w); await press('迎戰'); await until(q => q.screen === 'REALM_PLAY'); for (let i = 0; i < 9 && (await st()).talk; i++) await tap([.4, .4]);
    for (let i = 0; i < 9; i++) { const s = await st(); await tap([Math.min(.9, s.hero[0] + .12), Math.max(.25, s.hero[1] - .2)]); await wait(900); } await shot(w + n);
    await p.evaluate(() => { window.__work = []; window.__weigh = true; }); await wait(8000); const f = await p.evaluate(() => { window.__weigh = false; return window.__work; });
    f.sort((a, c) => a - c); console.log(`${w}: ${f.length} frames, work median ${f[f.length >> 1].toFixed(2)} ms, P95 ${f[Math.floor(f.length * .95)].toFixed(2)} ms`);
  }
} catch (e) { ok('ran', false, e.message); }
ok('no page errors', errs.length === 0, errs.slice(0, 3).join(' | ')); console.log('FAILED', fails); await b.close(); rmSync(prof, { recursive: true, force: true, maxRetries: 5 }); process.exit(+(fails > 0));
