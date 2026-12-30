// The road of beacons by touch alone: from the title to the first battle, its end, and back to the road; in a silent Chrome.  node trek.test.mjs <url> <shots dir>
import { mkdtempSync, rmSync, mkdirSync } from 'node:fs'; import { tmpdir } from 'node:os'; import pp from './quiet_browser.mjs';
const [url, out] = process.argv.slice(2); mkdirSync(out, { recursive: true }); const prof = mkdtempSync(tmpdir() + '/pg-trek-');
const b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run'] });
const p = await b.newPage(), errs = [], W = 402, H = 874; let fails = 0, shots = 0; p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && errs.push(m.text()));
await p.setViewport({ width: W, height: H, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
const ok = (id, c, note = '') => { fails += !c; console.log((c ? 'PASS ' : 'FAIL ') + id + (note ? '  ' + note : '')); }, wait = ms => new Promise(r => setTimeout(r, ms));
const st = () => p.evaluate(() => window.PG.state ? JSON.parse(window.PG.state) : {}), until = async (f, ms = 15000) => { for (let t = 0; t < ms; t += 150) { const s = await st(); if (f(s)) return s; await wait(150); } return st(); };
const tap = async q => { await p.touchscreen.touchStart(q[0] * W, q[1] * H); await wait(60); await p.touchscreen.touchEnd(); await wait(400); }, shot = t => p.screenshot({ path: `${out}/trek_${t}.png` });
const press = async k => { const q = ((await st()).buttons || {})[k]; if (!q) return ok('button ' + k, false); await tap(q); };
try {
  await p.goto(url + '?probe=1&sw=0', { waitUntil: 'load' }); await p.waitForFunction('window.__ready===true', { timeout: 90000 }); await wait(900);
  await p.evaluate(async () => { // a test save in this throwaway browser: the chapters before it are won
    const tales = {}; for (const l of 'HXY') for (let i = 1; i < 5; i++) tales[l + i] = 7; tales.C1 = 7; const body = JSON.stringify({ rev: 1, cloud_rev: 0, updated_at: 1, settings: {}, progress: { unlocked: [], best: {} }, tales });
    const sum = [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(body)))].map(x => x.toString(16).padStart(2, '0')).join('');
    await new Promise((y, n) => { const r = indexedDB.open('passguard', 1); r.onupgradeneeded = () => r.result.createObjectStore('save'); r.onsuccess = () => { const t = r.result.transaction('save', 'readwrite'); t.objectStore('save').put(JSON.stringify({ schema: 1, sum, body }), 'main'); t.oncomplete = () => { r.result.close(); y(); }; t.onerror = n; }; });
  });
  await p.reload({ waitUntil: 'load' }); await p.waitForFunction('window.__ready===true', { timeout: 90000 }); await wait(900); await press('將星傳'); await press('烽火路'); await press('踏上烽火路'); await shot('page');
  const bad = []; for (const [w, h] of [[669, 869], [951, 587], [466, 678], [678, 466]]) { await p.setViewport({ width: w, height: h, deviceScaleFactor: 1, isMobile: true, hasTouch: true }); await wait(1200); const q = await st(); if (q.cut.length || !q.buttons['請顧滄代戰']) bad.push(`${w}x${h}: ${q.cut} ${Object.keys(q.buttons)}`); await shot(`duo_${w}x${h}`); }
  ok('REQ-294-web-fits-the-foldable', !bad.length, bad.join(' | ')); await p.setViewport({ width: W, height: H, deviceScaleFactor: 2, isMobile: true, hasTouch: true }); await wait(1200);
  await press('請顧滄代戰'); await shot('guest'); ok('REQ-294-web-called', !!(await st()).buttons['還是由霍川上陣'], Object.keys((await st()).buttons).join(' ')); await press('迎戰');
  let s = await until(q => q.screen === 'REALM_PLAY'); ok('REQ-284-web-first-beacon', s.screen === 'REALM_PLAY' && s.talk > 0, `${s.screen} lines ${s.talk}`); for (let i = 0; i < 9 && (await st()).talk; i++) await tap([.4, .4]);
  for (const t0 = Date.now(); Date.now() - t0 < 200000;) { // he walks from ring to ring that is not ours, until the battle is decided or day breaks
    s = await st(); if (s.screen !== 'REALM_PLAY') break; if (s.perks.length) { await tap(s.perks[0]); continue; } if (!s.up) { await wait(400); continue; }
    const k = s.skills.findIndex(v => v[0] === ''); if (k >= 0) await tap(s.skills[k].slice(1)); await tap([Math.min(.9, s.hero[0] + .12), Math.max(.22, s.hero[1] - .2)]); if (s.clock > 20 && !shots++) await shot('play');
  }
  s = await until(q => q.screen === 'REALM_OVER', 20000); ok('REQ-284-web-decided', s.screen === 'REALM_OVER', s.screen); await wait(5000); await shot('over'); await press('回烽火路'); await shot('after'); s = await st(); ok('REQ-284-web-goes-on', Object.keys(s.buttons || {}).length > 0, Object.keys(s.buttons || {}).join(' '));
} catch (e) { ok('ran', false, e.message); }
ok('no page errors', errs.length === 0, errs.slice(0, 3).join(' | ')); console.log('FAILED', fails); await b.close(); rmSync(prof, { recursive: true, force: true, maxRetries: 5 }); process.exit(+(fails > 0));
