// The open country of the strategy mode: the finger moves it, the small map leads there; real touch input, in a silent Chrome at phone size.  node open.test.mjs <url> <shots dir> [登高 | 焚寨 | 順流 | 草中有人 | 以牙還牙]
import { mkdtempSync, rmSync, mkdirSync } from 'node:fs'; import { tmpdir } from 'node:os'; import pp from './quiet_browser.mjs';
const [url, out, war = '登高'] = process.argv.slice(2); mkdirSync(out, { recursive: true }); const prof = mkdtempSync(tmpdir() + '/pg-realm-');
const b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run'] });
const p = await b.newPage(), errs = [], W = 402, H = 874; let fails = 0; p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && errs.push(m.text()));
await p.setViewport({ width: W, height: H, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
const ok = (id, c, note = '') => { fails += !c; console.log((c ? 'PASS ' : 'FAIL ') + id + (note ? '  ' + note : '')); }, wait = ms => new Promise(r => setTimeout(r, ms));
const st = () => p.evaluate(() => window.PG.state ? JSON.parse(window.PG.state) : {}), until = async (f, ms = 15000) => { for (let t = 0; t < ms; t += 150) { const s = await st(); if (f(s)) return s; await wait(150); } return st(); };
const tap = async q => { await p.touchscreen.touchStart(q[0] * W, q[1] * H); await wait(60); await p.touchscreen.touchEnd(); await wait(400); }, shot = t => p.screenshot({ path: `${out}/realm_${{ 焚寨: 'crag', 順流: 'rift', 草中有人: 'marsh', 以牙還牙: 'steppe' }[war] || 'mesa'}_${t}.png` });
const drag = async (a, c, dy = 20) => { await p.touchscreen.touchStart(a[0] * W, a[1] * H); await wait(90); for (let i = 1; i <= 10; i++) { await p.touchscreen.touchMove((a[0] + (c[0] - a[0]) * i / 10) * W, (a[1] + (c[1] - a[1]) * i / 10) * H + dy * i / 10); await wait(22); } await p.touchscreen.touchEnd(); await wait(300); };
const press = async k => { const q = ((await st()).buttons || {})[k]; if (!q) return ok('button ' + k, false); await tap(q); };
try {
  await p.goto(url + '?probe=1&sw=0', { waitUntil: 'load' }); await p.waitForFunction('window.__ready===true', { timeout: 90000 }); await wait(900);
  await p.evaluate(async won => { // a test save in this throwaway browser: the chapters before it are won
    const wars = {}; for (const l of won) if (l === 'g') wars.G1 = 7; else for (let i = 1; i < 6; i++) wars[l + i] = 7; const body = JSON.stringify({ rev: 1, cloud_rev: 0, updated_at: 1, settings: {}, progress: { unlocked: [], best: {} }, wars, realm_seen: true });
    const sum = [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(body)))].map(x => x.toString(16).padStart(2, '0')).join('');
    await new Promise((y, n) => { const r = indexedDB.open('passguard', 1); r.onupgradeneeded = () => r.result.createObjectStore('save'); r.onsuccess = () => { const t = r.result.transaction('save', 'readwrite'); t.objectStore('save').put(JSON.stringify({ schema: 1, sum, body }), 'main'); t.oncomplete = () => { r.result.close(); y(); }; t.onerror = n; }; });
  }, { 焚寨: 'VFSM', 順流: 'VFSMK', 草中有人: 'VFSMKR', 以牙還牙: 'VFSMKRLg' }[war] || 'VFS');
  await p.reload({ waitUntil: 'load' }); await p.waitForFunction('window.__ready===true', { timeout: 90000 }); await wait(900); await press('爭霸'); await shot('open_chapter'); await press(war); await press('迎戰');
  let s = await until(q => q.screen === 'REALM_PLAY' && q.clock > 0.5); ok('REQ-278-web-opens', s.screen === 'REALM_PLAY', s.screen); await wait(5500); await shot('open_start');
  const a0 = (await st()).rings.at(-1); await drag([.5, .40], [.5, .62]); await wait(600); const a1 = (await st()).rings.at(-1); ok('REQ-278-web-finger-moves-it', a1[1] - a0[1] > .1, `${a0} -> ${a1}`); await shot('open_moved');
  await tap([.20, .13]); await wait(900); const a2 = (await st()).rings.at(-1); ok('REQ-278-web-small-map', Math.abs(a2[0] - a1[0]) + Math.abs(a2[1] - a1[1]) > .03, `${a1} -> ${a2}`); await shot('open_map');
  if (war === '順流') { // the whole army is sent into the river by dragging the horn onto the small map, and takes the first boat there
    await drag((await st()).horn, [.135, .135], 0); await tap([.135, .135]); s = await until(q => q.boats?.some(v => v[2] > 0), 110000); await wait(1200); await shot('open_boat'); ok('REQ-289-web-army-at-the-boat', s.boats?.some(v => v[2] > 0), JSON.stringify(s.boats));
    s = await until(q => q.hauled?.[0] > 0, 40000); await wait(350); await shot('open_taken'); ok('REQ-289-web-boat-taken', s.hauled?.[0] === 1, `${s.hauled} at ${s.clock}`);
  }
  if (war === '以牙還牙') { // the army is sent among his fields, those furthest from his keep first, until enough has been carried off (PG-REQ-344)
    let seen = 0, home = 0;
    for (const end = Date.now() + 480000; Date.now() < end;) {
      s = await st(); if (s.screen !== 'REALM_PLAY') break; const strong = s.army - s.hands.length >= (seen ? 7 : 4), robbed = s.looted[1] > 120 && s.robbed[0]; // an army is gathered first and stays among his outlying fields as long as it lasts; thieves at home are driven off once they have had a good deal
      if (robbed) { home++; await drag(s.horn, robbed, 0); } else if (strong) { const c = [...s.prey].sort((x, y) => y[2] - x[2])[0]; await drag(s.horn, c, 0); if (seen++ < 2) { await tap(c); await wait(9000); await shot('open_plunder'); } } else if (seen && s.army - s.hands.length < 3) await drag(s.horn, s.on_map.at(-1), 0);
      for (let n = 0; n < 9; n++) { s = await st(); if (s.screen !== 'REALM_PLAY') break; if (s.age < 3 && s.army >= 8 && s.stock[0] >= [200, 320][s.age - 1] && s.stock[2] >= [90, 200][s.age - 1]) { await tap(s.rise); if ((await st()).choosing) await tap([.27, .47]); } else if (!s.waiting) await tap(s.cards[s.hands.length < 5 && n % 2 === 0 ? 0 : [1, 3, 2][n % 3]]); await wait(900); }
    }
    s = await until(q => q.screen !== 'REALM_PLAY' && q.screen !== 'REALM_OVER', 9000); await wait(1200); await shot('open_end'); ok('REQ-344-web-won-by-plunder', !!s.buttons?.['下一關：五旗逐風'], `${s.screen} after ${seen} raids, home ${home} times, ${s.looted ?? ''} ${Object.keys(s.buttons || {})}`);
  }
  if (war === '草中有人') { // fire is dragged from its button onto the grass until enough of those who lie in it have burnt
    await tap([.135, .150]); await wait(900); let casts = 0, most = 0;
    for (const end = Date.now() + 260000; Date.now() < end;) {
      s = await st(); if (s.screen !== 'REALM_PLAY') break; if (s.arts.foundry > 0) { await wait(500); continue; }
      const g = s.grass.filter(q => q[3] && !q[2] && q[0] > .08 && q[0] < .92 && q[1] > .22 && q[1] < .70)[0]; if (!g) { await tap([.135, .150]); await wait(1500); continue; }
      await drag(s.art_at[0], g, 0); await wait(3600); casts++; const v = await st(); if (v.grass) most = Math.max(most, v.grass.filter(q => q[2]).length); if (casts < 3) await shot('open_fire' + casts);
    }
    s = await until(q => q.screen !== 'REALM_PLAY' && q.screen !== 'REALM_OVER', 9000); await wait(1200); await shot('open_end'); ok('REQ-304-web-fire-by-touch', casts > 0 && most > 0, `casts ${casts}, patches burning at once ${most}`); ok('REQ-304-web-won-by-fire', !!s.buttons?.['下一關：兩岸旗'], `${s.screen} ${s.scorched ?? ''} ${Object.keys(s.buttons || {})}`);
  }
  const f = await p.evaluate(ms => new Promise(r => { const t = []; let l = performance.now(), z = l; const g = n => { t.push(n - l); l = n; n - z < ms ? requestAnimationFrame(g) : r(t); }; requestAnimationFrame(g); }), 6000);
  f.sort((a, c) => a - c); console.log(`desktop frames: median ${f[f.length >> 1].toFixed(1)} ms, P95 ${f[Math.floor(f.length * .95)].toFixed(1)} ms`);
} catch (e) { ok('ran', false, e.message); }
ok('no page errors', errs.length === 0, errs.slice(0, 3).join(' | ')); console.log('FAILED', fails); await b.close(); rmSync(prof, { recursive: true, force: true, maxRetries: 5 }); process.exit(+(fails > 0));
