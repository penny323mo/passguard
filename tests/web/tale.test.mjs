// The first chapter of the hero story by touch alone, from the title to the page that says who won, in a silent Chrome.  node tale.test.mjs <url> <shots dir> [鎖江 or 三將星: the first battle of that chapter instead]
import { mkdtempSync, rmSync, mkdirSync } from 'node:fs'; import { tmpdir } from 'node:os'; import pp from './quiet_browser.mjs';
const [url, out, side = ''] = process.argv.slice(2); mkdirSync(out, { recursive: true }); const prof = mkdtempSync(tmpdir() + '/pg-tale-'), W = 402, H = 874, errs = []; let fails = 0; const WAR = { 鎖江: ['重掛鐵鎖', '鐵鎖橫江'], 三將星: ['一條江', '背靠背'] };
const b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run'] });
const p = await b.newPage(); p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && errs.push(m.text())); await p.setViewport({ width: W, height: H, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
p.on('error', e => console.log('PAGE CRASHED', e.message)); b.on('disconnected', () => console.log('BROWSER GONE', new Date().toISOString())); // says which of the two it was when a run breaks off
const ok = (id, c, note = '') => { fails += !c; console.log((c ? 'PASS ' : 'FAIL ') + id + '  ' + note); }, wait = ms => new Promise(r => setTimeout(r, ms));
const st = () => p.evaluate(() => window.PG.state ? JSON.parse(window.PG.state) : {}), shot = t => p.screenshot({ path: `${out}/tale_${t}.png` });
const tap = async (q, ms = 60) => { await p.touchscreen.touchStart(q[0] * W, q[1] * H); await wait(ms); await p.touchscreen.touchEnd(); await wait(120); };
const press = async k => { for (let i = 0; i < 40; i++) { const q = ((await st()).buttons || {})[k]; if (q) return tap(q); await wait(150); } ok('button ' + k, false); };
try {
  await p.goto(url + '?probe=1', { waitUntil: 'load' }); await p.waitForFunction('window.__ready===true', { timeout: 90000 }); await wait(900);
  if (side) { // a test save in this throwaway browser: the first chapter is won
    await p.evaluate(async k => {
      const tales = Object.fromEntries((k === '三將星' ? 'HXYC' : 'H').split('').flatMap(c => [1, 2, 3, 4].map(i => [c + i, 7]))), body = JSON.stringify({ rev: 1, cloud_rev: 0, updated_at: 1, settings: {}, progress: { unlocked: [], best: {} }, tales }); const sum = [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(body)))].map(x => x.toString(16).padStart(2, '0')).join('');
      await new Promise((y, n) => { const q = indexedDB.open('passguard', 1); q.onupgradeneeded = () => q.result.createObjectStore('save'); q.onsuccess = () => { const t = q.result.transaction('save', 'readwrite'); t.objectStore('save').put(JSON.stringify({ schema: 1, sum, body }), 'main'); t.oncomplete = () => { q.result.close(); y(); }; t.onerror = n; }; });
    }, side); await p.reload({ waitUntil: 'load' }); await p.waitForFunction('window.__ready===true', { timeout: 90000 }); await wait(900);
  }
  await shot('title'); await press('將星傳'); await wait(500); if (side) { await press(side); await wait(500); } await shot('map'); await press(side ? WAR[side][0] : '守夜人'); await wait(500); await shot('page'); await press('迎戰'); await wait(2500);
  let s = await st(); ok('REQ-249-web-talk-first', s.talk > 0 && s.clock === 0, `lines ${s.talk}`); await shot('talk'); for (let i = 0; i < 8 && (await st()).talk; i++) await tap([.4, .4]);
  s = await st(); ok('REQ-257-web-starts-with-silver', s.silver >= 120, `silver ${s.silver}`); await tap(s.purse); const c0 = (await st()).clock; await wait(700); s = await st(); ok('REQ-259-web-page-halts', s.shop && s.clock === c0); await shot('shop'); await tap(s.wares[0]); await tap(s.shut); s = await st(); ok('REQ-259-web-bought', s.gear.blade === 1 && !s.shop, JSON.stringify(s.gear));
  if (s.mates && s.mates.length) { await tap(s.gather); s = await st(); ok('REQ-297-web-they-follow', s.close === true); }
  const t0 = Date.now(); const seen = new Set(); let casts = 0, talents = 0, top = 1, last = 0, away = 0;
  while (Date.now() - t0 < +(process.env.SECS || 420) * 1000) {
    s = await st(); if (s.screen !== 'REALM_PLAY') break; top = Math.max(top, s.level);
    if (s.perks.length) { if (!talents++) await shot('talent'); await tap(s.perks[0]); continue; }
    if (!s.up) { await wait(400); continue; }
    if (s.hp < .3) { away++; await tap(s.home); await wait(3000); continue; }
    const men = Object.values(s.men).filter(m => m[0] !== 'general').sort((x, y) => x[2] - y[2])[0];
    const i = s.skills.findIndex(k => k[0] === ''); if (i >= 0 && s.clock > 12) { await tap(s.skills[i].slice(1)); const n = (await st()).skills[i][0]; if (n === 'cool') { casts++; if (!seen.has(i)) { seen.add(i); await shot('skill' + i); } } }
    if (men && men[2] > .12 && men[2] < .84) await tap([Math.min(.95, Math.max(.05, men[1])), men[2]], 300); else await tap([s.hero[0], Math.max(.2, s.hero[1] - .22)], 500);
    if (s.clock - last > 30) { last = s.clock; console.log(`${s.clock.toFixed(0)} s: level ${s.level} hp ${(s.hp * 100).toFixed(0)}% kills ${s.kills} sites ${s.sites} fallen ${s.fallen} heap ${((await p.metrics()).JSHeapUsedSize / 1048576).toFixed(0)} MB`); await shot('t' + Math.round(s.clock / 30)); }
    await wait(150);
  }
  if (side === '三將星') { s = await st(); ok('REQ-297-web-struck-together', s.joint > 0, `${s.joint} times`); }
  ok('REQ-245-web-skills-by-touch', casts > 0, `cast ${casts}`); ok('REQ-246-web-talent-by-touch', talents > 0, `chosen ${talents}, level ${top}, went home ${away}`); s = await st(); ok('REQ-248-web-ended', s.screen === 'REALM_OVER', s.screen); await wait(4500); await shot('result'); s = await st(); const won = Object.keys(s.buttons).some(k => k.includes(side ? WAR[side][1] : '放火的人')); ok('REQ-248-web-next-offered', won, Object.keys(s.buttons).join(' '));
} catch (e) { ok('ran', false, e.message); }
ok('no page errors', errs.length === 0, errs.slice(0, 3).join(' | ')); console.log('FAILED', fails); await b.close(); rmSync(prof, { recursive: true, force: true, maxRetries: 5 }); process.exit(+(fails > 0));
