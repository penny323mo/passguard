// A won war fought again under its harder rule (PG-REQ-309), by touch: page, war, pause, reload, resume.  node steel.test.mjs <url> <shots dir>
import { mkdtempSync, rmSync, mkdirSync, readFileSync } from 'node:fs'; import { tmpdir } from 'node:os'; import pp from './quiet_browser.mjs';
const [url, out] = process.argv.slice(2); mkdirSync(out, { recursive: true }); const old = JSON.parse(readFileSync(new URL('../saves/flank.json', import.meta.url), 'utf8')), prof = mkdtempSync(tmpdir() + '/pg-steel-'), W = 402, H = 874, errs = []; let fails = 0;
const b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run'] }), p = await b.newPage();
p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && errs.push(m.text())); await p.setViewport({ width: W, height: H, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
const ok = (id, c, note = '') => { fails += !c; console.log((c ? 'PASS ' : 'FAIL ') + id + '  ' + note); }, wait = ms => new Promise(r => setTimeout(r, ms)), ready = () => p.waitForFunction('window.__ready===true', { timeout: 90000 });
const st = () => p.evaluate(() => window.PG.state ? JSON.parse(window.PG.state) : {}), press = async k => { const q = ((await st()).buttons || {})[k]; if (!q) return ok('button ' + k, false); await p.touchscreen.tap(q[0] * W, q[1] * H); await wait(900); };
try {
  await p.goto(url + '?probe=1&sw=0', { waitUntil: 'load' }); await ready(); await wait(900);
  await p.evaluate(async war => {
const wars = { V1: 7, V2: 7, V3: 7 }, body = JSON.stringify({ rev: 1, cloud_rev: 0, updated_at: 1, settings: {}, progress: { unlocked: [], best: {} }, wars, realm_seen: true, steel: { V2: 1 } }); const sum = [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(body)))].map(x => x.toString(16).padStart(2, '0')).join('');
    await new Promise((y, n) => { const q = indexedDB.open('passguard', 1); q.onupgradeneeded = () => q.result.createObjectStore('save'); q.onsuccess = () => { const t = q.result.transaction('save', 'readwrite'); t.objectStore('save').put(JSON.stringify({ schema: 1, sum, body }), 'main'); t.oncomplete = () => { q.result.close(); y(); }; t.onerror = n; }; });
  }, old.save); await p.reload({ waitUntil: 'load' }); await ready(); await wait(900);
  await press('爭霸'); let s = await st(); if ((s.buttons || {})['第一章']) await press('第一章'); await p.screenshot({ path: out + '/steel_map.png' }); s = await st(); console.log(Object.keys(s.buttons || {}).join(' ')); await press('V1'); await p.screenshot({ path: out + '/steel_page.png' });
  await press('鐵血戰'); await wait(1500); s = await st(); ok('REQ-309-web-starts', s.screen === 'REALM_PLAY' && s.steel === true, `${s.screen} steel ${s.steel}`); await wait(1500);
  await p.touchscreen.tap(s.pause[0] * W, s.pause[1] * H); await wait(700); await p.screenshot({ path: out + '/steel_pause.png' }); await p.reload({ waitUntil: 'load' }); await ready(); await wait(900); await press('爭霸'); await press('繼續上一場'); await wait(1200); s = await st(); ok('REQ-309-web-resumes', s.screen === 'REALM_PLAY' && s.steel === true, `${s.screen} steel ${s.steel}`);
} catch (e) { ok('ran', false, e.message); }
ok('no page errors', !errs.length, errs.slice(0, 3).join(' | ')); console.log('FAILED', fails); await b.close(); rmSync(prof, { recursive: true, force: true, maxRetries: 5 }); process.exit(+(fails > 0));
