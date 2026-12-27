// Also: a refused mouse lock is not an error, and a local build sends no reports.
// The panel that replaces a dead picture: silent after an error the engine survives, shown after a real engine stop, and its button reloads.
//   node scripts/ep2-crash-guard-probe.mjs [url]
// The stop is real: a RuntimeError inside a frame, which is how a full memory ends. It leaves the engine without a next frame.
import { launch } from './lib/pw.mjs';
const url = process.argv[2] || 'http://localhost:8899/game/index.html';
let failed = 0;
const check = (label, ok, note = '') => { if (!ok) failed++; console.log(`[${ok ? 'PASS' : 'FAIL'}] ${label} ${note}`); };
const browser = await launch();
const page = await browser.newPage({ viewport: { width: 640, height: 360 } });
const reports = [];
page.on('request', (r) => { if (/sentry/i.test(new URL(r.url()).hostname)) reports.push(new URL(r.url()).hostname); });
await page.goto(url);
await page.waitForFunction(() => window.__lbGuard, null, { timeout: 60000 });
await page.waitForTimeout(6000);
const shown = () => page.evaluate(() => !!document.getElementById('lb-crash-guard'));
check('a local build sends no crash reports', reports.length === 0 && await page.evaluate(() => !window.__lbSentry && !window.Sentry), reports.join(' '));
// A canvas outside its page is refused the mouse lock with the same error a player's browser gives.
const refused = await page.evaluate(async () => {
  let loud = 0;
  const count = () => loud++;
  addEventListener('unhandledrejection', count);
  const canvas = document.getElementById('canvas'), home = canvas.parentNode, next = canvas.nextSibling;
  canvas.remove();
  const asked = canvas.requestPointerLock();
  canvas.requestPointerLock();
  home.insertBefore(canvas, next);
  const name = await Promise.resolve(asked).then(() => 'granted', (e) => e.name);
  await new Promise((done) => setTimeout(done, 500));
  removeEventListener('unhandledrejection', count);
  return { name, loud };
});
check('a refused mouse lock is not an error', refused.name === 'WrongDocumentError' && refused.loud === 0, JSON.stringify(refused));
await page.evaluate(() => dispatchEvent(new ErrorEvent('error', { error: new WebAssembly.RuntimeError('survived') })));
await page.waitForTimeout(3500);
check('an error the engine survives shows nothing', !(await shown()));
await page.evaluate(() => dispatchEvent(new ErrorEvent('error', { error: new TypeError('someone else') })));
await page.waitForTimeout(500);
check('an error of another script shows nothing', !(await shown()));
await page.evaluate(() => { WebGL2RenderingContext.prototype.clear = () => { throw new WebAssembly.RuntimeError('memory access out of bounds'); }; });
await page.waitForFunction(() => document.getElementById('lb-crash-guard'), null, { timeout: 15000 }).catch(() => {});
check('a stopped engine shows the panel', await shown());
if (process.env.PROBE_SHOT) await page.screenshot({ path: process.env.PROBE_SHOT });
if (await shown()) {
  await Promise.all([page.waitForNavigation({ timeout: 20000 }), page.click('#lb-crash-guard button')]);
  await page.waitForFunction(() => window.__lbGuard, null, { timeout: 60000 }).catch(() => {});
  check('its button starts the game again', await page.evaluate(() => !!window.__lbGuard && !document.getElementById('lb-crash-guard')));
}
await browser.close();
console.log(failed ? `CRASH_GUARD: ${failed} FAIL` : 'CRASH_GUARD: ALL PASS');
process.exit(failed ? 1 : 0);
