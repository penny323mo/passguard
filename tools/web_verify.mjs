// web_verify.mjs <url> [outdir] [--bench=30,160] [--secs=20] [--fixed] [--quick] : drives the installed Chrome in its own empty profile.
import { createRequire } from 'node:module'; import { mkdirSync, writeFileSync, rmSync } from 'node:fs'; import { tmpdir } from 'node:os';
const puppeteer = createRequire(new URL('../tests/backend/package.json', import.meta.url))('puppeteer-core');
const [url, out = '.'] = process.argv.slice(2).filter(a => !a.startsWith('--')), opt = Object.fromEntries(process.argv.filter(a => a.startsWith('--')).map(a => a.slice(2).split('=')));
mkdirSync(out, { recursive: true }); const prof = `${process.env.PROFILE_DIR || tmpdir()}/pg-chrome-${process.pid}`; let bad = 0; const res = {};
const ok = (n, c, x = '') => { if (!c) bad++; console.log(c ? 'PASS' : 'FAIL', n, x); res[n] = { ok: !!c, x }; };
const open = () => puppeteer.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--enable-gpu', '--ignore-gpu-blocklist', '--no-first-run', '--hide-scrollbars', '--disable-background-timer-throttling', '--disable-renderer-backgrounding'], protocolTimeout: +(opt.secs || 20) * 1600 + 60000 });
let b = await open(); const errs = [];
const page = async (vp = { width: 402, height: 874, deviceScaleFactor: 3, isMobile: true, hasTouch: true }) => { const p = await b.newPage(); await p.setViewport(vp); p.on('pageerror', e => errs.push('page: ' + e.message)); p.on('console', m => { if (m.type() === 'error') errs.push('console: ' + m.text()); }); return p; };
const ready = (p, t = 90000) => p.waitForFunction('window.__ready===true', { timeout: t });
try {
  let p = await page(); const t0 = Date.now(); await p.goto(url, { waitUntil: 'domcontentloaded' }); await ready(p); let l = await p.evaluate('PG.log');
  ok('W01 first load', true, JSON.stringify({ total_ms: Date.now() - t0, ...l })); ok('W01 WebGL2 compatibility renderer', l.renderer === 'gl_compatibility', l.renderer);
  ok('W01 renderer string', true, await p.evaluate(() => { const g = document.createElement('canvas').getContext('webgl2'), e = g.getExtension('WEBGL_debug_renderer_info'); return e ? g.getParameter(e.UNMASKED_RENDERER_WEBGL) : ''; }));
  await new Promise(r => setTimeout(r, 4000)); await p.screenshot({ path: `${out}/web-play.png` });
  ok('W05 offline copy ready', l.offline === 'ready', l.offline); const ver = await (await fetch(new URL('version.json', url))).json(); ok('version matches deployment', l.build === ver.version, `${l.build} / ${ver.version}`);
  if (!('quick' in opt)) {
    ok('W03 page did not scroll or zoom', await p.evaluate(() => scrollY === 0 && visualViewport.scale === 1));
    const kills = await p.evaluate('PG.save(JSON.stringify({schema:1,body:"{}",sum:"44136fa355b3678a1146ad16f7e8649e94fb4fc21fe77e8310c060f61caaff8a"}))'); ok('W07 IndexedDB write', kills === true);
    await p.reload(); await ready(p); l = await p.evaluate('PG.log'); ok('W01 cached load', !l.first_visit && !l.download_bytes, JSON.stringify(l));
    await b.close(); b = await open(); p = await page(); await p.setOfflineMode(true); const cdp = await b.target().createCDPSession(); // whole browser restarted, then no network at all
    b.on('targetcreated', async t => { try { const s = await t.createCDPSession(); await s.send('Network.enable'); await s.send('Network.emulateNetworkConditions', { offline: true, latency: 0, downloadThroughput: 0, uploadThroughput: 0 }); } catch {} });
    await p.goto(url, { waitUntil: 'domcontentloaded' }); await ready(p); ok('W05 cold start offline', true, JSON.stringify(await p.evaluate('PG.log'))); ok('W07 save survived restart', (await p.evaluate('PG.saved')).includes('44136fa355b3')); await cdp.detach();
    await p.setOfflineMode(false); await p.evaluate(() => { const g = document.getElementById('canvas').getContext('webgl2'); setTimeout(() => g.getExtension('WEBGL_lose_context').loseContext(), 50); }); await new Promise(r => setTimeout(r, 800));
    ok('W08 context loss is explained', await p.evaluate(() => !document.getElementById('cover').hidden && document.getElementById('acts').children.length === 1)); await p.screenshot({ path: `${out}/web-context-lost.png` });
  }
  await p.close();
  for (const n of (opt.bench || '').split(',').filter(Boolean)) {
    const [count, crowd = 'r3', load = 1] = n.split(':'); p = await page(); if (opt.cpu) await p.emulateCPUThrottling(+opt.cpu); await p.goto(`${url}?mode=bench&count=${count}&crowd=${crowd}&load=${load}&secs=${opt.secs || 20}${'fixed' in opt ? '&fixed=1' : ''}`, { waitUntil: 'domcontentloaded' });
    await p.waitForFunction('window.__result', { timeout: (+(opt.secs || 20)) * 1600 + 120000 }); const r = await p.evaluate('window.__result'); writeFileSync(`${out}/${opt.tag || 'chrome'}_${crowd}_${count}_x${load}.json`, JSON.stringify(r, null, 1)); const f = r.frame_ms, L = r.load_min;
    console.log(`BENCH ${n} px ${r.render_px} fps ${r.fps_mean.toFixed(1)} P50 ${f.p50.toFixed(2)} P95 ${f.p95.toFixed(2)} P99 ${f.p99.toFixed(2)} max ${f.max.toFixed(1)} | live ${L.live} foe ${L.foe} friend ${L.friend} heavy ${L.heavy} arrows ${L.arrows} blasts ${L.blasts_per_second} | sim ${r.sim_step_ms.mean.toFixed(2)}/${r.sim_step_ms.p95.toFixed(2)} anim ${r.anim_update_ms.mean.toFixed(2)} write ${r.instance_write_ms.mean.toFixed(2)} | draws ${r.draw_calls} wasm ${r.device.wasm_mb} MB touch ${r.touch_to_frame_submit_ms.p95.toFixed(1)}`); await p.close();
  }
} catch (e) { ok('completed', false, e.message); }
if (errs.length) console.log('PAGE ERRORS', [...new Set(errs)].slice(0, 12)); ok('no page errors', errs.filter(e => !/ERR_INTERNET_DISCONNECTED|畫面資源被系統回收|version\.json/.test(e)).length === 0);
await b.close(); rmSync(prof, { recursive: true, force: true }); writeFileSync(`${out}/web-verify.json`, JSON.stringify(res, null, 1)); process.exit(bad ? 1 : 0);
