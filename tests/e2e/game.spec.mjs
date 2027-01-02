import { test, expect } from './quiet.mjs';
const errors = new WeakMap(); const last = p => p.evaluate(() => PG.diag().rows.at(-1)); const rows = (p, n) => p.waitForFunction(n => PG.diag().rows.length >= n, n, { timeout: 30000 });
const open = async (page, q = '') => { const e = []; errors.set(page, e); page.on('pageerror', x => e.push(x.message)); page.on('console', m => { if (m.type() === 'error') e.push(m.text()); }); await page.goto(q); await page.waitForFunction(() => window.__ready === true, null, { timeout: 40000 }); };
test.afterEach(async ({ page }) => { expect(errors.get(page) || []).toEqual([]); });

test('starts, runs and reports diagnostics', async ({ page }) => {
  await open(page, '?dense=1'); await rows(page, 3); const d = await page.evaluate(() => PG.diag()); expect(d.build).toMatch(/^\d+\.\d+\.\d+/); expect(d.rows.at(-1)).toMatchObject({ vis: 'v' });
  for (const k of ['fps', 'p95', 'p99', 'live', 'sim', 'anim', 'draws', 'prims', 'px', 'scale']) expect(d.rows.at(-1), k).toHaveProperty(k); expect(d.rows.at(-1).live).toBeGreaterThan(0);
  expect(await page.evaluate(() => JSON.parse(localStorage.getItem('pg:diag:' + new URL('./', location.href).href) || 'null')?.rows.length)).toBeGreaterThan(0);
});
test('unfold and fold keep the battle running @layout', async ({ page }) => {
  await open(page, '?dense=1'); await rows(page, 3); const a = await last(page), v = page.viewportSize();
  for (const s of [{ width: 626, height: 819 }, { width: 890, height: 555 }, { width: 402, height: 700 }, v]) {
    await page.setViewportSize(s); await page.waitForTimeout(700); const c = await page.evaluate(() => { const r = document.getElementById('canvas').getBoundingClientRect(); return { w: r.width, h: r.height, left: r.left, sx: scrollX, sy: scrollY }; });
    expect(c.w).toBeGreaterThanOrEqual(s.width - 1); expect(c.h).toBe(s.height); expect(Math.abs(c.left)).toBeLessThan(1); expect(c.sx + c.sy).toBe(0);
  }
  await page.waitForTimeout(1500); const z = await last(page); expect(z.clock).toBeGreaterThan(a.clock); expect(z.kills).toBeGreaterThanOrEqual(a.kills); expect(await page.evaluate(() => PG.diag().events.filter(e => e.type === 'viewport').length)).toBeGreaterThan(2);
});
test('saves and restores progress', async ({ page }) => {
  await open(page); await page.evaluate(() => PG.save(JSON.stringify({ schema: 1, body: '{}', sum: '44136fa355b3678a1146ad16f7e8649e94fb4fc21fe77e8310c060f61caaff8a' }))); await page.reload(); await page.waitForFunction(() => window.__ready === true, null, { timeout: 40000 }); expect(await page.evaluate(() => PG.saved)).toContain('44136fa355b3');
});
test('hidden page is recorded and the game goes on', async ({ page }) => {
  await open(page, '?dense=1'); await rows(page, 2); await page.evaluate(() => { Object.defineProperty(document, 'visibilityState', { value: 'hidden', configurable: true }); document.dispatchEvent(new Event('visibilitychange')); delete document.visibilityState; document.dispatchEvent(new Event('visibilitychange')); });
  const n = await page.evaluate(() => PG.diag().rows.length); await rows(page, n + 2); expect(await page.evaluate(() => PG.diag().events.filter(e => e.type === 'visibility').length)).toBe(2);
});
for (const t of [4, 20]) test(`battle picture at ${t} s @visual`, async ({ page }) => { await open(page, `?dense=1&auto=1&freeze=${t}`); await page.waitForTimeout(800); await expect(page).toHaveScreenshot(`dense-${t}.png`); });
for (const id of ['A01', 'B06']) test(`real battle ${id} runs in both scenes`, async ({ page }, info) => {
  const e = []; page.on('pageerror', x => e.push(x.message)); page.on('console', m => { if (m.type() === 'error') e.push(m.text()); }); errors.set(page, e);
  await page.goto(`?tour=${id}&plan=${id[0] === 'A' ? 'control' : 'siege'}&probe=1&sw=0`); await page.waitForFunction(() => { const s = window.PG && PG.state ? JSON.parse(PG.state) : {}; return s.screen === 'BATTLE' && s.clock > 9; }, null, { timeout: 55000 });
  await page.screenshot({ path: info.outputPath(id + '.png') });
});
test('menus by touch, then a hidden page pauses the battle @layout', async ({ page }) => {
  await open(page, '?probe=1&sw=0&all=1'); const v = page.viewportSize(), st = () => page.evaluate(() => PG.state ? JSON.parse(PG.state) : {});
  for (const k of ['遠征', '舊戰役', '出征', 'B01', '迎戰']) { await expect.poll(async () => !!((await st()).buttons || {})[k], { timeout: 15000 }).toBe(true); await page.waitForTimeout(400); const q = (await st()).buttons[k]; await page.touchscreen.tap(q[0] * v.width, q[1] * v.height); }
  await expect.poll(async () => { const s = await st(); return s.screen === 'BATTLE' && s.clock > 1; }, { timeout: 20000 }).toBe(true);
  const c = (await st()).cells, sides = [Math.abs(c[1][0] - c[0][0]) * v.width, Math.abs(c[6][0] - c[5][0]) * v.width, Math.abs(c[5][1] - c[0][1]) * v.height]; console.log('cell size in points', v.width, sides.map(x => x.toFixed(1)).join(' ')); expect(Math.min(...sides)).toBeGreaterThanOrEqual(44);
  await page.evaluate(() => { Object.defineProperty(document, 'visibilityState', { value: 'hidden', configurable: true }); Object.defineProperty(document, 'hidden', { value: true, configurable: true }); document.dispatchEvent(new Event('visibilitychange')); window.dispatchEvent(new Event('blur')); });
  await page.waitForTimeout(600); await page.evaluate(() => { delete document.visibilityState; delete document.hidden; document.dispatchEvent(new Event('visibilitychange')); }); await page.waitForTimeout(400);
  const a = await st(); expect(a.screen).toBe('PAUSE'); await page.waitForTimeout(600); expect((await st()).clock).toBe(a.clock);
});
