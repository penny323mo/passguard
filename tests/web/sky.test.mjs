// The sky turns over a field on fire (PG-REQ-311): rain, fog, gale.  node sky.test.mjs <url> <shots dir>
import { mkdtempSync, rmSync, mkdirSync, readFileSync } from 'node:fs'; import { tmpdir } from 'node:os'; import pp from './quiet_browser.mjs';
const [url, out] = process.argv.slice(2); mkdirSync(out, { recursive: true }); const old = JSON.parse(readFileSync(new URL('../saves/sky.json', import.meta.url), 'utf8')), prof = mkdtempSync(tmpdir() + '/pg-sky-'), W = 402, H = 874, errs = []; let fails = 0;
const b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run'] }), p = await b.newPage();
p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && errs.push(m.text())); await p.setViewport({ width: W, height: H, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
const ok = (id, c, note = '') => { fails += !c; console.log((c ? 'PASS ' : 'FAIL ') + id + '  ' + note); }, wait = ms => new Promise(r => setTimeout(r, ms)), ready = () => p.waitForFunction('window.__ready===true', { timeout: 90000 });
const st = () => p.evaluate(() => window.PG.state ? JSON.parse(window.PG.state) : {}), press = async k => { const q = ((await st()).buttons || {})[k]; if (!q) return ok('button ' + k, false); await p.touchscreen.tap(q[0] * W, q[1] * H); await wait(900); };
try {
  for (const k of ['rain', 'fog', 'gale']) {
  await p.goto(url + '?probe=1&sw=0', { waitUntil: 'load' }); await ready(); await wait(900);
  await p.evaluate(async war => {
const wars = { V1: 7, V2: 7, V3: 7, L4: 7 }, body = JSON.stringify({ rev: 1, cloud_rev: 0, updated_at: 1, settings: {}, progress: { unlocked: [], best: {} }, wars, realm_seen: true, realm: war }); const sum = [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(body)))].map(x => x.toString(16).padStart(2, '0')).join('');
    await new Promise((y, n) => { const q = indexedDB.open('passguard', 1); q.onupgradeneeded = () => q.result.createObjectStore('save'); q.onsuccess = () => { const t = q.result.transaction('save', 'readwrite'); t.objectStore('save').put(JSON.stringify({ schema: 1, sum, body }), 'main'); t.oncomplete = () => { q.result.close(); y(); }; t.onerror = n; }; });
  }, old[k]); await p.reload({ waitUntil: 'load' }); await ready(); await wait(900);
  await press('爭霸'); await press('繼續上一場'); let s = await st(); const lit = s.alight; await wait(300); await p.screenshot({ path: `${out}/sky_${k}_0.png` }); ok(`REQ-311-web-${k}-is-told`, s.sky[1] === k, JSON.stringify(s.sky));
  for (let i = 0; i < 40 && (s = await st()).sky[0] !== k; i++) await wait(200); s = await st(); ok(`REQ-311-web-${k}-comes`, s.sky[0] === k, JSON.stringify(s.sky)); if (k === 'rain') ok('REQ-311-web-fire-is-out', lit > 0 && s.alight === 0, `${lit} -> ${s.alight}`);
  const f = await p.evaluate(() => new Promise(y => { const l = []; let a = performance.now(); const g = n => { l.push(n - a); a = n; l.length < 260 ? requestAnimationFrame(g) : y(l.slice(2).sort((x, z) => x - z)); }; requestAnimationFrame(g); })); console.log(`FRAMES ${k}: median ${f[f.length >> 1].toFixed(1)} P99 ${f[Math.floor(f.length * .99)].toFixed(1)} ms (Mac)`);
  await p.screenshot({ path: `${out}/sky_${k}_1.png` }); s = await st(); ok(`REQ-311-web-${k}-is-seen`, s.sky[3] === k, s.sky[3]); }
} catch (e) { ok('ran', false, e.message); }
ok('no page errors', !errs.length, errs.slice(0, 3).join(' | ')); console.log('FAILED', fails); await b.close(); rmSync(prof, { recursive: true, force: true, maxRetries: 5 }); process.exit(+(fails > 0));
