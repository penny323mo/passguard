// Adds up what the page asks WebGL to keep: textures, drawing surfaces and buffers, at iPhone pixel size.  node gpu_memory.mjs <url>
import { createRequire } from 'node:module'; const pp = createRequire(new URL('../backend/package.json', import.meta.url))('puppeteer-core');
const b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, args: ['--use-angle=metal', '--no-first-run'] }), p = await b.newPage();
await p.evaluateOnNewDocument(() => {
  const G = WebGL2RenderingContext.prototype, M = window.__m = { items: new Map(), peak: 0, now: 0 }; let id = 0; const key = o => o.__k || (o.__k = ++id);
  const put = (o, sub, n, note) => { if (!o) return; const k = key(o) + ':' + sub, old = M.items.get(k); M.now += n - (old ? old[0] : 0); M.items.set(k, [n, note]); M.peak = Math.max(M.peak, M.now); };
  const drop = o => { if (!o || !o.__k) return; for (const k of [...M.items.keys()]) if (k.startsWith(o.__k + ':')) { M.now -= M.items.get(k)[0]; M.items.delete(k); } };
  const B = { 0x8058: 4, 0x8C43: 4, 0x8059: 4, 0x881A: 8, 0x8814: 16, 0x8C3A: 4, 0x8229: 1, 0x822B: 2, 0x88F0: 4, 0x81A6: 4, 0x81A5: 2, 0x8CAC: 4, 0x8CAD: 8, 0x822D: 2, 0x822E: 4, 0x1908: 4, 0x8051: 3, 0x822F: 4, 0x190A: 2, 0x1909: 1, 0x8230: 8 }, bpp = f => B[f] || 4;
  const bind = { 0x0DE1: 0x8069, 0x806F: 0x806A, 0x8C1A: 0x8C1D, 0x8513: 0x8514 }, tex = (g, t) => g.getParameter(bind[t >= 0x8515 && t <= 0x851A ? 0x8513 : t]); const wrap = (n, f) => { const o = G[n]; G[n] = function (...a) { try { f(this, a); } catch {} return o.apply(this, a); }; };
  wrap('texImage2D', (g, a) => { if (a.length >= 9) put(tex(g, a[0]), a[0] + '/' + a[1], a[3] * a[4] * bpp(a[2]), `tex ${a[3]}x${a[4]} f${a[2].toString(16)}`); });
  wrap('compressedTexImage2D', (g, a) => put(tex(g, a[0]), a[0] + '/' + a[1], typeof a[6] === 'number' ? a[6] : a[8] || (a[6] && a[6].byteLength) || a[3] * a[4], `ctex ${a[3]}x${a[4]}`));
  wrap('texStorage2D', (g, a) => put(tex(g, a[0]), 's', a[3] * a[4] * bpp(a[2]) * (a[1] > 1 ? 1.33 : 1), `store ${a[3]}x${a[4]}`)); wrap('texImage3D', (g, a) => put(tex(g, a[0]), a[1], a[3] * a[4] * a[5] * bpp(a[2]), `tex3 ${a[3]}x${a[4]}x${a[5]}`));
  wrap('renderbufferStorage', (g, a) => put(g.getParameter(0x8CA7), 0, a[2] * a[3] * bpp(a[1]), `rb ${a[2]}x${a[3]}`)); wrap('renderbufferStorageMultisample', (g, a) => put(g.getParameter(0x8CA7), 0, a[1] * a[3] * a[4] * bpp(a[2]), `rb ${a[3]}x${a[4]} x${a[1]}`));
  wrap('bufferData', (g, a) => { const q = { 0x8892: 0x8894, 0x8893: 0x8895, 0x8A11: 0x8A28 }[a[0]]; if (q) put(g.getParameter(q), 0, typeof a[1] === 'number' ? a[1] : a[4] || a[1].byteLength, 'buffer'); }); wrap('deleteTexture', (g, a) => drop(a[0])); wrap('deleteRenderbuffer', (g, a) => drop(a[0])); wrap('deleteBuffer', (g, a) => drop(a[0]));
});
await p.setViewport({ width: 402, height: 874, deviceScaleFactor: 3, isMobile: true, hasTouch: true });
for (const q of ['?sw=0', '?tour=B06&plan=siege&sw=0']) { await p.goto(process.argv[2] + q); await p.waitForFunction('window.__ready===true', { timeout: 60000 }); await new Promise(r => setTimeout(r, 9000));
  const r = await p.evaluate(() => { const o = {}; for (const [n, t] of __m.items.values()) { const k = t.split(' ')[0]; o[k] = (o[k] || 0) + n / 1e6; } const big = {}; for (const [n, t] of __m.items.values()) { const e = big[t] = big[t] || [0, 0]; e[0]++; e[1] += n / 1e6; } return { now: __m.now / 1e6, peak: __m.peak / 1e6, o, big: Object.entries(big).sort((a, b) => b[1][1] - a[1][1]).slice(0, 14).map(([k, v]) => `${k} x${v[0]} = ${v[1].toFixed(1)}`), canvas: PG && document.getElementById('canvas').width }; }); console.log(q, JSON.stringify(r, (k, v) => typeof v === 'number' ? +v.toFixed(1) : v, 1)); }
await b.close();
