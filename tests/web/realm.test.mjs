// One light play of the strategy mode with real touch input, in a silent Chrome at phone size.  node realm.test.mjs <url> <shots dir> [secs of war to watch]
import { mkdtempSync, rmSync, mkdirSync } from 'node:fs'; import { tmpdir } from 'node:os'; import pp from './quiet_browser.mjs';
const [url, out, secs = '60'] = process.argv.slice(2); mkdirSync(out, { recursive: true }); const prof = mkdtempSync(tmpdir() + '/pg-realm-');
const b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run'] });
const p = await b.newPage(), errs = [], W = 402, H = 874; let fails = 0; p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && errs.push(m.text()));
await p.setViewport({ width: W, height: H, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
const ok = (id, c, note = '') => { fails += !c; console.log((c ? 'PASS ' : 'FAIL ') + id + (note ? '  ' + note : '')); }, wait = ms => new Promise(r => setTimeout(r, ms));
const st = () => p.evaluate(() => window.PG.state ? JSON.parse(window.PG.state) : {}), until = async (f, ms = 15000) => { for (let t = 0; t < ms; t += 150) { const s = await st(); if (f(s)) return s; await wait(150); } return st(); };
const tap = async q => { await p.touchscreen.touchStart(q[0] * W, q[1] * H); await wait(60); await p.touchscreen.touchEnd(); await wait(400); }, shot = t => p.screenshot({ path: `${out}/realm_${t}.png` });
const drag = async (a, c, dy = 20) => { await p.touchscreen.touchStart(a[0] * W, a[1] * H); await wait(90); for (let i = 1; i <= 10; i++) { await p.touchscreen.touchMove((a[0] + (c[0] - a[0]) * i / 10) * W, (a[1] + (c[1] - a[1]) * i / 10) * H + dy * i / 10); await wait(22); } await p.touchscreen.touchEnd(); await wait(300); };
const press = async k => { const q = ((await st()).buttons || {})[k]; if (!q) return ok('button ' + k, false); await tap(q); };
try {
  await p.goto(url + '?probe=1', { waitUntil: 'load' }); await p.waitForFunction('window.__ready===true', { timeout: 90000 }); await wait(900); await press('爭霸'); if (process.env.LAND) await press(process.env.LAND); await shot('foes'); await press('富國');
  let s = await until(q => q.screen === 'REALM_PLAY' && q.clock > 0.5); ok('REQ-181-web-opens', s.screen === 'REALM_PLAY', s.screen); await shot('start');
  await tap(s.cards[0]); s = await st(); ok('REQ-178-web-card', s.waiting >= 1 && s.lesson === 1, `waiting ${s.waiting} lesson ${s.lesson}`);
  const men = Object.values(s.men).find(m => m[0] === 'light'); await drag([men[1], men[2]], s.rings.at(-1)); s = await until(q => q.sites.at(-1) === 0, 30000); ok('REQ-178-web-ring', s.sites.at(-1) === 0, `at ${s.clock} s, sites ${s.sites}`); await shot('ring');
  const frames = await p.evaluate(ms => new Promise(r => { const t = []; let l = performance.now(), z = l; const f = n => { t.push(n - l); l = n; n - z < ms ? requestAnimationFrame(f) : r(t); }; requestAnimationFrame(f); }), 5000);
  frames.sort((a, c) => a - c); console.log(`desktop frames: median ${frames[frames.length >> 1].toFixed(1)} ms, P95 ${frames[Math.floor(frames.length * .95)].toFixed(1)} ms`);
  for (const t0 = Date.now(); Date.now() - t0 < +secs * 1000;) { // gather, then build a landmark, then spearmen
    s = await st(); if (s.screen !== 'REALM_PLAY') break;
    if (s.age === 1 && s.waiting === 0 && s.stock[0] > 260 && s.stock[2] > 120) { await tap(s.rise); await shot('age'); await tap([.27, .47]); }
    else if (s.age > 1 && s.stock[0] >= 60 && s.stock[1] >= 40) await tap(s.cards[1]);
    await wait(700);
  }
  s = await st(); console.log(`after the watch: age ${s.age} at ${s.clock} s, squads ${s.army}, marks ${s.marks}, sites ${s.sites}`); await drag(s.horn, s.rings[0]); await wait(1500); await shot('march');
  await tap((await st()).pause); s = await st(); ok('REQ-180-web-pause', s.screen === 'REALM_PAUSE', s.screen); await shot('pause'); await wait(900);
  await p.reload({ waitUntil: 'load' }); await p.waitForFunction('window.__ready===true', { timeout: 60000 }); await wait(900); await press('爭霸'); await press('繼續上一場');
  const r = await until(q => q.screen === 'REALM_PLAY'); ok('REQ-180-web-resume', r.screen === 'REALM_PLAY' && r.clock >= s.clock - 1 && r.age === s.age, `${s.clock} -> ${r.clock}`); await wait(500); await shot('resumed');
} catch (e) { ok('ran', false, e.message); }
ok('no page errors', errs.length === 0, errs.slice(0, 3).join(' | ')); console.log('FAILED', fails); await b.close(); rmSync(prof, { recursive: true, force: true, maxRetries: 5 }); process.exit(+(fails > 0));
