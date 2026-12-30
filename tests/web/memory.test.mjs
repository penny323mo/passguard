// What the page holds in memory on the title and in a war, in a silent Chrome.  node memory.test.mjs <url>
import { mkdtempSync, rmSync } from 'node:fs'; import { tmpdir } from 'node:os'; import { execSync } from 'node:child_process'; import pp from './quiet_browser.mjs';
const url = process.argv[2], prof = mkdtempSync(tmpdir() + '/pg-mem-'), W = 402, H = 874, wait = ms => new Promise(r => setTimeout(r, ms));
const b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run'] });
const p = await b.newPage(); await p.setViewport({ width: W, height: H, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
await p.evaluateOnNewDocument(() => { // the engine's own memory, and every buffer the page fetched
  window.__mem = []; const M = WebAssembly.Memory; WebAssembly.Memory = function (d) { const m = new M(d); window.__mem.push(m); return m; }; WebAssembly.Memory.prototype = M.prototype;
  const I = WebAssembly.instantiate; const see = r => { const x = (r.instance || r).exports; for (const k in x) if (x[k] instanceof M) window.__mem.push(x[k]); return r; }; WebAssembly.instantiate = (...a) => I(...a).then(see); const S = WebAssembly.instantiateStreaming; WebAssembly.instantiateStreaming = (...a) => S(...a).then(see);
});
const cdp = await p.createCDPSession(); const look = async t => { const m = await p.evaluate(() => ({ wasm: [...new Set(window.__mem.map(x => x.buffer))].map(x => Math.round(x.byteLength / 1048576)) })); const js = await cdp.send('Runtime.getHeapUsage');
  const ps = execSync('ps -axo rss,command').toString().split('\n').filter(l => l.includes(prof)); const mb = k => Math.round(ps.filter(l => l.includes('--type=' + k)).reduce((s, l) => s + +l.trim().split(/\s+/)[0], 0) / 1024);
  console.log(t.padEnd(8), `renderer ${mb('renderer')} MB  gpu ${mb('gpu-process')} MB  engine ${m.wasm} MB  buffers ${Math.round(js.backingStorageSize / 1048576)} MB  js ${Math.round(js.usedSize / 1048576)} MB`); };
const press = async k => { for (let i = 0; i < 40; i++) { const q = await p.evaluate(k => (window.PG.state ? JSON.parse(window.PG.state).buttons || {} : {})[k], k); if (q) { await p.touchscreen.tap(q[0] * W, q[1] * H); return wait(900); } await wait(150); } console.log('no button', k); };
await p.goto(url + '?probe=1', { waitUntil: 'load' }); await p.waitForFunction('window.__ready===true', { timeout: 90000 }); await wait(1500); await look('title'); await cdp.send('HeapProfiler.collectGarbage'); await wait(4000); await look('cleaned');
await press('將星傳'); await press('守夜人'); await wait(6000); await look('war'); await wait(20000); await look('war+20s');
await b.close(); rmSync(prof, { recursive: true, force: true, maxRetries: 5 });
