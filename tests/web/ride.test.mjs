// The lord of the steppe rides out and is met by the whole army, sent by touch (PG-REQ-345).  node ride.test.mjs <url> <shots dir>
import { mkdtempSync, rmSync, mkdirSync, readFileSync } from 'node:fs'; import { tmpdir } from 'node:os'; import pp from './quiet_browser.mjs';
const [url, out] = process.argv.slice(2); mkdirSync(out, { recursive: true }); const old = JSON.parse(readFileSync(new URL('../saves/ride.json', import.meta.url), 'utf8')), prof = mkdtempSync(tmpdir() + '/pg-ride-'), W = 402, H = 874, errs = []; let fails = 0;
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
  for (let i = 0; i < 150 && !(s.said || '').includes('出城巡獵'); i++) { await wait(150); s = await st(); } ok('REQ-345-web-told', (s.said || '').includes('出城巡獵'), `${s.said} at ${s.clock}`); await wait(500); await p.screenshot({ path: out + '/ride_told.png' });
  const full = s.lord[2]; let least = full, orders = 0, shot = false;
  for (const end = Date.now() + 110000; Date.now() < end;) {
    s = await st(); if (s.screen !== 'REALM_PLAY') break; if (s.lord.length) least = Math.min(least, s.lord[2]); const a = s.horn, c = s.lord; if (!c.length) break;
    await p.touchscreen.touchStart(a[0] * W, a[1] * H); for (let i = 1; i <= 8; i++) { await p.touchscreen.touchMove((a[0] + (c[0] - a[0]) * i / 8) * W, (a[1] + (c[1] - a[1]) * i / 8) * H); await wait(30); } await p.touchscreen.touchEnd(); orders++; await wait(300); await p.touchscreen.tap(c[0] * W, c[1] * H);
    if (least < full * .8 && !shot) { shot = true; await p.screenshot({ path: out + '/ride_met.png' }); } await wait(3500);
  }
  ok('REQ-345-web-met-in-the-open', least < full * .8 || !s.lord?.length, `${Math.round(full)} -> ${Math.round(least)} after ${orders} orders, ${s.screen} ${s.out ?? ''} at ${s.clock}`); await wait(5000); await p.screenshot({ path: out + '/ride_end.png' }); console.log('note  ends on', (await st()).screen, Object.keys((await st()).buttons || {}).join());
} catch (e) { ok('ran', false, e.message); }
ok('no page errors', !errs.length, errs.slice(0, 3).join(' | ')); console.log('FAILED', fails); await b.close(); rmSync(prof, { recursive: true, force: true, maxRetries: 5 }); process.exit(+(fails > 0));
