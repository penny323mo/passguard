// slow_phone.mjs <url> <pixel ratio> <seconds>: overloads this Mac's GPU with a huge canvas and prints how the automatic 3D resolution answers. Not an iPhone measurement.
import { createRequire } from 'node:module'; import { mkdtempSync, rmSync } from 'node:fs';
const pp = createRequire(new URL('../tests/backend/package.json', import.meta.url))('puppeteer-core'); const [url, dsf, secs, extra = ''] = process.argv.slice(2);
const prof = mkdtempSync(process.env.PROFILE_DIR + '/slow-'), b = await pp.launch({ executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run'] });
const p = await b.newPage(); await p.setViewport({ width: 402, height: 874, deviceScaleFactor: +dsf, isMobile: true, hasTouch: true });
await p.evaluateOnNewDocument(() => { window.__rows = []; if (location.search.includes('half=1')) { const r = window.requestAnimationFrame.bind(window); window.requestAnimationFrame = f => r(() => r(f)); } let g; Object.defineProperty(window, 'PG', { get: () => g, set: v => { g = v; const t = v.tick; if (t) v.tick = function (r) { window.__rows.push(r); return t.apply(this, arguments); }; }, configurable: true }); });
await p.goto(url + '?probe=1&dpr=' + dsf + extra); await p.waitForFunction('window.__ready===true', { timeout: 90000 });
const st = () => p.evaluate(() => JSON.parse(PG.state)), wait = ms => new Promise(r => setTimeout(r, ms)), press = async k => { const q = (await st()).buttons[k]; await p.touchscreen.tap(q[0] * 402, q[1] * 874); await wait(900); };
for (const k of ['出征', 'mode_B', 'B01', '迎戰']) await press(k); await wait(+secs * 1000);
console.log('canvas', await p.evaluate(() => [canvas.width, canvas.height])); for (const r of await p.evaluate(() => window.__rows)) { const o = JSON.parse(r); console.log(JSON.stringify(Object.fromEntries(Object.entries(o).filter(([k]) => /fps|p50|scale|clock|live/.test(k))))); }
await b.close(); rmSync(prof, { recursive: true, force: true });
