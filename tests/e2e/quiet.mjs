// Import `test` from here, never from @playwright/test: every page starts silent. WebKit has no mute flag, and turning the volume
// down would still open the speakers, so the sound engine is kept asleep, as it is on a phone before the first touch.
import { test as base, expect } from '@playwright/test';
export const hush = () => {
  for (const n of ['AudioContext', 'webkitAudioContext']) { const A = window[n]; if (A) window[n] = class extends A { constructor(...a) { super(...a); super.suspend().catch(() => {}); } resume() { return Promise.resolve(); } }; }
  const play = HTMLMediaElement.prototype.play; HTMLMediaElement.prototype.play = function () { this.muted = true; return play.call(this); };
};
export const test = base.extend({ context: async ({ context }, use) => { await context.addInitScript(hush); await use(context); } });
export { expect };
