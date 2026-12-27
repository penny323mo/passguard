// The only way tests and tools start Chrome: always muted, whatever the caller asks for.
import { createRequire } from 'node:module';
const pp = createRequire(new URL('../backend/package.json', import.meta.url))('puppeteer-core');
export default { launch: (o = {}) => pp.launch({ ...o, args: [...(o.args || []), '--mute-audio'] }) };
