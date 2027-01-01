// Plundered stores burn, clouds and wind pass over open country (PG-REQ-346): pictures, a few seconds apart, and the pace.  node pillage.test.mjs <url> <shots dir>
import { mkdtempSync, rmSync, mkdirSync, readFileSync } from 'node:fs'; import { tmpdir } from 'node:os'; import pp from './quiet_browser.mjs';
const [url, out] = process.argv.slice(2); mkdirSync(out, { recursive: true }); const old = JSON.parse(readFileSync(new URL('../saves/pillage.json', import.meta.url), 'utf8')), prof = mkdtempSync(tmpdir() + '/pg-pillage-'), W = 402, H = 874, errs = []; let fails = 0;
const b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run'] }), p = await b.newPage();
p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && errs.push(m.text())); await p.setViewport({ width: W, height: H, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
const ok = (id, c, note = '') => { fails += !c; console.log((c ? 'PASS ' : 'FAIL ') + id + '  ' + note); }, wait = ms => new Promise(r => setTimeout(r, ms)), ready = () => p.waitForFunction('window.__ready===true', { timeout: 90000 });
const st = () => p.evaluate(() => window.PG.state ? JSON.parse(window.PG.state) : {}), press = async k => { const q = ((await st()).buttons || {})[k]; if (!q) return ok('button ' + k, false); await p.touchscreen.tap(q[0] * W, q[1] * H); await wait(900); };
try {
  await p.goto(url + '?probe=1&sw=0', { waitUntil: 'load' }); await ready(); await wait(900);
  await p.evaluate(async war => {
const wars = { V1: 7, V2: 7, V3: 7 }, body = JSON.stringify({ rev: 1, cloud_rev: 0, updated_at: 1, settings: {}, progress: { unlocked: [], best: {} }, wars, realm_seen: true, realm: war }); const sum = [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(body)))].map(x => x.toString(16).padStart(2, '0')).join('');
    await new Promise((y, n) => { const q = indexedDB.open('passguard', 1); q.onupgradeneeded = () => q.result.createObjectStore('save'); q.onsuccess = () => { const t = q.result.transaction('save', 'readwrite'); t.objectStore('save').put(JSON.stringify({ schema: 1, sum, body }), 'main'); t.oncomplete = () => { q.result.close(); y(); }; t.onerror = n; }; });
  }, old.save); await p.reload({ waitUntil: 'load' }); await ready(); await wait(900);
  await press('爭霸'); await press('繼續上一場'); let s = await st(); for (let i = 0; i < 40 && s.screen !== 'REALM_PLAY'; i++) { await wait(200); s = await st(); }
  await wait(900); s = await st(); const far = [...s.prey].sort((x, y) => y[2] - x[2])[0], was = s.looted[0]; await p.touchscreen.tap(far[0] * W, far[1] * H); await wait(3000); await p.screenshot({ path: out + '/pillage_1.png' });
  const fps = await p.evaluate(() => new Promise(y => { let n = 0; const t0 = performance.now(), f = () => { n++; performance.now() - t0 < 4000 ? requestAnimationFrame(f) : y(n / (performance.now() - t0) * 1000); }; f(); }));
  await wait(5000); await p.screenshot({ path: out + '/pillage_2.png' }); s = await st(); ok('REQ-346-web-still-plundering', s.looted[0] > was + 10, `${was | 0} -> ${s.looted[0] | 0}, ${fps.toFixed(0)} frames a second on this Mac`);
  await p.touchscreen.tap(s.on_map.at(-1)[0] * W, s.on_map.at(-1)[1] * H); await wait(1500); await p.screenshot({ path: out + '/pillage_home.png' });
} catch (e) { ok('ran', false, e.message); }
ok('no page errors', !errs.length, errs.slice(0, 3).join(' | ')); console.log('FAILED', fails); await b.close(); rmSync(prof, { recursive: true, force: true, maxRetries: 5 }); process.exit(+(fails > 0));
