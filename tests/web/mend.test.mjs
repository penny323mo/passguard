// Villagers dragged onto the keep mend it, and the decisive hour is told (PG-REQ-326, 327), by touch.  node mend.test.mjs <url> <shots dir>
import { mkdtempSync, rmSync, mkdirSync, readFileSync } from 'node:fs'; import { tmpdir } from 'node:os'; import pp from './quiet_browser.mjs';
const [url, out] = process.argv.slice(2); mkdirSync(out, { recursive: true }); const old = JSON.parse(readFileSync(new URL('../saves/mend.json', import.meta.url), 'utf8')), prof = mkdtempSync(tmpdir() + '/pg-mend-'), W = 402, H = 874, errs = []; let fails = 0;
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
  for (let i = 0, a = ''; i < 30; i++) { const b_ = JSON.stringify(s.home); if (i > 2 && a === b_) break; a = b_; await wait(250); s = await st(); } // the view has come to rest
  const was = s.walls[0], q = s.hands[0], h = s.home; await p.touchscreen.touchStart(q[0] * W, q[1] * H); for (let i = 1; i <= 8; i++) { await p.touchscreen.touchMove((q[0] + (h[0] - q[0]) * i / 8) * W, (q[1] + (h[1] - q[1]) * i / 8) * H); await wait(40); if (i === 8) await p.screenshot({ path: out + '/mend_drag.png' }); } await p.touchscreen.touchEnd(); await wait(400); s = await st();
  ok('REQ-327-web-ordered', s.mending === 3, `${s.mending} at work, said ${s.said}`); for (let i = 0; i < 60 && s.walls[0] < was + 40; i++) { await wait(200); s = await st(); } ok('REQ-327-web-mends', s.walls[0] >= was + 40, `${was} -> ${s.walls[0]}`); await p.screenshot({ path: out + '/mend_work.png' });
  for (let i = 0; i < 150 && !(s.walls[2] > 1); i++) { await wait(200); s = await st(); } ok('REQ-326-web-told', s.walls[2] > 1 && s.said.includes('決戰'), `${s.clock} ${s.said}`); await wait(300); await p.screenshot({ path: out + '/worn_told.png' });
} catch (e) { ok('ran', false, e.message); }
ok('no page errors', !errs.length, errs.slice(0, 3).join(' | ')); console.log('FAILED', fails); await b.close(); rmSync(prof, { recursive: true, force: true, maxRetries: 5 }); process.exit(+(fails > 0));
