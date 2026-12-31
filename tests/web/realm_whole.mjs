// One whole war of the strategy mode by touch alone, from the title to the page that says who won, in a silent Chrome.  node realm_whole.mjs <url> <shots dir>
import { mkdtempSync, rmSync, mkdirSync } from 'node:fs'; import { tmpdir } from 'node:os'; import pp from './quiet_browser.mjs';
const [url, out] = process.argv.slice(2); mkdirSync(out, { recursive: true }); const prof = mkdtempSync(tmpdir() + '/pg-whole-'), W = 402, H = 874, errs = []; let fails = 0;
const b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run'] });
const p = await b.newPage(); p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && errs.push(m.text())); await p.setViewport({ width: W, height: H, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
const ok = (id, c, note = '') => { fails += !c; console.log((c ? 'PASS ' : 'FAIL ') + id + '  ' + note); }, wait = ms => new Promise(r => setTimeout(r, ms));
const st = () => p.evaluate(() => window.PG.state ? JSON.parse(window.PG.state) : {}), shot = t => p.screenshot({ path: `${out}/whole_${t}.png` });
const tap = async q => { await p.touchscreen.touchStart(q[0] * W, q[1] * H); await wait(60); await p.touchscreen.touchEnd(); await wait(250); };
const drag = async (a, c) => { await p.touchscreen.touchStart(a[0] * W, a[1] * H); await wait(60); for (let i = 1; i <= 6; i++) { await p.touchscreen.touchMove((a[0] + (c[0] - a[0]) * i / 6) * W, (a[1] + (c[1] - a[1]) * i / 6) * H + 20 * i / 6); await wait(20); } await p.touchscreen.touchEnd(); await wait(150); };
const seen_ = q => q && q[0] > .05 && q[0] < .82 && q[1] > .24 && q[1] < .78; // on the field, clear of the store, the small map and the cards
const send = async (a, c) => { await p.touchscreen.touchStart(a[0] * W, a[1] * H); await wait(60); for (let i = 1; i <= 6; i++) { await p.touchscreen.touchMove((a[0] + (c[0] - a[0]) * i / 6) * W, (a[1] + (c[1] - a[1]) * i / 6) * H); await wait(20); } await p.touchscreen.touchEnd(); await wait(150); }; // an order given on the small map
const press = async k => { for (let i = 0; i < 40; i++) { const q = ((await st()).buttons || {})[k]; if (q) return tap(q); await wait(150); } ok('button ' + k, false); };
try {
  await p.goto(url + '?probe=1', { waitUntil: 'load' }); await p.waitForFunction('window.__ready===true', { timeout: 90000 }); await wait(900); await press('爭霸'); await wait(500); await shot('map'); await press('麥野'); await wait(500); await shot('page'); await press('迎戰'); await wait(1500);
  let s = await st(), c0 = s.clock, t0 = Date.now(), n = 0, last = 0, storm = false, traded = 0, rises = 0, best = 1, forts = 0, arts = 0, lord = 0, seen = 0, won = 0; await tap([.934, .075]); await tap([.934, .075]); await wait(2000); s = await st(); console.log(`speed check: ${(s.clock - c0).toFixed(1)} game s in ${((Date.now() - t0) / 1000).toFixed(1)} s`);
  while (Date.now() - t0 < 330000) {
    s = await st(); if (s.screen !== 'REALM_PLAY') break; n++; best = Math.max(best, s.age);
    const men = Object.values(s.men).filter(m => m[0] === 'peasant').length;
    if (s.age < 3 && s.army >= 6 && s.stock[0] >= [200, 320][s.age - 1] && s.stock[2] >= [90, 200][s.age - 1]) { await tap(s.rise); if ((await st()).choosing) { if (!rises++) await shot('choose'); await tap([.27, .47]); } }
    else if (s.age > 1 && !Object.values(s.men).some(m => m[0] === 'general') && !lord) await (s.stock[0] >= 160 && s.stock[2] >= 120 ? tap(s.cards[7]) : wait(200)); // saving for the commander
    else if (s.age < 3 && s.army >= 6 && s.clock > 60) await wait(300); // saving for the next age
    else if (men < 5 && s.stock[0] >= 60 && !s.waiting) await tap(s.cards[0]);
    else { const k = n % 3; if (k === 0) await tap(s.cards[3]); else if (k === 1) await tap(s.cards[1]); else await tap(s.cards[2]); }
    if (s.stock[2] >= 200 && s.stock[0] < 90) { const g = s.stock[2]; await tap([.10, .035]); const q = await st(); if (q.stock[2] < g - 60) traded++; }
    { const names = Object.keys(s.arts), i = names.findIndex(m => s.arts[m] === 0); if (i >= 0 && s.clock > 100) { if (s.on_map.length && names[i] !== "market") { await tap(s.on_map.at(-2)); await wait(700); } await drag(s.art_at[i], names[i] === "market" ? [.5, .4] : [.5, .27]); if ((await st()).arts[names[i]] > 30 && !arts++) { await wait(450); await shot("art"); } } }
    const own = s.sites.findIndex((x, i) => x === 0 && s.forts[i] === 0); if (own >= 0 && s.stock[1] >= 90) { if (s.on_map.length) { await tap(s.on_map[own]); await wait(700); s = await st(); } if (seen_(s.plans[own])) await tap(s.plans[own]); if ((await st()).forts[own] > 0 && !forts++) { await wait(1500); await shot('fort'); } }
    if (!lord && Object.values(s.men).some(m => m[0] === 'general')) { lord = s.clock; await wait(1500); await shot('lord'); }
    if (n % 6 === 0) { const mine = s.sites.filter(x => x === 0).length, to = s.sites.findIndex(x => x !== 0); storm = to < 0 || s.army >= 9; if (!lord && s.clock < 400 && (mine > 1 || storm)) await (s.on_map.length ? send(s.horn, s.on_map[0]) : drag(s.horn, s.rings[0])); /* no siege before the commander has come */ else if (s.on_map.length) await send(s.horn, storm ? s.on_map.at(-2) : s.on_map[to]); else await drag(s.horn, storm ? [.5, .2] : s.rings[to]); }
    if (s.cart && s.cart.own !== 0 && n % 2 === 0 && (s.cart_map.length || s.cart.at[0] > .05 && s.cart.at[0] < .95)) { if (!seen++) await shot('cart'); await (s.cart_map.length ? send(s.horn, s.cart_map) : drag(s.horn, s.cart.at)); } if (s.cart && s.cart.own === 0 && !won++) { await wait(800); await shot('cart_ours'); }
    if (s.clock - last > 60) { last = s.clock; console.log(`${s.clock.toFixed(0)} s: squads ${s.army} age ${s.age} sites ${s.sites} stock ${s.stock}`); await shot('t' + Math.round(s.clock / 60)); }
    await wait(250);
  }
  ok('REQ-213-web-commander-by-touch', lord > 0, `came at ${lord.toFixed(0)} s`); if (process.env.LAND !== '渡口') ok('REQ-218-web-wagon-taken-by-touch', won > 0, `taken ${won > 0}`); ok('REQ-203-web-art-of-war-by-drag', arts > 0, `cast ${arts}`); ok('REQ-201-web-watchtower-by-touch', forts > 0, `built ${forts}`); ok('REQ-178-web-rises-by-touch', best > 1, `reached age ${best}`); ok('REQ-192-web-trade', traded > 0, `traded ${traded}`); await wait(4000); s = await st(); ok('REQ-181-web-whole-war-reaches-its-result', s.screen === 'REALM_RESULT' || /RESULT|OVER/.test(s.screen || ''), `${s.screen} buttons ${Object.keys(s.buttons || {})} after ${((Date.now() - t0) / 1000).toFixed(0)} s`); await shot('result');
} catch (e) { ok('ran', false, e.message); }
ok('no page errors', errs.length === 0, errs.slice(0, 3).join(' | ')); console.log('FAILED', fails); await b.close(); rmSync(prof, { recursive: true, force: true, maxRetries: 5 }); process.exit(+(fails > 0));
