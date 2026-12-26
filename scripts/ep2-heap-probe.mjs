// The real memory of a web build: every growth of the 2 GB engine heap, every long recording decoded, every sound started.
//   node scripts/ep2-heap-probe.mjs <url> [seconds=60]
// A GM_HARNESS build (scripts/ep2-local-export.sh) opens rooms directly: ?ep2gate=skip&debug=beacon&playtest=dude | auction | day88_ridge
// The engine's own counter misses what the OGG decoder allocates, so judge by "heap", not by "static".
import { launch } from './lib/pw.mjs';
const [, , url, secs = '60'] = process.argv;
if (!url) { console.error('usage: node scripts/ep2-heap-probe.mjs <url> [seconds]'); process.exit(2); }
const browser = await launch({ args: ['--autoplay-policy=no-user-gesture-required'] });
const page = await browser.newPage({ viewport: { width: 480, height: 270 } });
await page.addInitScript(() => {
  const at = () => Math.round((performance.now() - t0) / 100) / 10, t0 = performance.now();
  const w = window.__heap = { mb: 0, grew: [], decoded: [], sounds: {}, plays: 0 };
  const grow = WebAssembly.Memory.prototype.grow;
  WebAssembly.Memory.prototype.grow = function (n) { const r = grow.call(this, n); w.mb = Math.round(this.buffer.byteLength / 1048576); w.grew.push([at(), w.mb]); return r; };
  const make = BaseAudioContext.prototype.createBuffer;
  BaseAudioContext.prototype.createBuffer = function (c, len, rate) { if (len > rate * 20) w.decoded.push([at(), Math.round(len / rate)]); return make.apply(this, arguments); };
  const start = AudioBufferSourceNode.prototype.start;
  AudioBufferSourceNode.prototype.start = function () { const d = this.buffer ? this.buffer.duration.toFixed(2) : '?'; w.sounds[d] = (w.sounds[d] || 0) + 1; w.plays++; return start.apply(this, arguments); };
  addEventListener('message', (e) => { if (e.data && e.data.type === 'gm') window.__gm = e.data.value; });
});
let dead = '';
page.on('console', (m) => { if (/Cannot enlarge|Out of memory|Aborted/.test(m.text())) dead ||= m.text().slice(0, 160); });
page.on('pageerror', (e) => { dead ||= String(e).slice(0, 160); });
await page.goto(url);
const from = Date.now();
while (Date.now() - from < Number(secs) * 1000 && !dead) {
  await page.waitForTimeout(5000);
  const s = await page.evaluate(() => ({ mb: window.__heap.mb, plays: window.__heap.plays, stat: window.__gm && window.__gm.mem_mb }));
  console.log(`${Math.round((Date.now() - from) / 1000)}s  heap ${s.mb} MB  static ${s.stat ?? '-'} MB  sounds started ${s.plays}`);
}
const w = await page.evaluate(() => window.__heap);
console.log('heap grew  [s, MB]:', JSON.stringify(w.grew));
console.log('decoded    [s, length s]:', JSON.stringify(w.decoded));
console.log('most played [length s, times]:', JSON.stringify(Object.entries(w.sounds).sort((a, b) => b[1] - a[1]).slice(0, 15)));
console.log(dead ? `HEAP PROBE: DIED - ${dead}` : 'HEAP PROBE: alive');
await browser.close();
process.exit(dead ? 1 : 0);
