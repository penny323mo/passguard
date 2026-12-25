// Plays the published build with real touch input in Chrome at phone size: menus, card drag, squad drag, pause, reload and resume.  node play.test.mjs <url> [shots dir]
import { createRequire } from 'node:module'; import { mkdtempSync, rmSync, mkdirSync } from 'node:fs'; import { tmpdir } from 'node:os';
const pp = createRequire(new URL('../backend/package.json', import.meta.url))('puppeteer-core'); const [url, out] = process.argv.slice(2); if (out) mkdirSync(out, { recursive: true });
const prof = mkdtempSync(tmpdir() + '/pg-play-'), b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run', '--autoplay-policy=no-user-gesture-required'] });
const p = await b.newPage(), errs = []; let fails = 0; p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && errs.push(m.text()));
const W = 402, H = 874, U = H / 2622; await p.setViewport({ width: W, height: H, deviceScaleFactor: 2, isMobile: true, hasTouch: true }); // U: game units to CSS pixels
const ok = (id, c, note = '') => { fails += !c; console.log((c ? 'PASS ' : 'FAIL ') + id + (note ? '  ' + note : '')); }, wait = ms => new Promise(r => setTimeout(r, ms)); let n = 0;
const shot = async t => { if (out) await p.screenshot({ path: `${out}/${String(++n).padStart(2, '0')}_${t}.png` }); };
const st = () => p.evaluate(() => window.PG.state ? JSON.parse(window.PG.state) : {}); const until = async (f, ms = 15000) => { for (let t = 0; t < ms; t += 150) { const s = await st(); if (f(s)) return s; await wait(150); } return st(); };
const tap = async (x, y) => { await p.touchscreen.touchStart(x, y); await wait(60); await p.touchscreen.touchEnd(); await wait(450); };
const drag = async (a, c, hold = 0) => { await p.touchscreen.touchStart(...a); await wait(80 + hold); for (let i = 1; i <= 12; i++) { await p.touchscreen.touchMove(a[0] + (c[0] - a[0]) * i / 12, a[1] + (c[1] - a[1]) * i / 12); await wait(22); } await p.touchscreen.touchEnd(); await wait(250); };
const press = async k => { const s = await st(), q = (s.buttons || {})[k]; if (!q) { ok('button ' + k, false, 'not on screen: ' + Object.keys(s.buttons || {})); return; } await tap(q[0] * W, q[1] * H); };
try {
  await p.goto(url + '?probe=1', { waitUntil: 'load' }); await p.waitForFunction('window.__ready===true', { timeout: 90000 }); await wait(700); await shot('title'); ok('M1-title', (await st()).screen === 'MENU');
  await press('出征'); await shot('modes'); await press('mode_B'); await shot('levels'); await press('B01'); await shot('preview'); await press('迎戰'); let s = await until(s => s.screen === 'BATTLE'); ok('M1-battle-starts', s.screen === 'BATTLE');
  const cell = (s, c) => [s.cells[c][0] * W, s.cells[c][1] * H], slot = (s, i) => [s.slots[i][0] * W, s.slots[i][1] * H];
  ok('M1-opening-hand', s.hand.length === 1 && s.hand[0] === 'guard' && s.shown === 1, `${s.hand} shown ${s.shown}`);
  await drag(slot(s, 0), cell(s, 6)); s = await st(); ok('M1-refused-card-returns', s.hand.length === 1 && !s.squads[1]);
  await drag(slot(s, 0), [cell(s, 1)[0], cell(s, 1)[1] + 13]); s = await st(); ok('M1-card-placed', s.squads[1] === 'guard1' && s.hand.length === 0 && s.shown === 0, JSON.stringify(s.squads)); await shot('placed');
  await drag(cell(s, 1), cell(s, 2)); s = await st(); ok('M1-squad-moved', s.squads[2] === 'guard1' && !s.squads[1], JSON.stringify(s.squads)); await drag(cell(s, 2), cell(s, 1));
  s = await until(s => s.hand.includes('archer'), 40000); await shot('drop'); ok('M1-kill-gives-card', s.hand.includes('archer'), `at ${s.clock} s, kills ${s.kills}`); await wait(700); s = await st();
  await drag(slot(s, s.hand.indexOf('archer')), [cell(s, 7)[0], cell(s, 7)[1] + 13]); s = await st(); ok('M1-second-squad', s.squads[7] === 'archer1', JSON.stringify(s.squads));
  await drag(cell(s, 7), cell(s, 6)); s = await st(); ok('M1-merge-by-drag', s.squads[6] === 'archer2' && !s.squads[7], JSON.stringify(s.squads)); await shot('merged');
  // touch to first response: from the browser's touch event to the frame whose state shows the squad lifted
  const lag = []; for (let i = 0; i < 24; i++) {
    await p.evaluate(() => { window.__lag = 0; addEventListener('touchstart', e => { const t = e.timeStamp, f = () => { const s = JSON.parse(PG.state); if (s.grab) window.__lag = performance.now() - t; else requestAnimationFrame(f); }; f(); }, { capture: true, once: true }); });
    const q = await st(), at = cell(q, 6); await p.touchscreen.touchStart(...at); await p.waitForFunction('window.__lag>0', { timeout: 3000 }).catch(() => {}); lag.push(await p.evaluate(() => window.__lag || 999)); await p.touchscreen.touchEnd(); await wait(90 + 7 * (i % 5)); }
  lag.sort((a, b) => a - b); ok('P01-touch-response', lag[Math.floor(lag.length * 0.95)] <= 83, `P50 ${lag[12].toFixed(0)} ms, P95 ${lag[Math.floor(lag.length * 0.95)].toFixed(0)} ms, desktop Chrome, screen delay not included`);
  s = await st(); const c0 = s.clock; s = await until(q => q.clock > c0 + 6); await tap(s.pause[0] * W, s.pause[1] * H); s = await st(); ok('M1-pause', s.screen === 'PAUSE'); const c1 = s.clock; await wait(700); ok('M1-time-stops', (await st()).clock === c1); await shot('paused');
  await p.reload({ waitUntil: 'load' }); await p.waitForFunction('window.__ready===true', { timeout: 60000 }); await wait(700); s = await st(); ok('M1-offers-saved-battle', !!(s.buttons || {})['繼續上一場']); await shot('resume'); await press('繼續上一場'); s = await until(s => s.screen === 'BATTLE'); ok('M1-battle-restored', Math.abs(s.clock - c1) < 1.5 && s.squads[6] === 'archer2', `${c1} -> ${s.clock}`);
  // the system takes the graphics memory away in the middle of a battle: the page comes back by itself and offers the battle
  await until(q => q.clock > 1); const w0 = await p.evaluate(() => document.getElementById('canvas').width); const back = p.waitForNavigation({ timeout: 20000 }).then(() => true, () => false); await p.evaluate(() => { document.getElementById('canvas').getContext('webgl2').getExtension('WEBGL_lose_context').loseContext(); });
  const came = await back; await p.waitForFunction('window.__ready===true', { timeout: 60000 }).catch(() => {}); await wait(900); s = await st(); ok('M1-recovers-from-lost-graphics', came && s.screen === 'MENU' && !!(s.buttons || {})['繼續上一場'], `canvas ${w0} -> ${await p.evaluate(() => document.getElementById('canvas').width)}`); await p.evaluate(() => sessionStorage.clear()); errs.length = 0;
  // no network at all: cold reload, then a battle in each mode
  const n0 = errs.length; await p.setOfflineMode(true); await p.reload({ waitUntil: 'load' }).catch(() => {}); const up = await p.waitForFunction('window.__ready===true', { timeout: 60000 }).then(() => true, () => false); await wait(800); ok('M1-offline-start', up && (await st()).screen === 'MENU');
  for (const [m, id] of [['mode_A', 'A01'], ['mode_B', 'B01']]) { await press('出征'); await press(m); await press(id); await press('迎戰'); s = await until(s => s.screen === 'BATTLE' && s.clock > 1); ok('M1-offline-battle-' + id, s.screen === 'BATTLE'); await tap(s.pause[0] * W, s.pause[1] * H); await press('離開戰場'); await press('返回'); await press('返回'); }
  errs.splice(n0, errs.length, ...errs.slice(n0).filter(e => !/ERR_INTERNET_DISCONNECTED|Failed to fetch/.test(e))); await p.setOfflineMode(false);
  ok('M1-no-page-errors', errs.length === 0, errs.slice(0, 3).join(' | ').slice(0, 400));
} catch (e) { ok('run', false, e.message + ' ' + errs.slice(0, 3).join(' | ').slice(0, 300)); await shot('error'); } finally { await b.close(); rmSync(prof, { recursive: true, force: true }); }
console.log('FAILED', fails); process.exit(fails ? 1 : 0);
