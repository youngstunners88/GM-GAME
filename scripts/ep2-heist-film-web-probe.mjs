// The auction heist film in the real web build: its first requests are refused, and it must still play when he steps into the hall.
//   node scripts/ep2-heist-film-web-probe.mjs [url]     (env: REFUSE=4 requests to refuse, PROBE_SHOT=<png> keeps the last frame)
import { readFileSync } from 'node:fs';
import { launch } from './lib/pw.mjs';
const url = process.argv[2] || 'http://localhost:8899/game/index.html';
const refuse = +(process.env.REFUSE || 4);
const driver = new URL('../tools/ep2_film/', import.meta.url);
const files = { 'heist_boot.gd': 'heist_film_web_boot.gd', 'heist_driver.gd': 'heist_film_web_driver.gd' };
let failed = 0;
const check = (label, ok, note = '') => { if (!ok) failed++; console.log(`[${ok ? 'PASS' : 'FAIL'}] ${label} ${note}`); };
const browser = await launch({ args: ['--autoplay-policy=no-user-gesture-required'] });
const page = await browser.newPage({ viewport: { width: 480, height: 270 } });
let requests = 0, picture = -1, cue = '';
await page.route('**/ep2_heist_film.{mp4,ogv}*', (r) => (++requests <= refuse ? r.fulfill({ status: 503, body: '' }) : r.continue()));
for (const [name, file] of Object.entries(files)) await page.route(`**/${name}`, (r) => r.fulfill({ body: readFileSync(new URL(file, driver)) }));
await page.route(url, async (r) => {
  const html = await (await r.fetch()).text();
  const load = Object.keys(files).map((n) => `engine.preloadFile('${n}','/tmp/${n}');`).join('');
  const body = html.replace('engine.startGame({', `${load}engine.startGame({'args':['--script','/tmp/heist_boot.gd'],`);
  if (body === html) throw new Error('index.html no longer starts the game with engine.startGame({');
  await r.fulfill({ contentType: 'text/html', body });
});
page.on('console', (m) => {
  const t = m.text();
  if (/\[HEIST\]|\[VIDEO\]|heist film|SCRIPT ERROR/.test(t)) console.log('  ', t.slice(0, 200));
  const at = t.match(/\[HEIST\] picture ([\d.]+)/);
  if (at) picture = +at[1];
  if (t.includes('[HEIST] cue')) cue = t;
});
const start = Date.now();
await page.goto(url);
while (picture < 4 && !cue.includes('missing') && Date.now() - start < 120000) await page.waitForTimeout(500);
check(`the film was asked for again after ${refuse} refused requests`, requests > refuse, `${requests} requests`);
check('it takes the screen when he steps through the doors', cue.includes('film on'), cue || 'no cue');
check('its picture moves', picture >= 4, `${picture} s`);
const shot = await page.screenshot(process.env.PROBE_SHOT ? { path: process.env.PROBE_SHOT } : {});
const colours = await page.evaluate(async (b64) => {
  const img = new Image(); img.src = 'data:image/png;base64,' + b64; await img.decode();
  const c = document.createElement('canvas'); c.width = 48; c.height = 27; const x = c.getContext('2d'); x.drawImage(img, 0, 0, 48, 27);
  const d = x.getImageData(0, 0, 48, 27).data, seen = new Set();
  for (let i = 0; i < d.length; i += 4) seen.add(`${d[i] >> 4},${d[i + 1] >> 4},${d[i + 2] >> 4}`);
  return seen.size;
}, shot.toString('base64'));
const video = await page.evaluate(() => { const v = document.querySelector('#ep2-film video'); return v ? `${v.videoWidth}x${v.videoHeight}` : ''; });
check('the browser plays it itself, at 720p', video === '1280x720', video || 'no <video>');
check('there is a picture on the screen, not black', colours > 40, `${colours} colours`);
await browser.close();
console.log(failed ? `HEIST_FILM_WEB: ${failed} FAIL` : `HEIST_FILM_WEB: ALL PASS (${((Date.now() - start) / 1000).toFixed(0)} s)`);
process.exit(failed ? 1 : 0);
