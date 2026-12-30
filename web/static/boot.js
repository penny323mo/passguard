// Web platform layer: install and update, canvas size, local save, life cycle, test runner. No game rules here.
const PG = window.PG = (() => {
  const $ = id => document.getElementById(id), q = new URLSearchParams(location.search), base = new URL('./', location.href).href, P = 'pg:' + new URL(base).pathname + ':';
  const losses = Math.min(2, +(sessionStorage.getItem(P + 'lost') || 0)); // how often the system took the graphics memory away in this tab
  const log = {}, T = k => { log[k] = Math.round(performance.now()); };
  let mem = null, info = null, canvas;
  for (const f of ['instantiate', 'instantiateStreaming']) { const o = WebAssembly[f]; WebAssembly[f] = async (...a) => { const r = await o.apply(WebAssembly, a), i = r.instance || r; mem = i.exports.memory || Object.values(i.exports).find(x => x instanceof WebAssembly.Memory) || mem; return r; }; }
  const msg = (t, p) => { $('msg').textContent = t; if (p !== undefined) $('bar').firstElementChild.style.width = (p * 100).toFixed(1) + '%'; };
  const act = (label, fn) => { const b = document.createElement('button'); b.textContent = label; b.onclick = fn; $('acts').append(b); return b; };
  // Two independent hosts serve the same files; the other one is offered only when the game never started. Saves are separate, because browsers keep storage per address.
  const MIRRORS = [['GitHub Pages', 'https://penny323mo.github.io/passguard/'], ['Vercel', 'https://passguard-dun-xi.vercel.app/']];
  const fail = (t, e) => { console.error(t, e || ''); $('cover').hidden = false; $('bar').hidden = true; msg(t); $('acts').textContent = ''; act('重新載入', () => location.reload()); if (!window.__ready) for (const [n, u] of MIRRORS) if (!u.startsWith(location.origin)) act('改用備用網址（' + n + '）', () => { location.href = u; }); }; window.addEventListener('load', () => { if (!window.Engine) fail('遊戲檔案未能載入'); });

  // ---------- versions: one cache per version, switched only after every file matches its hash
  const meta = () => caches.open(P + 'meta');
  const active = async () => { try { const r = await (await meta()).match(base + '__active'); return r ? r.text() : null; } catch { return null; } };
  const latest = async () => { const r = await fetch('version.json', { cache: 'no-store' }); if (!r.ok) throw Error('version ' + r.status); return r.json(); };
  const TYPE = { html: 'text/html; charset=utf-8', js: 'text/javascript; charset=utf-8', css: 'text/css; charset=utf-8', wasm: 'application/wasm', png: 'image/png', webmanifest: 'application/manifest+json' };
  const hex = b => [...new Uint8Array(b)].map(x => x.toString(16).padStart(2, '0')).join('');
  // What the installed version already holds is not fetched again: whole files with the same hash, and the unchanged parts of the package.
  async function held(v) {
    try { const n = await active(); if (!n || n === v.version) return null; const c = await caches.open(P + n), l = await c.match(base + '__files'); return l ? { c, files: await l.json() } : null; } catch { return null; }
  }
  async function reuse(f, old, count) { // the bytes of f, or null when it has to be fetched whole; the caller checks the hash either way
    const o = old && old.files.find(x => x.path === f.path), r = o && await old.c.match(base + f.path); if (!r) return null;
    if (o.sha256 === f.sha256) { count(f.size, 0); return r.arrayBuffer(); }
    if (!o.parts || !f.parts) return null;
    const was = new Uint8Array(await r.arrayBuffer()), at = new Map(), out = new Uint8Array(f.size), need = []; let p = 0; for (const [n, h] of o.parts) { at.set(h, [p, n]); p += n; } p = 0;
    for (const [n, h] of f.parts) { const k = at.get(h), l = need[need.length - 1]; if (k && k[1] === n) out.set(was.subarray(k[0], k[0] + n), p); else if (l && l.to === p) l.to += n; else need.push({ from: p, to: p + n }); p += n; }
    const miss = need.reduce((s, x) => s + x.to - x.from, 0); if (p !== f.size || miss > f.size * 0.6) return null;
    count(f.size - miss, 0);
    for (const x of need) {
      const g = await fetch(f.path + '?v=' + v_(f), { cache: 'no-store', headers: { Range: `bytes=${x.from}-${x.to - 1}` } }); if (g.status !== 206 || g.headers.get('Content-Encoding') || !(g.headers.get('Content-Range') || '').endsWith('/' + f.size)) { g.body && g.body.cancel().catch(() => {}); throw Error('no ranges'); }
      const b = await g.arrayBuffer(); if (b.byteLength !== x.to - x.from) throw Error('short range'); out.set(new Uint8Array(b), x.from); count(b.byteLength, b.byteLength);
    }
    return out.buffer;
  }
  const v_ = f => f.sha256.slice(0, 12);
  // A large file comes in pieces that are kept as they arrive: a dropped line repeats one piece, and a second attempt goes on where the first one stopped (PG-REQ-239).
  const PIECE = 8 << 20, rest = ms => new Promise(r => setTimeout(r, ms));
  async function pieces(f, c, count) { // the bytes of f, or null when the host cannot send pieces
    // Copied into one buffer: Safari's engine cannot read back a Blob above some 100 MB (NotReadableError), and the package is larger.
    const out = new Uint8Array(f.size); for (let a = 0; a < f.size; a += PIECE) {
      const z = Math.min(f.size, a + PIECE), key = `${base}__piece/${f.sha256}/${a}`, kept = await c.match(key); if (kept) { const b = await kept.arrayBuffer().catch(() => null); if (b && b.byteLength === z - a) { out.set(new Uint8Array(b), a); count(z - a, 0); continue; } }
      for (let go = 0; ; go++) {
        try {
          const g = await fetch(f.path + '?v=' + v_(f), { cache: 'no-store', headers: { Range: `bytes=${a}-${z - 1}` } });
          if (g.status !== 206 || g.headers.get('Content-Encoding') || !(g.headers.get('Content-Range') || '').endsWith('/' + f.size)) { g.body && g.body.cancel().catch(() => {}); return null; }
          const b = await g.arrayBuffer(); if (b.byteLength !== z - a) throw Error('short piece'); out.set(new Uint8Array(b), a); await c.put(key, new Response(b)); count(b.byteLength, b.byteLength); break;
        } catch (e) { if (go >= 5 || e.name === 'QuotaExceededError') throw e; console.warn('piece again', f.path, a, e.message); await rest(600 * 2 ** go); }
      }
    }
    return out.buffer;
  }
  const sweep = async c => { for (const r of await c.keys()) if (r.url.startsWith(base + '__piece/')) await c.delete(r); };
  async function install(v, onProgress) {
    const old = await held(v); let plain = false; const c = await caches.open(P + v.version); let done = 0; const total = v.files.reduce((s, f) => s + f.size, 0); log.download_bytes = 0;
    for (const f of v.files) {
      if (await c.match(base + f.path)) { done += f.size; onProgress(done / total); continue; }
      const from = done; let had = null; try { had = await reuse(f, old, (n, got) => { done += n; log.download_bytes += got; onProgress(done / total); }); if (had && hex(await crypto.subtle.digest('SHA-256', had)) !== f.sha256) had = null; } catch (e) { had = null; plain = plain || e.message === 'no ranges'; console.warn('fetching whole', f.path, e.message); }
      if (had) { await c.put(base + f.path, new Response(had, { headers: { 'Content-Type': TYPE[f.path.split('.').pop()] || 'application/octet-stream' } })); done = from + f.size; continue; }
      done = from; if (f.size > PIECE && !plain && !f.path.endsWith('.wasm')) { // the host packs the engine to a quarter when it is asked for whole
        const b = await pieces(f, c, (n, got) => { done += n; log.download_bytes += got; onProgress(done / total); });
        if (b) { const good = hex(await crypto.subtle.digest('SHA-256', b)) === f.sha256; if (!good) { await sweep(c); throw Error('檔案不完整 ' + f.path); } await c.put(base + f.path, new Response(b, { headers: { 'Content-Type': TYPE[f.path.split('.').pop()] || 'application/octet-stream' } })); await sweep(c); done = from + f.size; continue; }
        done = from;
      }
      const r = await fetch(f.path + '?v=' + v.version, { cache: 'no-store' }); if (!r.ok) throw Error(f.path + ' ' + r.status);
      const rd = r.body.getReader(), parts = [];
      for (;;) { const { done: end, value } = await rd.read(); if (end) break; parts.push(value); done += value.length; log.download_bytes += value.length; onProgress(done / total); }
      const all = new Uint8Array(parts.reduce((s, x) => s + x.length, 0)); let at = 0; while (parts.length) { const x = parts.shift(); all.set(x, at); at += x.length; } const buf = all.buffer;
      if (hex(await crypto.subtle.digest('SHA-256', buf)) !== f.sha256) throw Error('檔案不完整 ' + f.path);
      await c.put(base + f.path, new Response(buf, { headers: { 'Content-Type': r.headers.get('Content-Type') || 'application/octet-stream' } }));
    }
    await c.put(base + '__files', new Response(JSON.stringify(v.files))); await c.put(base + '__updater2', new Response('ok')); // sw.js: this updater works, no rescue needed
    await (await meta()).put(base + '__active', new Response(v.version));
    for (const k of await caches.keys()) if (k.startsWith(P) && k !== P + 'meta' && k !== P + v.version) await caches.delete(k);
  }
  async function prepare() {
    if (!('serviceWorker' in navigator) || !window.caches || q.get('sw') === '0') { log.offline = 'unsupported'; return; }
    try {
      await navigator.serviceWorker.register('sw.js', { updateViaCache: 'none' });
      const have = await active(); log.first_visit = !have;
      if (!have) { const v = await latest(); await install(v, p => msg('首次下載，完成後可離線遊玩', p)); }
      else latest().then(v => { if (v.version !== have) offer(v); }).catch(() => { log.offline = 'offline'; });
      if (!navigator.serviceWorker.controller) await Promise.race([new Promise(r => navigator.serviceWorker.addEventListener('controllerchange', r, { once: true })), new Promise(r => setTimeout(r, 4000))]);
      navigator.storage && navigator.storage.persist && navigator.storage.persist().then(x => { log.persisted = x; });
      log.offline = log.offline || (navigator.serviceWorker.controller ? 'ready' : 'not controlled');
    } catch (e) { log.offline = 'failed: ' + e.message; console.warn('offline install failed', e); }
    T('assets_ready_ms');
  }
  function offer(v) {
    const b = $('update'); b.hidden = false;
    b.onclick = async () => { b.disabled = true; b.textContent = '更新中 0%';
      try { // ask again which version is the newest: the host may have moved on while the game was open, and then the files of the version offered first are gone
        for (let go = 0; ; go++) { try { v = await latest(); await install(v, p => { b.textContent = '更新中 ' + Math.round(p * 100) + '%'; }); break; } catch (e) { if (go >= 1 || e.name === 'QuotaExceededError') throw e; console.warn('update again', e.message); await rest(1500); } }
        location.reload();
      } catch (e) { b.disabled = false; b.textContent = e.name === 'QuotaExceededError' ? '更新失敗：手機空間不足' : /不完整/.test(e.message) ? '更新失敗：新版仍在上架，稍後按此重試' : '更新失敗：網絡中斷，按此繼續'; log.update_error = String(e.message); console.warn(e); } };
  }

  // ---------- local save in IndexedDB, with the previous copy kept
  const db = () => new Promise((ok, no) => { const r = indexedDB.open('passguard', 1); r.onupgradeneeded = () => r.result.createObjectStore('save'); r.onsuccess = () => ok(r.result); r.onerror = () => no(r.error); });
  const get = async k => { const d = await db(); return new Promise((ok, no) => { const r = d.transaction('save').objectStore('save').get(k); r.onsuccess = () => { d.close(); ok(r.result || ''); }; r.onerror = () => no(r.error); }); };
  const intact = async s => { try { const e = JSON.parse(s); return hex(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(e.body))) === e.sum; } catch { return false; } };
  async function save(s) {
    api.saved = s; const d = await db(), t = d.transaction('save', 'readwrite', { durability: 'strict' }), o = t.objectStore('save'), r = o.get('main');
    r.onsuccess = () => { if (r.result && r.result !== s) o.put(r.result, 'previous'); o.put(s, 'main'); };
    return new Promise((ok, no) => { t.oncomplete = () => { d.close(); ok(true); }; t.onerror = t.onabort = () => { d.close(); no(t.error); }; }).catch(e => { console.error('save failed', e); return false; });
  }
  async function loadSave() {
    try { const m = await get('main'); if (!m || await intact(m)) return m; const p = await get('previous'); console.warn('main save damaged, using previous copy'); return await intact(p) ? p : m; } catch (e) { console.warn('no local storage', e); return ''; }
  }

  // ---------- canvas: fills the screen. The game keeps the board the same size and shows more forest on wide screens
  let fine = 1; // 1, then 2/3, then 1/2 of the screen's pixels, only when the game reports that nothing else keeps it moving
  function finest() { if (fine < 1) { fine = 1; note('finest', {}); fit(); } }
  function coarser() { if (fine <= 0.5) return 0; const was = fine; fine = fine > 0.9 ? 2 / 3 : 0.5; note('coarser', { fine }); fit(); return was / fine; }
  // An installed app on iOS can be given a page shorter than the glass by the height of the status bar (82 on the open iPhone Duo, WebKit bug 313800).
  // Nothing a page draws below that line is ever shown, so the game keeps to what it was given; the strip takes the colour of the page.
  const alone = () => matchMedia('(display-mode: standalone)').matches || navigator.standalone === true;
  const tall = () => innerHeight;
  // While the strip is there the home bar lies over it, and the page needs no room of its own for it.
  const strip = () => alone() && [[screen.width, screen.height], [screen.height, screen.width], [669, 951], [951, 669]].some(([a, b]) => Math.abs(a - innerWidth) < 2 && b - innerHeight >= 34 && b - innerHeight <= 120);
  let was = '';
  function fit() {
    const W = innerWidth, H = tall(); was = W + 'x' + H; document.body.style.height = H + 'px'; document.body.style.bottom = 'auto'; const w = Math.min(W, Math.round(H * 2.3)), d = Math.min(devicePixelRatio || 1, +q.get('dpr') || [3, 2, 1.5][losses]) * fine;
    canvas.style.width = w + 'px'; canvas.style.height = H + 'px'; const cw = Math.round(w * d), ch = Math.round(H * d); if (canvas.width !== cw || canvas.height !== ch) { canvas.width = cw; canvas.height = ch; }
  }
  function guard() {
    for (const t of ['gesturestart', 'gesturechange', 'contextmenu', 'dblclick']) addEventListener(t, e => { if (e.target.id !== 'code') e.preventDefault(); }, { passive: false });
    addEventListener('touchmove', e => { if (!e.target.closest('#out,#code')) e.preventDefault(); }, { passive: false });
    addEventListener('resize', fit); addEventListener('orientationchange', () => setTimeout(fit, 250)); addEventListener('pageshow', fit); if (window.visualViewport) visualViewport.addEventListener('resize', fit);
    setInterval(() => { if (!document.hidden && was !== innerWidth + 'x' + tall()) fit(); }, 500); // folding does not always send an event
    // After a lost WebGL context no further frame may run.
    let lost = false, gl = null; const raf = window.requestAnimationFrame.bind(window);
    const onLost = () => { if (lost) return; lost = true; log.context_lost = 1; note('webglcontextlost', {}); keep(); 
      // First and second time: come back by itself with a smaller drawing surface. After that the player decides.
      if (losses < 2) { sessionStorage.setItem(P + 'lost', losses + 1); $('cover').hidden = false; $('bar').hidden = true; msg('正在恢復畫面，進度已保存'); const go = () => document.hidden ? document.addEventListener('visibilitychange', go, { once: true }) : setTimeout(() => location.reload(), 700); go(); }
      else fail('畫面資源被系統回收，進度已保存。請重新載入。'); };
    window.requestAnimationFrame = f => raf(t => { if (lost) return; if (window.__ready) { gl = gl || canvas.getContext('webgl2'); if (gl && gl.isContextLost()) return onLost(); } f(t); });
    canvas.addEventListener('webglcontextlost', e => { e.preventDefault(); e.stopImmediatePropagation(); onLost(); }); // the engine would open a blocking alert()
    let hid = 0; document.addEventListener('visibilitychange', () => { if (document.hidden) { hid = performance.now(); if (window.PG) PG.hides++; } else if (hid) { (log.background = log.background || []).push(Math.round(performance.now() - hid)); fit(); } });
    addEventListener('error', e => { log.error = String(e.message); });
  }

  // ---------- start and test runner
  const SUITE = [30, 60, 120, 160, 200], key = 'pg-suite';
  const device = () => ({ ua: navigator.userAgent, standalone: matchMedia('(display-mode: standalone)').matches || navigator.standalone === true, screen: [screen.width, screen.height], dpr: devicePixelRatio, cores: navigator.hardwareConcurrency, wasm_mb: mem ? +(mem.buffer.byteLength / 1048576).toFixed(1) : null, js_heap_mb: performance.memory ? +(performance.memory.usedJSHeapSize / 1048576).toFixed(1) : null });
  const args = o => ['--', ...Object.entries(o).map(([k, v]) => `--${k}=${v}`)];
  function gameArgs() {
    if (q.get('mode') === 'bench') return args({ mode: 'bench', count: +q.get('count') || 160, secs: +q.get('secs') || 60, crowd: q.get('crowd') === 'r1' ? 'r1' : 'r3', load: +q.get('load') || 1, x: (q.get('x') || '').replace(/[^a-z0-9,]/g, ''), scene: q.get('scene') === 'fort' ? 'fort' : 'forest', lod: +(q.get('lod') || 1), scale: Math.min(1, Math.max(0.3, +q.get('scale') || 1)), fixed: q.get('fixed') === '1' ? 1 : 0 });
    const o = { mode: q.get('mode') === 'demo' ? 'demo' : 'play', secs: 100000 }; if (q.get('freeze')) Object.assign(o, { skip: Math.min(60, +q.get('freeze') || 0), x: 'freeze,' + (q.get('x') || '').replace(/[^a-z0-9,]/g, '') }); for (const k of ['dense', 'auto']) if (q.get(k) === '1') o[k] = 1; for (const k of ['tour', 'plan']) if (/^\w+$/.test(q.get(k) || '')) o[k] = q.get(k); if (/^[\w.]+$/.test(q.get('again') || '')) o.again = q.get('again'); if (q.get('probe') === '1') { o.probe = 1; for (const k of ['all', 'ally']) if (q.get(k) === '1') o[k] = 1; } if (q.get('scale')) o.scale = +q.get('scale') || 1; return args(o);
  }
  function show(text) {
    $('cover').hidden = false; $('bar').hidden = true; $('acts').textContent = ''; const o = $('out'); o.hidden = false; o.textContent = text;
    act('分享結果', async () => { const f = new File([text], 'passguard-test.json', { type: 'application/json' }); try { if (navigator.canShare && navigator.canShare({ files: [f] })) await navigator.share({ files: [f] }); else { await navigator.clipboard.writeText(text); msg('已複製'); } } catch (e) { msg('未能分享：' + e.message); } });
    act('返回遊戲', () => { location.href = base; });
  }
  function report(json) {
    const r = JSON.parse(json); r.device = device(); r.page = log; window.__result = r; T('finished_ms');
    if (q.get('suite')) {
      const all = JSON.parse(localStorage.getItem(key) || '[]'); all.push(r); localStorage.setItem(key, JSON.stringify(all)); const n = +q.get('suite');
      if (n < SUITE.length) { location.href = suiteUrl(n + 1); return; }
      msg('測試完成，請分享結果'); show(JSON.stringify(all)); return;
    }
    msg('測試完成'); show(JSON.stringify(r));
  }
  const suiteUrl = n => `${base}?mode=bench&count=${SUITE[n - 1]}&secs=40&suite=${n}`;
  const testMenu = () => { $('cover').hidden = false; $('bar').hidden = true; msg('效能測試期間請保持畫面開啟'); act('短測：30 至 200 人，約 4 分鐘', () => { localStorage.removeItem(key); location.href = suiteUrl(1); }); act('耐久：160 人，20 分鐘', () => { location.href = `${base}?mode=bench&count=160&secs=1215`; }); { const last = localStorage.getItem(DKEY); if (last) act('上一局診斷紀錄', () => { msg('只存於此裝置，按分享才會傳出'); show(last); }); } act('返回遊戲', () => { location.href = base; }); };
  // ---------- moving progress: a home-screen app and Safari keep separate storage, and so does every address. The code is the save itself; nothing is sent anywhere.
  const pipe = async (b, S) => new Uint8Array(await new Response(new Blob([b]).stream().pipeThrough(S)).arrayBuffer());
  async function packCode(s) { let b = new TextEncoder().encode(s), k = 'PG0.'; if (window.CompressionStream) { b = await pipe(b, new CompressionStream('gzip')); k = 'PG1.'; } let t = ''; for (let i = 0; i < b.length; i += 8192) t += String.fromCharCode(...b.subarray(i, i + 8192)); return k + btoa(t); }
  async function openCode(c) { // the save inside, or '' if anything is missing or changed
    try { c = c.replace(/\s+/g, ''); if (!/^PG[01]\./.test(c)) return ''; let b = Uint8Array.from(atob(c.slice(4)), x => x.charCodeAt(0)); if (c[2] === '1') b = await pipe(b, new DecompressionStream('gzip')); const s = new TextDecoder().decode(b); return await intact(s) && JSON.parse(s).schema <= 1 ? s : ''; } catch { return ''; }
  }
  async function moveMenu() {
    $('cover').hidden = false; $('bar').hidden = true; $('acts').textContent = ''; const box = $('code'), home = () => { location.href = base; }; box.hidden = true; box.value = ''; const old = localStorage.getItem(P + 'before_move');
    msg('主畫面版與 Safari 的進度分開儲存。在舊的一邊抄出進度碼，到新的一邊貼入。');
    if (api.saved) act('抄出進度碼', async () => { const c = await packCode(api.saved); box.hidden = false; box.readOnly = true; box.value = c; try { await navigator.clipboard.writeText(c); msg('已複製進度碼。到另一邊開啟「設定」、「搬移進度」，然後貼入。'); } catch { box.focus(); box.select(); msg('請長按選取下面全部文字，然後複製。'); } });
    act('貼入進度碼', () => { $('acts').textContent = ''; box.hidden = false; box.readOnly = false; box.value = ''; msg('把進度碼貼在下面。這裏現有的進度會被取代，之後仍可還原。');
      act('使用這個進度', async () => { const s = await openCode(box.value); if (!s) { msg('進度碼不完整或不正確，現有進度沒有改動。'); return; } if (api.saved) localStorage.setItem(P + 'before_move', api.saved); if (!await save(s)) { msg('未能儲存，現有進度沒有改動。'); return; } home(); }); act('取消', moveMenu); });
    if (old && old !== api.saved) act('還原搬移前的進度', async () => { if (await intact(old) && await save(old)) { localStorage.removeItem(P + 'before_move'); home(); } else msg('未能還原。'); });
    act('返回遊戲', home);
  }
  async function start(cfg) {
    canvas = $('canvas'); T('page_ms'); guard(); fit(); const lock = () => navigator.wakeLock && navigator.wakeLock.request('screen').catch(() => {});
    await prepare(); api.saved = await loadSave();
    if (q.has('test')) return testMenu(); if (q.has('move')) return moveMenu();
    const miss = Engine.getMissingFeatures({ threads: cfg.GODOT_THREADS_ENABLED || false }); if (miss.length) return fail('此瀏覽器未能執行遊戲：' + miss.join('、'));
    Object.assign(cfg, { canvas, canvasResizePolicy: 0, args: gameArgs(), focusCanvas: true }); if (q.get('mode') === 'bench') lock();
    try { await new Engine(cfg).startGame({ onProgress: (a, b) => { if (b > 0) msg('載入遊戲', a / b); } }); } catch (e) { fail('遊戲啟動失敗：' + (e.message || e), e); }
  }
  // ---------- diagnostics: kept on this device only, shared only when the player presses the button
  const DKEY = 'pg:diag:' + base, D = { build: '', started: new Date().toISOString(), device: null, rows: [], events: [] }; let saveAt = 0, best = 0, slow = false;
  const note = (type, info) => { D.events.push({ at_ms: Math.round(performance.now()), type, ...info }); if (D.events.length > 200) D.events.shift(); };
  function tick(json) {
    const r = JSON.parse(json); r.px = canvas.width + 'x' + canvas.height; r.vis = document.visibilityState[0]; D.rows.push(r); if (D.rows.length > 600) D.rows.shift();
    const l = D.rows.slice(-5), f = l.reduce((a, x) => a + x.fps, 0) / l.length; if (l.length === 5) { best = Math.max(best, f); if (!slow && f < best * 0.8) { slow = true; note('slowdown', { from: +best.toFixed(1), to: +f.toFixed(1), clock: r.clock, live: r.live }); } else if (slow && f > best * 0.93) { slow = false; note('recovered', { to: +f.toFixed(1), clock: r.clock }); } }
    if (performance.now() - saveAt > 30000) keep();
  }
  function keep() { saveAt = performance.now(); D.build = log.build || ''; D.device = device(); D.page = log; try { localStorage.setItem(DKEY, JSON.stringify(D)); } catch (e) { D.rows.splice(0, 300); } }
  addEventListener('resize', () => note('viewport', { w: innerWidth, h: innerHeight, dpr: devicePixelRatio })); document.addEventListener('visibilitychange', () => { note('visibility', { state: document.visibilityState }); if (document.hidden && D.rows.length) keep(); });
  addEventListener('error', e => note('error', { message: String(e.message) })); addEventListener('unhandledrejection', e => note('error', { message: String(e.reason) }));
  const inset = side => { const e = document.createElement('div'); e.style.cssText = `position:fixed;visibility:hidden;height:env(safe-area-inset-${side})`; document.body.append(e); const h = e.offsetHeight; e.remove(); return h / Math.max(1, side === 'left' || side === 'right' ? innerWidth : tall()); };
  // On the open iPhone Duo the clock and the battery stand in the right corner alone: the rest of that line is free. How far it is free, and from what height, as parts of the page.
  const nook = () => alone() && [669, 951].some(w => Math.abs(w - innerWidth) < 2) && inset('top') * tall() >= 60;
  const api = { hides: 0, get nookX() { return !nook() ? 0 : innerWidth > innerHeight ? .915 : .77; }, get nookY() { return nook() ? 20 / tall() : 0; }, coarser, finest, get safeTop() { return inset('top'); }, get safeBottom() { return strip() ? 10 / tall() : inset('bottom'); }, get safeLeft() { return inset('left'); }, get safeRight() { return inset('right'); }, canVibrate: !!navigator.vibrate, vibrate(ms) { try { navigator.vibrate && navigator.vibrate(ms); } catch {} }, diag: () => { if (D.rows.length) keep(); return D; }, tick, tests() { if (D.rows.length) keep(); location.href = base + '?test'; }, move() { location.href = base + '?move'; }, start, save, report, saved: '', log, device, active, install, latest, ready(v, r) { T('game_ready_ms'); log.build = v; log.renderer = r; requestAnimationFrame(() => requestAnimationFrame(() => { T('first_frame_ms'); $('cover').hidden = true; window.__ready = true; })); } };
  return api;
})();
