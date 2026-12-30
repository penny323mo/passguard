// Needs a save in which the first land is won (PG-REQ-243): a new player finds the reign shut, so this fails on a fresh profile.
// The way into a reign by touch: begun, first war entered, left, page reloaded, taken up again.  node reign.mjs <url> <shots dir>
import { mkdtempSync, rmSync, mkdirSync } from 'node:fs'; import { tmpdir } from 'node:os'; import pp from './quiet_browser.mjs';
const [url, out] = process.argv.slice(2); mkdirSync(out, { recursive: true }); const prof = mkdtempSync(tmpdir() + '/pg-whole-'), W = 402, H = 874, errs = []; let fails = 0;
const b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run'] });
const p = await b.newPage(); p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && errs.push(m.text())); await p.setViewport({ width: W, height: H, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
const ok = (id, c, note = '') => { fails += !c; console.log((c ? 'PASS ' : 'FAIL ') + id + '  ' + note); }, wait = ms => new Promise(r => setTimeout(r, ms));
const st = () => p.evaluate(() => window.PG.state ? JSON.parse(window.PG.state) : {}), shot = t => p.screenshot({ path: `${out}/whole_${t}.png` });
const tap = async q => { await p.touchscreen.touchStart(q[0] * W, q[1] * H); await wait(60); await p.touchscreen.touchEnd(); await wait(250); };
const drag = async (a, c) => { await p.touchscreen.touchStart(a[0] * W, a[1] * H); await wait(60); for (let i = 1; i <= 6; i++) { await p.touchscreen.touchMove((a[0] + (c[0] - a[0]) * i / 6) * W, (a[1] + (c[1] - a[1]) * i / 6) * H + 20 * i / 6); await wait(20); } await p.touchscreen.touchEnd(); await wait(150); };
const press = async k => { for (let i = 0; i < 40; i++) { const q = ((await st()).buttons || {})[k]; if (q) return tap(q); await wait(150); } ok('button ' + k, false); };
const go = async () => { await p.goto(url + "?probe=1", { waitUntil: "load" }); await p.waitForFunction("window.__ready===true", { timeout: 90000 }); await wait(900); };
try {
  await go(); await press('爭霸'); await press('霸業'); await wait(400); await press('開創霸業'); await wait(400); await shot('reign'); await press('迎戰'); await wait(6000); let s = await st(); const c = s.clock; ok('REQ-195-web-first-war', c > 1, 'clock ' + c); await shot('reign_war');
  await p.evaluate(() => { Object.defineProperty(document, 'hidden', { value: true, configurable: true }); Object.defineProperty(document, 'visibilityState', { value: 'hidden', configurable: true }); document.dispatchEvent(new Event('visibilitychange')); }); await wait(1500);
  await go(); await press('爭霸'); await press('霸業'); await wait(500); s = await st(); ok('REQ-195-web-war-is-kept', !!(s.buttons || {})['繼續上一場'], Object.keys(s.buttons || {}).join(',')); await press('繼續上一場'); await wait(2500); s = await st(); ok('REQ-195-web-goes-on', s.clock >= c - 1, `${c} -> ${s.clock}`);
  ok('no page errors', errs.length === 0, errs.slice(0, 3).join(' | '));
} catch (e) { ok('run', false, e.message); }
console.log('FAILED ' + fails); await b.close(); rmSync(prof, { recursive: true, force: true }); process.exit(fails ? 1 : 0);
