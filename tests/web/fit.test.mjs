// Every page on every shape of screen: nothing to press may be cut off, and an installed app must fill the glass.  node fit.test.mjs <url> [shots dir]
import { mkdtempSync, rmSync, mkdirSync } from 'node:fs'; import { tmpdir } from 'node:os';
import pp from './quiet_browser.mjs'; const [url, out] = process.argv.slice(2); if (out) mkdirSync(out, { recursive: true });
const prof = mkdtempSync(tmpdir() + '/pg-fit-'), b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run'] });
let fails = 0; const ok = (id, c, note = '') => { fails += !c; console.log((c ? 'PASS ' : 'FAIL ') + id + '  ' + note); }, wait = ms => new Promise(r => setTimeout(r, ms));
// 669x951 is the Owner's foldable, open, as an installed app; `short` is what iOS never shows of the page there (WebKit 313800): the page is that much shorter and nothing may lie below it
const S = [['duo-open', 669, 951, 82], ['duo-open-cover-size', 669, 951, 82, [466, 678]], ['duo-turned-app', 951, 669, 82], ['duo-open-browser', 669, 860, 0], ['duo-turned', 951, 669, 0], ['duo-turned-browser', 951, 578, 0], ['duo-cover', 466, 678, 0], ['duo-cover-browser', 466, 560, 0], ['duo-cover-turned', 678, 466, 0], ['duo-cover-turned-browser', 678, 380, 0], ['duo-panel', 626, 890, 0], ['duo-panel-turned', 890, 626, 0], ['phone', 402, 874, 0], ['small', 320, 568, 0], ['old', 375, 667, 0], ['tablet', 820, 1180, 0], ['phone-turned', 874, 402, 0]];
const only = process.env.ONLY; for (const [name, W, full, short, glass = [W, full]] of S.filter(s => !only || s[0].startsWith(only))) { const H = full - short;
  const c = await b.createBrowserContext(), p = await c.newPage(); await p.setViewport({ width: W, height: H, deviceScaleFactor: 1, isMobile: true, hasTouch: true });
  if (short) await p.evaluateOnNewDocument(() => Object.defineProperty(navigator, 'standalone', { value: true }));
  if (short) await p.evaluateOnNewDocument((w, h) => { Object.defineProperty(screen, 'width', { get: () => w }); Object.defineProperty(screen, 'height', { get: () => h }); Object.defineProperty(window, 'outerHeight', { get: () => h }); }, ...glass);
  const st = () => p.evaluate(() => PG.state ? JSON.parse(PG.state) : {}), press = async k => {
    if ((k === '遠征' || k === '舊戰役') && ((await st()).buttons || {})['出征']) return; // already among the old battles
    let q = ((await st()).buttons || {})[k]; // on a screen turned on its side the map is pulled by the finger until the city is in reach
    for (let i = 0; q && W > H * 1.2 && /^[ABC]\d\d$/.test(k) && (q[1] < .2 || q[1] > .75) && i < 6; i++) { const up = q[1] > .75, x = W * .5, y0 = H * (up ? .7 : .3), y1 = H * (up ? .3 : .7); await p.touchscreen.touchStart(x, y0); for (let n = 1; n <= 8; n++) { await p.touchscreen.touchMove(x, y0 + (y1 - y0) * n / 8); await wait(30); } await p.touchscreen.touchEnd(); await wait(300); const was = q[1]; q = ((await st()).buttons || {})[k]; if (!q) return ok(`${name} drag to ${k}`, false, 'left the map'); if (Math.abs(q[1] - was) < .01) break; }
    if (!q) return ok(`${name} button ${k}`, false, 'missing'); await p.touchscreen.tap(q[0] * W, q[1] * H); await wait(700); };
  const bad = []; const look = async t => { const s = await st(); if (s.cut.length) bad.push(t + ': ' + s.cut); if (out) await p.screenshot({ path: `${out}/${name}_${t}.png` }); };
  try {
    await p.goto(url + '?probe=1&all=1&sw=0'); await p.waitForFunction('window.__ready===true', { timeout: 60000 }); await wait(800);
    const h = await p.evaluate(() => { const r = document.getElementById('canvas').getBoundingClientRect(), d = document.body.getBoundingClientRect(); return [r.top, r.height, d.height]; }); ok(`FIT-${name}-fills`, h[0] === 0 && h[1] === H && h[2] === H, h + ' of ' + H);
    await look('title'); await press('遠征'); await press('舊戰役'); await look('roof'); await press('出征'); await look('map'); await press('軍營'); await look('camp'); await press('返回');
    for (const id of ['A01', 'B06', 'C06']) { await press(id); await look('preview_' + id); await press('返回'); }
    await press('返回'); await press('返回'); await press('返回'); for (const m of ['將星傳', '爭霸']) { await press(m); await look(m === '爭霸' ? 'realms' : 'tales'); await press('返回'); }
    await press('遠征'); await press('舊戰役'); await press('征途'); await look('set_out'); await press('踏上征途'); await look('road'); const rd = (await st()).run; ok(`FIT-${name}-expedition`, !!rd, ''); await press('返回'); await press('出征');
    await press('A01'); await press('迎戰'); for (let i = 0; i < 60 && !((await st()).clock > 1); i++) await wait(200); let s = await st(); ok(`FIT-${name}-battle-by-touch`, s.screen === 'BATTLE', s.screen); await look('battle');
    const on = q => q.every(v => v > 0.01 && v < 0.99); ok(`FIT-${name}-field-and-hand`, s.cells.every(on) && s.slots.every(on) && on(s.pause) && on(s.faster) && on(s.skill), ''); await p.touchscreen.tap(s.pause[0] * W, s.pause[1] * H); await wait(700); await look('pause');
    if (W > H * 1.2) { const xs = s.cells.map(q => q[0]), beside = s.slots.every(q => q[0] > Math.max(...xs) + 0.06 || q[0] < Math.min(...xs) - 0.06); ok(`FIT-${name}-hand-beside-field`, beside, ''); }
    if (name === 'duo-open') { // one battle carried through every way of holding the device
      await press('繼續'); let was = (await st()).clock; for (const [w, h, t] of [[951, 669, 'turned'], [678, 466, 'cover-turned'], [466, 678, 'cover'], [951, 669, 'opened-turned'], [669, 951, 'opened']]) { await p.setViewport({ width: w, height: h, deviceScaleFactor: 1, isMobile: true, hasTouch: true }); await wait(1300); const q = await st(), r = await p.evaluate(() => { const c = document.getElementById('canvas').getBoundingClientRect(); return c.width >= innerWidth - 1; }); ok(`FIT-folding-${t}`, q.screen === 'BATTLE' && q.clock >= was && r && q.cells.every(on) && q.slots.every(on) && on(q.pause) && on(q.skill), `clock ${was} -> ${q.clock}, ${q.screen}`); was = q.clock; if (out) await p.screenshot({ path: `${out}/folding_${t}.png` }); } }
    if (name === 'duo-open-browser') { await press('離開戰場'); if (((await st()).buttons || {})['返回']) await press('返回'); await p.setViewport({ width: 402, height: 780, deviceScaleFactor: 1, isMobile: true, hasTouch: true }); await wait(1500); await look('folded'); }
    ok(`FIT-${name}-nothing-cut`, !bad.length, bad.join(' | '));
  } catch (e) { ok(name, false, e.message); } await c.close();
}
await b.close(); rmSync(prof, { recursive: true, force: true }); console.log('FAILED', fails); process.exit(fails ? 1 : 0);
