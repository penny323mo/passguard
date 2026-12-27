// Plays every stage from countdown to the result screen in the published web build, with the scripted player.  node stages.test.mjs <url> [stages...]
import { mkdtempSync, rmSync } from 'node:fs'; import { tmpdir } from 'node:os';
import pp from './quiet_browser.mjs'; let [url, ...L] = process.argv.slice(2); if (!L.length) L = 'A01 A02 A03 A04 A05 A06 B01 B02 B03 B04 B05 B06 C01 C02 C03 C04 C05 C06 E01'.split(' ');
const prof = mkdtempSync(tmpdir() + '/pg-stages-'), b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run', '--disable-background-timer-throttling', '--disable-renderer-backgrounding', '--disable-backgrounding-occluded-windows'] });
let fails = 0; const one = async id => {
  const c = await b.createBrowserContext(), p = await c.newPage(), errs = []; p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && errs.push(m.text())); let s = {};
  try { await p.setViewport({ width: 402, height: 874, deviceScaleFactor: 1, isMobile: true, hasTouch: true }); await p.goto(`${url}?tour=${id}&plan=${{ A: 'control', B: 'siege', C: 'plan', E: 'siege' }[id[0]]}&probe=1&sw=0${process.env.EXTRA || ''}`); let live = 0;
    for (const end = Date.now() + (id[0] === 'E' ? 420e3 : 240e3) * (+process.env.PATIENCE || 1); Date.now() < end; await new Promise(r => setTimeout(r, 500))) { s = await p.evaluate(() => window.PG && PG.state ? JSON.parse(PG.state) : {}); live = Math.max(live, s.live || 0); if (s.screen === 'OVER' && s.buttons && Object.keys(s.buttons).length) break; }
    const ok = s.screen === 'OVER' && s.out === (id[0] === 'E' ? 'LOSE' : 'WIN') && !errs.length; fails += !ok; console.log(ok ? 'PASS' : 'FAIL', 'web-stage-' + id, s.screen, s.out, `${s.clock} s, kills ${s.kills}, gate ${s.gate}`, errs.slice(0, 2).join(' | '));
  } catch (e) { fails++; console.log('FAIL', id, e.message); } finally { await c.close(); }
};
const q = [...L]; await Promise.all(Array.from({ length: +process.env.WORKERS || 4 }).map(async () => { while (q.length) await one(q.shift()); })); await b.close(); rmSync(prof, { recursive: true, force: true }); console.log('FAILED', fails); process.exit(fails ? 1 : 0);
