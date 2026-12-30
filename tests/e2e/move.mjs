// move.mjs <old dist> <new dist> [picture] : in Safari's engine, progress made in an old version is carried by hand to a new one (setting, copy the code, paste the code).
import { webkit } from '@playwright/test'; import { hush } from './quiet.mjs'; import { createServer } from 'node:http'; import { readFileSync } from 'node:fs'; import { createHash } from 'node:crypto';
const T = { html: 'text/html', js: 'text/javascript', css: 'text/css', wasm: 'application/wasm', json: 'application/json', png: 'image/png' };
const host = d => new Promise(k => { const s = createServer((q, r) => { const f = new URL(q.url, 'http://x').pathname.slice(1) || 'index.html'; try { const b = readFileSync(d + '/' + f); r.writeHead(200, { 'Content-Type': T[f.split('.').pop()] || 'application/octet-stream' }); r.end(b); } catch { r.writeHead(404).end(); } }); s.listen(0, '127.0.0.1', () => k(`http://127.0.0.1:${s.address().port}/`)); });
const [a, z] = [await host(process.argv[2]), await host(process.argv[3])], b = await webkit.launch(); let good = false;
const game = async (p, u) => { await p.goto(u + '?probe=1&sw=0'); await p.waitForFunction(() => window.__ready === true, null, { timeout: 90000 }); await p.waitForTimeout(1200); }, press = async (p, t) => { await p.getByRole('button', { name: t, exact: true }).click(); await p.waitForTimeout(700); };
const page = async () => { const c = await b.newContext({ viewport: { width: 669, height: 951 }, hasTouch: true }); await c.addInitScript(hush); return c.newPage(); }, gold = p => p.evaluate(() => PG.saved ? JSON.parse(JSON.parse(PG.saved).body).campaign.gold : null);
try {
  const o = await page(); await game(o, a); const body = JSON.stringify({ rev: 41, campaign: { gold: 840 } }); await o.evaluate(s => PG.save(s), JSON.stringify({ schema: 1, body, sum: createHash('sha256').update(body).digest('hex') })); await game(o, a);
  await o.goto(a + '?move&sw=0'); await o.waitForTimeout(1200); await press(o, '抄出進度碼'); const code = await o.locator('#code').inputValue(); console.log('old holds', await gold(o), 'gold; code', code.length, 'characters');
  const n = await page(); await game(n, z); await n.goto(z + '?move&sw=0'); await n.waitForTimeout(1200); await press(n, '貼入進度碼'); await n.locator('#code').fill(code); await press(n, '使用這個進度'); await n.waitForTimeout(1500); await game(n, z);
  const g = await gold(n); good = g === 840; console.log(good ? 'PASS' : 'FAIL', 'webkit-move old to new', g, 'gold'); if (process.argv[4]) await n.screenshot({ path: process.argv[4] });
} catch (e) { console.log('FAIL', e.message); }
await b.close(); process.exit(good ? 0 : 1);
