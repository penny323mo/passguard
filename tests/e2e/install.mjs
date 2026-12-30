// install.mjs <url> <version> : in Safari's engine a first visit must end with the whole game stored for offline play (PG-REQ-239). Chrome does not show Safari's limit on large files.
import { webkit } from '@playwright/test'; import { mkdtempSync, rmSync } from 'node:fs'; import { tmpdir } from 'node:os'; import { hush } from './quiet.mjs';
const [url, want] = process.argv.slice(2), dir = mkdtempSync(`${process.env.PROFILE_DIR || tmpdir()}/pg-wk-`); let good = false, note = '';
const c = await webkit.launchPersistentContext(dir, { headless: true, viewport: { width: 669, height: 951 }, hasTouch: true });
try {
  await c.addInitScript(hush); const p = await c.newPage(); await p.goto(url); await p.waitForFunction(() => window.__ready === true, null, { timeout: 180000 });
  const [state, version] = await p.evaluate(async () => [PG.log.offline, await PG.active()]); note = `${state} ${version}`; good = state === 'ready' && !!version && (!want || version.startsWith(want + '.'));
} catch (e) { note = e.message; }
await c.close(); rmSync(dir, { recursive: true, force: true }); console.log(good ? 'PASS' : 'FAIL', 'webkit-install', note); process.exit(good ? 0 : 1);
