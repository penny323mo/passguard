// Emulated phones in desktop browser engines. Results show function and compatibility only; they are never iPhone results.
import { defineConfig } from '@playwright/test';
const url = process.env.PG_URL || 'http://127.0.0.1:8123/passguard/', phone = { isMobile: true, hasTouch: true, deviceScaleFactor: 1 };
const chrome = { browserName: 'chromium', launchOptions: { args: ['--use-angle=metal', '--ignore-gpu-blocklist', '--mute-audio'] } }, webkit = { browserName: 'webkit' };
const P = { phone: { width: 402, height: 874 }, inner: { width: 626, height: 819 }, small: { width: 375, height: 667 } };
export default defineConfig({
  testDir: '.', timeout: 60000, workers: +(process.env.WORKERS || 2), fullyParallel: true, retries: 0, reporter: [['list'], ['json', { outputFile: process.env.REPORT || 'test-results/report.json' }]],
  snapshotPathTemplate: '{testDir}/baseline/{projectName}-{arg}{ext}', expect: { toHaveScreenshot: { maxDiffPixelRatio: 0.03, threshold: 0.25 } }, use: { baseURL: url, ...phone },
  projects: [
    { name: 'chromium-phone', use: { ...chrome, viewport: P.phone } }, { name: 'chromium-inner', use: { ...chrome, viewport: P.inner }, grep: /@layout|@visual/ },
    { name: 'webkit-phone', use: { ...webkit, viewport: P.phone } }, { name: 'webkit-inner', use: { ...webkit, viewport: P.inner }, grep: /@layout|@visual/ }, { name: 'webkit-small', use: { ...webkit, viewport: P.small }, grep: /@layout/ },
  ],
});
