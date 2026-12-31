// The banner chapter by touch: take theirs, bring it home (PG-REQ-320).  node flag.test.mjs <url> <shots dir> [battle name]
import { mkdtempSync, rmSync, mkdirSync } from 'node:fs'; import { tmpdir } from 'node:os'; import pp from './quiet_browser.mjs';
const [url, out, side = '營門舊旗'] = process.argv.slice(2); mkdirSync(out, { recursive: true }); const prof = mkdtempSync(tmpdir() + '/pg-flag-'), W = 402, H = 874, errs = []; let fails = 0; const WAR = { 鎖江: ['重掛鐵鎖', '鐵鎖橫江'], 三將星: ['一條江', '背靠背'] };
const b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run'] });
const p = await b.newPage(); p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && errs.push(m.text())); await p.setViewport({ width: W, height: H, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
p.on('error', e => console.log('PAGE CRASHED', e.message)); b.on('disconnected', () => console.log('BROWSER GONE', new Date().toISOString())); // says which of the two it was when a run breaks off
const ok = (id, c, note = '') => { fails += !c; console.log((c ? 'PASS ' : 'FAIL ') + id + '  ' + note); }, wait = ms => new Promise(r => setTimeout(r, ms));
const st = () => p.evaluate(() => window.PG.state ? JSON.parse(window.PG.state) : {}), shot = t => p.screenshot({ path: `${out}/flag_${t}.png` });
const tap = async (q, ms = 60) => { await p.touchscreen.touchStart(q[0] * W, q[1] * H); await wait(ms); await p.touchscreen.touchEnd(); await wait(120); };
const press = async k => { for (let i = 0; i < 40; i++) { const q = ((await st()).buttons || {})[k]; if (q) return tap(q); await wait(150); } ok('button ' + k, false); };
try {
  await p.goto(url + '?probe=1', { waitUntil: 'load' }); await p.waitForFunction('window.__ready===true', { timeout: 90000 }); await wait(900);
  await p.evaluate(async () => { // a test save in this throwaway browser: every battle before the chapter is won
    const tales = Object.fromEntries('HXYZPCN'.split('').flatMap(c => [1, 2, 3, 4].map(i => [c + i, 7]))), body = JSON.stringify({ rev: 1, cloud_rev: 0, updated_at: 1, settings: {}, progress: { unlocked: [], best: {} }, tales }), sum = [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(body)))].map(x => x.toString(16).padStart(2, '0')).join('');
    await new Promise((y, n) => { const q = indexedDB.open('passguard', 1); q.onupgradeneeded = () => q.result.createObjectStore('save'); q.onsuccess = () => { const t = q.result.transaction('save', 'readwrite'); t.objectStore('save').put(JSON.stringify({ schema: 1, sum, body }), 'main'); t.oncomplete = () => { q.result.close(); y(); }; t.onerror = n; }; });
  }); await p.reload({ waitUntil: 'load' }); await p.waitForFunction('window.__ready===true', { timeout: 90000 }); await wait(900);
  await press('將星傳'); await wait(500); await press('奪旗'); await wait(500); await shot('map'); await press(side); await wait(500); await press('迎戰'); await wait(2500);
  for (let i = 0; i < 8 && (await st()).talk; i++) await tap([.4, .4]);
  let s = await st(); ok('REQ-320-web-two-banners', s.staves.length === 2 && s.staves.every(z => z[3] === 1), JSON.stringify(s.staves));
  const t0 = Date.now(); let had = false, home = 0, last = 0; const at = {};
  while (Date.now() - t0 < +(process.env.SECS || 400) * 1000) {
    s = await st(); if (s.screen !== 'REALM_PLAY') break;
    if (s.perks.length) { await tap(s.perks[0]); continue; }
    if (!s.up) { await wait(400); continue; }
    if (s.staves[1][0] > .1 && s.staves[1][0] < .9 && s.staves[1][1] > .2 && s.staves[1][1] < .75 && !s.has_it && !at.see) { at.see = 1; await shot('stands'); }
    if (s.has_it && !had) { await wait(1500); await shot('borne'); } had = had || s.has_it; if (s.brought > home) { home = s.brought; if (home === 1) await shot('home'); }
    if (!s.staves[0][3] && !at.gone) { at.gone = 1; await shot('stolen'); }
    const i = s.skills.findIndex(k => k[0] === ''); if (i >= 0 && s.clock > 12) await tap(s.skills[i].slice(1));
    const to = s.has_it || s.hp < .35 ? s.gate : !s.staves[0][3] ? s.staves[0] : s.staves[1], v = [to[0] - s.hero[0], to[1] - s.hero[1]], k = Math.min(1, .38 / Math.max(1e-6, Math.abs(v[0])), (v[1] < 0 ? s.hero[1] - .2 : .8 - s.hero[1]) / Math.max(1e-6, Math.abs(v[1])));
    await tap([s.hero[0] + v[0] * k, s.hero[1] + v[1] * k], 60); await wait(500);
    if (s.clock - last > 30) { last = s.clock; console.log(`${s.clock.toFixed(0)} s: level ${s.level} hp ${(s.hp * 100).toFixed(0)}% brought ${s.brought} stolen ${s.stolen} fallen ${s.fallen}`); }
  }
  s = await st(); ok('REQ-320-web-taken', had); ok('REQ-320-web-brought-home', home > 0, `${s.brought}`); ok('REQ-320-web-ended', s.screen === 'REALM_OVER', s.screen); await wait(4500); await shot('result');
} catch (e) { ok('ran', false, e.message); }
ok('no page errors', errs.length === 0, errs.slice(0, 3).join(' | ')); console.log('FAILED', fails); await b.close(); rmSync(prof, { recursive: true, force: true, maxRetries: 5 }); process.exit(+(fails > 0));
