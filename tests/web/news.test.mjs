// A messenger comes and is answered, by touch (PG-REQ-321).  node news.test.mjs <url> <shots dir>
import { mkdtempSync, rmSync, mkdirSync } from 'node:fs'; import { tmpdir } from 'node:os'; import pp from './quiet_browser.mjs';
const [url, out] = process.argv.slice(2); mkdirSync(out, { recursive: true }); const prof = mkdtempSync(tmpdir() + '/pg-news-'), W = 402, H = 874, errs = []; let fails = 0;
const b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run'] }), p = await b.newPage();
p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && errs.push(m.text())); await p.setViewport({ width: W, height: H, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
const ok = (id, c, note = '') => { fails += !c; console.log((c ? 'PASS ' : 'FAIL ') + id + '  ' + note); }, wait = ms => new Promise(r => setTimeout(r, ms)), ready = () => p.waitForFunction('window.__ready===true', { timeout: 90000 });
const st = () => p.evaluate(() => window.PG.state ? JSON.parse(window.PG.state) : {}), press = async k => { const q = ((await st()).buttons || {})[k]; if (!q) return ok('button ' + k, false); await p.touchscreen.tap(q[0] * W, q[1] * H); await wait(900); };
try {
  await p.goto(url + '?probe=1&sw=0', { waitUntil: 'load' }); await ready(); await wait(900);
  await p.evaluate(async () => { // a test save in this throwaway browser: the first battles are won
    const body = JSON.stringify({ rev: 1, cloud_rev: 0, updated_at: 1, settings: {}, progress: { unlocked: [], best: {} }, wars: { V1: 7, V2: 7, V3: 7, V4: 7, V5: 7, F1: 7, F2: 7, F3: 7, F4: 7, F5: 7, S1: 7, S2: 7 }, realm_seen: true }), sum = [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(body)))].map(x => x.toString(16).padStart(2, '0')).join('');
    await new Promise((y, n) => { const q = indexedDB.open('passguard', 1); q.onupgradeneeded = () => q.result.createObjectStore('save'); q.onsuccess = () => { const t = q.result.transaction('save', 'readwrite'); t.objectStore('save').put(JSON.stringify({ schema: 1, sum, body }), 'main'); t.oncomplete = () => { q.result.close(); y(); }; t.onerror = n; }; });
  }); await p.reload({ waitUntil: 'load' }); await ready(); await wait(900);
  await press('爭霸'); if (process.env.CHAPTER) await press(process.env.CHAPTER); await press(process.env.WAR || '奪糧道'); await press('迎戰'); await wait(1500);
  let s = await st(); ok('REQ-321-web-battle', s.screen === 'REALM_PLAY', s.screen); for (let i = 0; i < 700 && !(s.news && s.news[0]) && s.screen === 'REALM_PLAY'; i++) { await wait(200); s = await st(); }
  ok('REQ-321-web-comes', !!s.news[0], `${s.news} at ${s.clock}`); await wait(500); await p.screenshot({ path: out + '/news_chip.png' }); const tap = async q => { await p.touchscreen.tap(q[0] * W, q[1] * H); await wait(700); };
  await tap(s.post); s = await st(); ok('REQ-321-web-opens', s.news[3] === true); await p.screenshot({ path: out + '/news_open.png' });
  const i = s.answers.findIndex(a => a[0] === ''), was = [...s.stock]; ok('REQ-321-web-can-answer', i >= 0, JSON.stringify(s.answers)); await tap(s.answers[i].slice(1)); s = await st(); ok('REQ-321-web-answered', s.news[4] === i && !s.news[3], `${s.news} ${was} -> ${s.stock}`); await p.screenshot({ path: out + '/news_done.png' });
} catch (e) { ok('ran', false, e.message); }
ok('no page errors', !errs.length, errs.slice(0, 3).join(' | ')); console.log('FAILED', fails); await b.close(); rmSync(prof, { recursive: true, force: true, maxRetries: 5 }); process.exit(+(fails > 0));
