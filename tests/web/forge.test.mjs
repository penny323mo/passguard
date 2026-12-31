// The forge of the strategy mode (PG-REQ-306), by touch, in a war that has already reached its last age.  node forge.test.mjs <url> <shots dir>
import { mkdtempSync, rmSync, mkdirSync, readFileSync } from 'node:fs'; import { tmpdir } from 'node:os'; import pp from './quiet_browser.mjs';
const [url, out] = process.argv.slice(2); mkdirSync(out, { recursive: true }); const old = JSON.parse(readFileSync(new URL('../saves/forge.json', import.meta.url), 'utf8')), prof = mkdtempSync(tmpdir() + '/pg-forge-'), W = 402, H = 874, errs = []; let fails = 0;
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
  await press('爭霸'); await press('繼續上一場'); await wait(1500); let s = await st(); ok('REQ-306-web-opens', s.screen === 'REALM_PLAY' && s.age === 3, s.screen + ' age ' + s.age); const food = s.stock[0];
  await p.touchscreen.tap(s.rise[0] * W, s.rise[1] * H); await wait(600); s = await st(); await p.screenshot({ path: out + '/forge_pick.png' }); ok('REQ-306-web-asks', s.choosing === true);
  await p.touchscreen.tap(.27 * W, .47 * H); await wait(700); s = await st(); ok('REQ-306-web-paid', !s.choosing && s.stock[0] < food - 150, `${food} -> ${s.stock[0]}`);
  for (let i = 0; i < 80 && !(s.forge || []).length; i++) { await wait(300); s = await st(); } await wait(250); await p.screenshot({ path: out + '/forge_done.png' }); ok('REQ-306-web-forged', s.forge?.[0] === 'blade', String(s.forge));
} catch (e) { ok('ran', false, e.message); }
ok('no page errors', !errs.length, errs.slice(0, 3).join(' | ')); console.log('FAILED', fails); await b.close(); rmSync(prof, { recursive: true, force: true, maxRetries: 5 }); process.exit(+(fails > 0));
