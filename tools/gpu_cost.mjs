// gpu_cost.mjs <url> <out.json> <secs> name=query ... : relative rendering cost on this Mac. Chrome runs with no frame cap and draws `load` copies at phone size, so the GPU is the limit.
// Only the ratio between variants is meaningful. It is not an iPhone frame rate.
import { writeFileSync, rmSync } from 'node:fs';
import pp from '../tests/web/quiet_browser.mjs'; const [url, out, secs, ...V] = process.argv.slice(2), prof = `${process.env.PROFILE_DIR}/pg-chrome-g${process.pid}`, R = [];
const b = await pp.launch({ executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, protocolTimeout: 120000, args: ['--use-angle=metal', '--no-first-run', '--disable-gpu-vsync', '--disable-frame-rate-limit', '--disable-renderer-backgrounding'] });
for (const v of V) { const i = v.indexOf('='), n = v.slice(0, i), p = await b.newPage(); await p.setViewport({ width: 402, height: 874, deviceScaleFactor: 1, isMobile: true, hasTouch: true });
  await p.goto(`${n.includes('@') ? url.replace(/\/[^/]*\/$/, '/' + n.split('@')[1] + '/') : url}?mode=bench&fixed=1&secs=${secs}&count=160&load=4&${v.slice(i + 1)}`); await p.waitForFunction('window.__result', { timeout: 90000 });
  const r = await p.evaluate('window.__result'), L = +(/load=(\d+)/.exec(v) || [0, 4])[1]; const x = { name: n, ms_per_view: +(r.frame_ms.p50 / L).toFixed(2), p50: r.frame_ms.p50, fps: +r.fps_mean.toFixed(1), cpu: +r.render_cpu_ms.mean.toFixed(1), prims: r.primitives, draws: r.draw_calls, live: r.load_min.live }; R.push(x); console.log(JSON.stringify(x)); await p.close(); }
await b.close(); rmSync(prof, { recursive: true, force: true }); writeFileSync(out, JSON.stringify(R, null, 1));
