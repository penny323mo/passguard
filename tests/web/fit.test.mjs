// Every page on every shape of screen: nothing to press may be cut off, and an installed app must fill the glass.  node fit.test.mjs <url> [shots dir]
import { createRequire } from 'node:module'; import { mkdtempSync, rmSync, mkdirSync } from 'node:fs'; import { tmpdir } from 'node:os';
const pp = createRequire(new URL('../backend/package.json', import.meta.url))('puppeteer-core'); const [url, out] = process.argv.slice(2); if (out) mkdirSync(out, { recursive: true });
const prof = mkdtempSync(tmpdir() + '/pg-fit-'), b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run'] });
let fails = 0; const ok = (id, c, note = '') => { fails += !c; console.log((c ? 'PASS ' : 'FAIL ') + id + '  ' + note); }, wait = ms => new Promise(r => setTimeout(r, ms));
// 669x951 is the Owner's foldable, open, as an installed app; `short` is what iOS leaves out of innerHeight there
const S = [['duo-open', 669, 951, 82], ['duo-open-browser', 669, 860, 0], ['duo-turned', 951, 669, 0], ['phone', 402, 874, 0], ['small', 320, 568, 0], ['old', 375, 667, 0], ['tablet', 820, 1180, 0], ['phone-turned', 874, 402, 0]];
for (const [name, W, H, short] of S) {
  const c = await b.createBrowserContext(), p = await c.newPage(); await p.setViewport({ width: W, height: H, deviceScaleFactor: 1, isMobile: true, hasTouch: true });
  if (short) await p.evaluateOnNewDocument(n => { Object.defineProperty(navigator, 'standalone', { value: true }); const g = Object.getOwnPropertyDescriptor(window, 'innerHeight').get; Object.defineProperty(window, 'innerHeight', { get() { return g.call(window) - n; }, configurable: true }); }, short);
  const st = () => p.evaluate(() => PG.state ? JSON.parse(PG.state) : {}), press = async k => { const q = ((await st()).buttons || {})[k]; if (!q) return ok(`${name} button ${k}`, false, 'missing'); await p.touchscreen.tap(q[0] * W, q[1] * H); await wait(700); };
  const bad = []; const look = async t => { const s = await st(); if (s.cut.length) bad.push(t + ': ' + s.cut); if (out) await p.screenshot({ path: `${out}/${name}_${t}.png` }); };
  try {
    await p.goto(url + '?probe=1&all=1&sw=0'); await p.waitForFunction('window.__ready===true', { timeout: 60000 }); await wait(800);
    const h = await p.evaluate(() => { const r = document.getElementById('canvas').getBoundingClientRect(), d = document.body.getBoundingClientRect(); return [r.top, r.height, d.height]; }); ok(`FIT-${name}-fills`, h[0] === 0 && h[1] === H && h[2] === H, h + ' of ' + H);
    await look('title'); await press('出征'); await look('map'); await press('軍營'); await look('camp'); await press('返回');
    for (const id of ['A01', 'B06', 'C06']) { await press(id); await look('preview_' + id); await press('返回'); }
    await press('A01'); await press('迎戰'); for (let i = 0; i < 60 && !((await st()).clock > 1); i++) await wait(200); let s = await st(); ok(`FIT-${name}-battle-by-touch`, s.screen === 'BATTLE', s.screen); await look('battle');
    const on = q => q.every(v => v > 0.01 && v < 0.99); ok(`FIT-${name}-field-and-hand`, s.cells.every(on) && s.slots.every(on) && on(s.pause) && on(s.faster) && on(s.skill), ''); await p.touchscreen.tap(s.pause[0] * W, s.pause[1] * H); await wait(700); await look('pause');
    if (name === 'duo-open-browser') { await press('離開戰場'); if (((await st()).buttons || {})['返回']) await press('返回'); await p.setViewport({ width: 402, height: 780, deviceScaleFactor: 1, isMobile: true, hasTouch: true }); await wait(1500); await look('folded'); }
    ok(`FIT-${name}-nothing-cut`, !bad.length, bad.join(' | '));
  } catch (e) { ok(name, false, e.message); } await c.close();
}
await b.close(); rmSync(prof, { recursive: true, force: true }); console.log('FAILED', fails); process.exit(fails ? 1 : 0);
