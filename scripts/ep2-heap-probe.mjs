// The real memory and the real frame gaps of a web build, played by a scripted player.
//   node scripts/ep2-heap-probe.mjs <url> [seconds=60] [--still] [--no-draw] [--fps-limit ms=250]
// --no-draw skips the picture, so a machine without a graphics card runs the engine at full speed: the way to find a slow leak.
// Leave it out to measure long frames.
// A GM_HARNESS build (scripts/ep2-local-export.sh) opens rooms directly: ?ep2gate=skip&debug=beacon&playtest=dude | auction | day88_ridge
// heap = what the browser gave the engine (grows in big steps, the engine dies at 2048 MB)
// used = highest 64 KB block the engine has ever written: it moves long before the heap does, so judge a leak by it
// static = the engine's own counter; it misses what the OGG decoder allocates
import { launch } from './lib/pw.mjs';
const argv = process.argv.slice(2), still = argv.includes('--still'), noDraw = argv.includes('--no-draw');
const li = argv.indexOf('--fps-limit'), limit = li >= 0 ? Number(argv[li + 1]) : 250;
const [url, secs = '60'] = argv.filter((a, i) => !a.startsWith('--') && (li < 0 || i !== li + 1));
if (!url) { console.error('usage: node scripts/ep2-heap-probe.mjs <url> [seconds] [--still] [--no-draw] [--fps-limit ms]'); process.exit(2); }
const browser = await launch({ args: ['--autoplay-policy=no-user-gesture-required'] });
const page = await browser.newPage({ viewport: { width: 480, height: 270 } });
await page.addInitScript(({ limit, noDraw }) => {
  const t0 = performance.now(), at = () => Math.round((performance.now() - t0) / 100) / 10;
  const w = window.__heap = { mb: 0, mem: null, grew: [], decoded: [], sounds: {}, plays: 0, frames: 0, gaps: [], links: 0, programs: [] };
  const inst = WebAssembly.instantiate, stream = WebAssembly.instantiateStreaming;
  const keep = (r) => { const e = (r.instance || r).exports; w.mem = Object.values(e).find((x) => x instanceof WebAssembly.Memory) || w.mem; return r; };
  WebAssembly.instantiate = (...a) => inst.apply(WebAssembly, a).then(keep);
  if (stream) WebAssembly.instantiateStreaming = (...a) => stream.apply(WebAssembly, a).then(keep);
  const grow = WebAssembly.Memory.prototype.grow;
  WebAssembly.Memory.prototype.grow = function (n) { const r = grow.call(this, n); w.mem = this; w.grew.push([at(), Math.round(this.buffer.byteLength / 1048576)]); return r; };
  w.used = () => {
    if (!w.mem) return 0;
    const b = new BigUint64Array(w.mem.buffer);
    for (let i = b.length - 8192; i > 0; i -= 8192) for (let j = 0; j < 8192; j += 16) if (b[i + j]) return Math.round((i + 8192) / 13107.2) / 10;
    return 0;
  };
  const make = BaseAudioContext.prototype.createBuffer;
  BaseAudioContext.prototype.createBuffer = function (c, len, rate) { if (len > rate * 20) w.decoded.push([at(), Math.round(len / rate)]); return make.apply(this, arguments); };
  const start = AudioBufferSourceNode.prototype.start;
  AudioBufferSourceNode.prototype.start = function () { const d = this.buffer ? this.buffer.duration.toFixed(2) : '?'; w.sounds[d] = (w.sounds[d] || 0) + 1; w.plays++; return start.apply(this, arguments); };
  const link = WebGL2RenderingContext.prototype.linkProgram;
  WebGL2RenderingContext.prototype.linkProgram = function (p) {
    w.links++;
    const src = this.getShaderSource(this.getAttachedShaders(p)[1]) || '';
    let h = 0; const body = src.replace(/#define .*/g, ''); for (let i = 0; i < body.length; i += 7) h = (h * 31 + body.charCodeAt(i)) | 0;
    w.programs.push([at(), (h >>> 0).toString(36), (src.match(/#define [A-Z_0-9]+/g) || []).slice(0, 60).map((d) => d.slice(8)).filter((d) => !/^(M_|SHADER|USE_GLES|MAX_|FLAGS|INSTANCE_|SCENE_|LIGHT_|GEOMETRY)/.test(d)).join(' ')]);
    return link.call(this, p);
  };
  if (noDraw) for (const f of ['drawElements', 'drawArrays', 'drawElementsInstanced', 'drawArraysInstanced']) WebGL2RenderingContext.prototype[f] = () => {};
  let last = performance.now(), seen = 0;
  const tick = () => { const n = performance.now(); w.frames++; if (n - last > limit) w.gaps.push([at(), Math.round(n - last), w.links - seen, w.decoded.length]); last = n; seen = w.links; requestAnimationFrame(tick); };
  requestAnimationFrame(tick);
  addEventListener('message', (e) => { if (e.data && e.data.type === 'gm') window.__gm = e.data.value; });
}, { limit, noDraw });
let dead = '';
const errors = {}, marks = [];
page.on('console', (m) => {
  const t = m.text();
  if (/Cannot enlarge|Out of memory|Aborted/.test(t)) dead ||= t.slice(0, 160);
  if (/\[Touch\] profile|\[EP2\] extras|\[TD\] REVEALING/.test(t)) page.evaluate(() => performance.now()).then((n) => marks.push([Math.round(n / 100) / 10, t.replace(/ \(state.*/, '').slice(0, 60)])).catch(() => {});
  if (/ERROR:/.test(t)) errors[t.slice(0, 160)] = (errors[t.slice(0, 160)] || 0) + 1;
});
page.on('pageerror', (e) => { dead ||= String(e).slice(0, 160); });
await page.goto(url);
const from = Date.now();
if (process.env.PROBE_LOG) page.on('console', (m) => { if (new RegExp(process.env.PROBE_LOG).test(m.text())) console.log('  log', m.text().slice(0, 220)); });
let lap = 0, prev = 0;
while (Date.now() - from < Number(secs) * 1000 && !dead) {
  if (still || Date.now() - from < 25000) await page.waitForTimeout(5000);
  else {
    const dir = lap % 4 === 3 ? 's' : 'w';
    await page.keyboard.down(dir);
    if (lap % 2) await page.keyboard.down('Shift');
    for (let i = 0; i < 5; i++) { await page.mouse.move(140 + 50 * i, 130 + 6 * (lap % 5)); await page.mouse.down(); await page.waitForTimeout(700); await page.mouse.up(); await page.waitForTimeout(300); }
    await page.keyboard.up(dir); await page.keyboard.up('Shift');
    await page.keyboard.press(lap % 3 ? 'e' : 'r');
    lap++;
  }
  const s = await page.evaluate(() => ({ mb: window.__heap.mem ? Math.round(window.__heap.mem.buffer.byteLength / 1048576) : 0, used: window.__heap.used(), plays: window.__heap.plays, frames: window.__heap.frames, stat: window.__gm && window.__gm.mem_mb }));
  console.log(`${Math.round((Date.now() - from) / 1000)}s  heap ${s.mb} MB  used ${s.used} MB  static ${s.stat ?? '-'} MB  sounds ${s.plays}  frames ${s.frames - prev}`);
  prev = s.frames;
}
const w = await page.evaluate(() => { const { mem, used, programs, ...rest } = window.__heap; return rest; });
console.log('heap grew  [s, MB]:', JSON.stringify(w.grew));
console.log('decoded    [s, length s]:', JSON.stringify(w.decoded));
console.log(`frames over ${limit} ms [s, ms, shaders linked, songs decoded so far]:`, JSON.stringify(w.gaps));
console.log('in his hands from [s]:', JSON.stringify(marks));
console.log('most played [length s, times]:', JSON.stringify(Object.entries(w.sounds).sort((a, b) => b[1] - a[1]).slice(0, 15)));
console.log('errors:', JSON.stringify(errors));
if (process.env.PROBE_SHADERS) (await import('node:fs')).writeFileSync(process.env.PROBE_SHADERS, JSON.stringify(await page.evaluate(() => window.__heap.programs)));   // [s, code hash, switches] of every shader linked
if (process.env.PROBE_SHOT) await page.screenshot({ path: process.env.PROBE_SHOT });
console.log(dead ? `HEAP PROBE: DIED - ${dead}` : 'HEAP PROBE: alive');
await browser.close();
process.exit(dead ? 1 : 0);
