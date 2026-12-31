// Any one battle of the hero story by touch, for the lands that were changed (PG-REQ-329): it must start, the leader must cross the field, and a result must come.  node tale_war.mjs <url> <shots dir> <chapter button> <battle button> <id>
import { mkdtempSync, rmSync, mkdirSync } from 'node:fs'; import { tmpdir } from 'node:os'; import pp from './quiet_browser.mjs';
const [url, out, chapter, name, war] = process.argv.slice(2); mkdirSync(out, { recursive: true }); const prof = mkdtempSync(tmpdir() + '/pg-war-'), W = 402, H = 874, errs = []; let fails = 0;
const b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run'] });
const p = await b.newPage(); p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && errs.push(m.text())); await p.setViewport({ width: W, height: H, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
p.on('error', e => console.log('PAGE CRASHED', e.message)); b.on('disconnected', () => console.log('BROWSER GONE', new Date().toISOString())); // says which of the two it was when a run breaks off
const ok = (id, c, note = '') => { fails += !c; console.log((c ? 'PASS ' : 'FAIL ') + id + '  ' + note); }, wait = ms => new Promise(r => setTimeout(r, ms));
const st = () => p.evaluate(() => window.PG.state ? JSON.parse(window.PG.state) : {}), shot = t => p.screenshot({ path: `${out}/war_${war}_${t}.png` });
const tap = async (q, ms = 60) => { await p.touchscreen.touchStart(q[0] * W, q[1] * H); await wait(ms); await p.touchscreen.touchEnd(); await wait(120); };
const press = async k => { for (let i = 0; i < 40; i++) { const q = ((await st()).buttons || {})[k]; if (q) return tap(q); await wait(150); } ok('button ' + k, false); };
try {
  await p.goto(url + '?probe=1', { waitUntil: 'load' }); await p.waitForFunction('window.__ready===true', { timeout: 90000 }); await wait(900);
    await p.evaluate(async k => {
      const tales = Object.fromEntries('HXYZPCN'.split('').flatMap(c => [1, 2, 3, 4].map(i => [c + i, 7]))), body = JSON.stringify({ rev: 1, cloud_rev: 0, updated_at: 1, settings: {}, progress: { unlocked: [], best: {} }, tales }); const sum = [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(body)))].map(x => x.toString(16).padStart(2, '0')).join('');
      await new Promise((y, n) => { const q = indexedDB.open('passguard', 1); q.onupgradeneeded = () => q.result.createObjectStore('save'); q.onsuccess = () => { const t = q.result.transaction('save', 'readwrite'); t.objectStore('save').put(JSON.stringify({ schema: 1, sum, body }), 'main'); t.oncomplete = () => { q.result.close(); y(); }; t.onerror = n; }; });
    }, 0); await p.reload({ waitUntil: 'load' }); await p.waitForFunction('window.__ready===true', { timeout: 90000 }); await wait(900);
  await press('將星傳'); await wait(500); await press(chapter); await wait(500); await shot('list'); await press(name); await wait(500); await shot('page'); await press('迎戰'); await wait(2500);
  for (let i = 0; i < 8 && (await st()).talk; i++) await tap([.4, .4]);
  let s = await st(); const t0 = Date.now(); let last = 0, casts = 0, i = 0, still = 0, stuck = 0, heard = false, top = 0; const been = new Set(); if (s.mates && s.mates.length) await tap(s.gather);
  const pos = s => s.on_hero || [0, 0]; let was = pos(s);
  while (Date.now() - t0 < +(process.env.SECS || 330) * 1000) {
    s = await st(); if (s.screen !== 'REALM_PLAY') break; i++;
    top = Math.max(top, s.oath); if (!heard && s.oath === 2) { heard = true; await shot('said'); await wait(900); await shot('said2'); console.log(`${s.clock.toFixed(0)} s: ${s.said}`); }
    if (s.perks.length) { await tap(s.perks[0]); continue; }
    if (!s.up) { await wait(400); continue; }
    if (s.hp < .3) { await tap(s.home); await wait(2500); continue; }
    const k = s.skills.findIndex(k => k[0] === ''); if (k >= 0 && s.clock > 12) { await tap(s.skills[k].slice(1)); if ((await st()).skills[k][0] === 'cool') casts++; }
    const left = s.sites.map((o, j) => j).filter(j => s.sites[j] !== 0), h = pos(s), far = j => Math.hypot(s.on_map[j][0] - h[0], s.on_map[j][1] - h[1]); left.sort((a, b) => far(a) - far(b));
    const to = left.length ? s.on_map[left[0]] : s.on_map.at(-2); await tap(to); await wait(1400);
    const e = await st(); if (e.screen === 'REALM_PLAY' && e.up) { const n = pos(e); been.add(`${Math.round(n[0] * 40)},${Math.round(n[1] * 80)}`); still = Math.hypot(n[0] - was[0], n[1] - was[1]) < .001 && Math.hypot(n[0] - to[0], n[1] - to[1]) > .03 ? still + 1 : 0; stuck = Math.max(stuck, still); was = n; }
    if (s.clock - last > 45) { last = s.clock; console.log(`${s.clock.toFixed(0)} s: level ${s.level} hp ${(s.hp * 100).toFixed(0)}% kills ${s.kills} sites ${s.sites} fallen ${s.fallen}`); await shot('t' + Math.round(s.clock / 45)); }
  }
  await wait(4500); s = await st(); await shot('result'); ok('REQ-329-web-crosses-the-land', been.size >= 6, `${been.size} places, longest halt ${stuck} looks`); ok('REQ-329-web-skills', casts > 0, `${casts}`);
  if (process.env.DUEL) ok('REQ-336-web-guards', (top = Math.max(top, s.oath || 0)) >= 2, `oath ${top}`);
  ok('REQ-329-web-result', s.screen === 'REALM_OVER', `${s.screen} at ${s.clock} buttons ${Object.keys(s.buttons).join(' ')}`);
} catch (e) { ok('ran', false, e.message); }
ok('no page errors', errs.length === 0, errs.slice(0, 3).join(' | ')); console.log('FAILED', fails); await b.close(); rmSync(prof, { recursive: true, force: true, maxRetries: 5 }); process.exit(+(fails > 0));
