// The Owner's seven questions, looked at in a silent Chrome at phone size. Not an iPhone.  node seven.mjs <url> <shots dir> <saves.json> [scene ...]
import { mkdtempSync, rmSync, mkdirSync, readFileSync } from 'node:fs'; import { tmpdir } from 'node:os'; import pp from './quiet_browser.mjs';
const [url, out, from, ...only] = process.argv.slice(2); mkdirSync(out, { recursive: true }); const S = JSON.parse(readFileSync(from, 'utf8')), W = 402, H = 874, prof = mkdtempSync(tmpdir() + '/pg-seven-'), errs = [];
const b = await pp.launch({ executablePath: process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true, userDataDir: prof, args: ['--use-angle=metal', '--no-first-run'] }), p = await b.newPage();
p.on('pageerror', e => errs.push(e.message)); p.on('console', m => m.type() === 'error' && errs.push(m.text())); await p.setViewport({ width: W, height: H, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
await p.evaluateOnNewDocument(() => { // listens to what the page sends to the (muted) speaker, and counts the sounds started
  const A = window.AudioContext || window.webkitAudioContext; window.__a = { ctx: [], starts: 0, an: [] }; const con = AudioNode.prototype.connect;
  AudioNode.prototype.connect = function (d, ...r) { if (d instanceof AudioDestinationNode) { const n = d.context.createAnalyser(); n.fftSize = 2048; con.call(this, n); window.__a.an.push(n); if (!window.__a.ctx.includes(d.context)) window.__a.ctx.push(d.context); } return con.call(this, d, ...r); };
  const st = AudioBufferSourceNode.prototype.start; AudioBufferSourceNode.prototype.start = function (...r) { window.__a.starts++; return st.apply(this, r); };
});
const wait = ms => new Promise(r => setTimeout(r, ms)), ready = () => p.waitForFunction('window.__ready===true', { timeout: 90000 }), st = () => p.evaluate(() => window.PG.state ? JSON.parse(window.PG.state) : {});
const until = async (f, ms) => { let s = await st(); for (let t = 0; t < ms && !f(s); t += 120) { await wait(120); s = await st(); } return s; }, shot = n => p.screenshot({ path: `${out}/${n}.png` });
const tap = async (q, ms = 350) => { await p.touchscreen.touchStart(q[0] * W, q[1] * H); await wait(60); await p.touchscreen.touchEnd(); await wait(ms); };
const drag = async (a, c, px = 0) => { await p.touchscreen.touchStart(a[0] * W, a[1] * H); await wait(90); for (let i = 1; i <= 12; i++) { await p.touchscreen.touchMove((a[0] + (c[0] - a[0]) * i / 12) * W, (a[1] + (c[1] - a[1]) * i / 12) * H + px * i / 12); await wait(22); } await p.touchscreen.touchEnd(); await wait(250); };
const press = async k => { const q = ((await st()).buttons || {})[k]; if (!q) throw Error('no button ' + k); await tap(q, 900); };
const load = async extra => {
  await p.goto(url + '?probe=1&sw=0', { waitUntil: 'load' }); await ready(); await wait(700);
  await p.evaluate(async extra => {
    const wars = {}, tales = {}; for (const l of 'VFSMKR') for (let i = 1; i < 6; i++) wars[l + i] = 7; for (const l of 'HXYPZ') for (let i = 1; i < 5; i++) tales[l + i] = 7;
    const body = JSON.stringify({ rev: 1, cloud_rev: 0, updated_at: 1, settings: {}, progress: { unlocked: [], best: {} }, wars, tales, realm_seen: true, ...extra }), sum = [...new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(body)))].map(x => x.toString(16).padStart(2, '0')).join('');
    await new Promise((y, n) => { const q = indexedDB.open('passguard', 1); q.onupgradeneeded = () => q.result.createObjectStore('save'); q.onsuccess = () => { const t = q.result.transaction('save', 'readwrite'); t.objectStore('save').put(JSON.stringify({ schema: 1, sum, body }), 'main'); t.oncomplete = () => { q.result.close(); y(); }; t.onerror = n; }; });
  }, extra); await p.reload({ waitUntil: 'load' }); await ready(); await wait(900);
};
const resume = async k => { await load(S[k].kind === 'tale' ? { tale_war: S[k].save } : { realm: S[k].save }); await press(S[k].kind === 'tale' ? '將星傳' : '爭霸'); await press('繼續上一場'); const s = await st(); if ((s.buttons || {})['繼續']) await press('繼續'); return st(); };
const frames = async (n, ms = 6000) => { const f = await p.evaluate(ms => new Promise(r => { const t = []; let l = performance.now(), z = l; const g = n => { t.push(n - l); l = n; n - z < ms ? requestAnimationFrame(g) : r(t); }; requestAnimationFrame(g); }), ms); f.sort((a, c) => a - c); const at = q => f[Math.min(f.length - 1, Math.floor(f.length * q))].toFixed(1); console.log(`FRAMES ${n}: n ${f.length} median ${at(.5)} P95 ${at(.95)} P99 ${at(.99)} max ${at(1)} ms, over 20 ms ${f.filter(x => x > 20).length}`); };
const heard = async (n, ms = 4000) => { const h = await p.evaluate(async ms => { let top = 0, live = 0, k = 0; const buf = new Float32Array(2048), z = window.__a.starts; for (const e = performance.now() + ms; performance.now() < e;) { let m = 0; for (const a of window.__a.an) { a.getFloatTimeDomainData(buf); for (const v of buf) m = Math.max(m, Math.abs(v)); } top = Math.max(top, m); live += m > .001; k++; await new Promise(r => setTimeout(r, 50)); } return { ctx: window.__a.ctx.map(c => c.state), top: +top.toFixed(3), live: Math.round(100 * live / k), starts: window.__a.starts - z }; }, ms); console.log(`SOUND ${n}: ${JSON.stringify(h)}`); };
const scenes = {
  async marsh() { // 1, 3, 4: the seventh chapter, begun from its page
    await load({}); await heard('title', 3000); await press('爭霸'); await shot('4_chapter'); await press('草中有人'); await press('迎戰'); let s = await until(q => q.screen === 'REALM_PLAY' && q.clock > 1, 15000);
    await frames('marsh calm, own keep'); await tap([.135, .150]); await wait(1200); await shot('1_river'); await frames('marsh, river in view'); await heard('battle calm');
    let done = false; for (let i = 0; i < 12 && !done; i++) {
      s = await until(q => q.arts?.foundry <= 0, 60000); const g = s.grass.filter(q => !q[2] && q[0] > .1 && q[0] < .9 && q[1] > .24 && q[1] < .68).sort((a, c) => c[3] - a[3])[0]; if (!g) { await tap([.135, .150]); await wait(1200); continue; }
      const n0 = s.grass.filter(q => q[2]).length; await drag(s.art_at[0], g, 20); await wait(900); let v = await st(); console.log(`FIRE burning ${n0} -> ${v.grass?.filter(q => q[2]).length} at once after the cast`); await shot('3_fire_lit');
      if (v.grass?.some(q => q[2])) { await frames('marsh, grass on fire', 4000); v = await st(); console.log(`FIRE after 5 s: ${v.grass?.filter(q => q[2]).length} burning or burnt, foes burnt ${v.scorched}`); await shot('3_fire_spread'); await heard('fire', 2000); done = true; }
    }
  },
  async rain() {
    let s = await resume('rain'); await wait(800); s = await st(); await shot('3_rain_before'); await drag(s.art_at[0], [.66, .385], 20); await wait(1700); await shot('3_rain_cast'); await heard('rain', 2500);
    for (let y = .3; y < .65; y += .09) { s = await st(); console.log('RAIN art cooling', JSON.stringify(s.arts)); break; }
  },
  async touch() { // 2: every button at its middle and near its rim, then men dragged to each ring
    await load({}); await press('爭霸'); await press('第一章'); await press('三旗坡'); await press('迎戰'); let s = await until(q => q.screen === 'REALM_PLAY' && q.clock > 1, 15000); let good = 0, all = 0;
    const off = [[0, 0], [-14, 0], [14, 0], [0, -16], [0, 16]]; for (const o of off) { s = await st(); const w0 = s.waiting, f0 = s.stock[0]; await tap([s.cards[0][0] + o[0] / W, s.cards[0][1] + o[1] / H], 200); s = await st(); const hit = s.waiting > w0 || s.stock[0] < f0 - 30; all++; good += hit; console.log(`TOUCH card 村民 off ${o}: ${hit} food ${Math.round(f0)}`); if (s.stock[0] < 62) break; }
    for (const o of [[0, 0], [-16, 0], [16, 0], [0, 16]]) { s = await st(); const c0 = s.choosing; await tap([s.rise[0] + o[0] / W, s.rise[1] + o[1] / H]); s = await st(); all++; good += s.choosing !== c0; console.log(`TOUCH rise off ${o}: ${s.choosing !== c0}`); }
    if ((await st()).choosing) await tap((await st()).rise);
    for (const o of [[0, 0], [-10, -8], [10, 8]]) { s = await st(); await tap([s.pause[0] + o[0] / W, s.pause[1] + o[1] / H], 700); s = await st(); const hit = s.screen === 'REALM_PAUSE'; all++; good += hit; console.log(`TOUCH pause off ${o}: ${hit}`); if (hit) await press('繼續'); }
    console.log(`TOUCH buttons ${good}/${all}`);
    for (let i = 0; i < 3; i++) { s = await st(); const id = Object.keys(s.men).find(k => s.men[k][0] === 'light'), m = s.men[id], g = [[.30, .70], [.72, .62], [.5, .60]][i]; if (!m) break; await drag([m[1], m[2]], g, 20); if (i === 0) { await wait(500); await shot('2_drag'); } let e = null; for (let t = 0; t < 26; t++) { await wait(700); s = await st(); const n = s.men[id]; if (!n) break; e = [(n[1] - g[0]) * W, (n[2] - g[1]) * H]; if (Math.hypot(...e) < 14) break; } console.log(`TOUCH men to place ${i}: off by ${e?.map(v => v.toFixed(0))} px`); if (i === 0) await shot('2_arrived'); }
  },
  async loud() { let s = await resume('rain'); await wait(300); s = await st(); await drag(s.art_at[0], [.66, .385], 20); await heard('rain, from the moment the fire falls', 3500); },
  async s5() { await load({}); await press('爭霸'); await press('第三章'); await press('天關'); await shot('7_s5_page'); await press('迎戰'); await wait(3000); await shot('7_s5_start'); },
  async forge() { let s = await resume('forge'); await wait(900); s = await st(); await tap(s.rise, 600); await shot('4_forge'); },
  async flank() { // the enemy commander himself has just decided to go round
    let s = await resume('flank'); const c = s.clock; s = await until(q => q.bells?.length > 0 || q.screen !== 'REALM_PLAY', 1000); await tap([.176, .166], 500); for (let i = 0; i < 40 && !s.bells?.length; i++) { await wait(400); s = await st(); if (s.screen !== 'REALM_PLAY') break; }
    await shot('4_flank'); console.log(`FLANK clock ${c} -> ${s.clock}, buttons shown ${s.bells?.length}`); if (s.bells?.length) { await tap(s.bells[0], 700); s = await st(); await shot('4_shelter'); console.log(`FLANK squads sheltering ${s.hidden}`); }
  },
  async lords() { for (const l of ['fire', 'frost', 'thunder']) { await resume('lord_' + l); await wait(1300); await shot('5_lord_' + l); } },
  async cang() { let s = await resume('cang'); await wait(700); if ((await st()).talk) await tap([.88, .965], 500); s = await st(); console.log('CANG', JSON.stringify(s.skills), s.lead); await tap(s.skills[0].slice(1), 160); await shot('5_cang_hook'); await wait(350); await shot('5_cang_hook2'); await heard('hero battle', 2500); },
  async joint() { let s = await resume('joint'); await wait(500); s = await st(); const j0 = s.joint; await tap(s.skills[0].slice(1), 60); for (let i = 0; i < 16; i++) { s = await st(); if (s.joint > j0) break; await wait(90); } await shot('5_joint'); await wait(1500); s = await st(); console.log(`JOINT ${j0} -> ${s.joint}, near ${s.close}`); },
};
for (const k of only.length ? only : Object.keys(scenes)) { try { console.log('== ' + k); await scenes[k](); } catch (e) { console.log('BROKE', k, e.message); } }
console.log('page errors', errs.length, errs.slice(0, 3).join(' | ')); await b.close(); rmSync(prof, { recursive: true, force: true, maxRetries: 5 });
