// How smooth is a cut into a film in the real web build? Runs tools/ep2_perf/film_cut_probe.gd inside it and prints its FILMCUT line.
//   node scripts/ep2-film-cut-web-probe.mjs cart|heist [url] [seconds of film] [skip=<s>]     (env: PROBE_CSV=<file> keeps every frame)
import { readFileSync, writeFileSync } from 'node:fs';
import { launch } from './lib/pw.mjs';
const cut = process.argv[2] || 'cart';
const url = process.argv[3] || 'http://localhost:8899/game/index.html';
const secs = process.argv[4] || '14';
const more = process.argv.slice(5).map((a) => `,'${a}'`).join('');
const files = { 'cut_boot.gd': `extends SceneTree
func _initialize() -> void:
	await process_frame
	var n: Node = (load("/tmp/cut_probe.gd") as GDScript).new()
	n.web_start = true
	root.add_child(n)
`, 'cut_probe.gd': readFileSync(new URL('../tools/ep2_perf/film_cut_probe.gd', import.meta.url), 'utf8') };
const browser = await launch({ args: ['--autoplay-policy=no-user-gesture-required'] });
const page = await browser.newPage({ viewport: { width: 480, height: 270 } });
for (const [name, body] of Object.entries(files)) await page.route(`**/${name}`, (r) => r.fulfill({ body }));
await page.route(url, async (r) => {
  const html = await (await r.fetch()).text();
  const load = Object.keys(files).map((n) => `engine.preloadFile('${n}','/tmp/${n}');`).join('');
  const body = html.replace('engine.startGame({', `${load}engine.startGame({'args':['--script','/tmp/cut_boot.gd','--','cut=${cut}','secs=${secs}'${more}],`);
  if (body === html) throw new Error('index.html no longer starts the game with engine.startGame({');
  await r.fulfill({ contentType: 'text/html', body });
});
let line = '';
const rows = [];
page.on('console', (m) => {
  const t = m.text();
  if (t.startsWith('CUTROW ')) { rows.push(t.slice(7)); return; }
  if (/FILMCUT|\[VIDEO\]|\[CUT\]|SCRIPT ERROR|Parse Error/.test(t)) console.log('  ', t.slice(0, 400));
  if (t.startsWith('FILMCUT')) line = t;
});
const start = Date.now();
await page.goto(url);
while (!line && Date.now() - start < 280000) await page.waitForTimeout(500);
await browser.close();
if (process.env.PROBE_CSV) writeFileSync(process.env.PROBE_CSV, rows.join('\n') + '\n');
console.log(line ? `FILM_CUT_WEB: measured in ${((Date.now() - start) / 1000).toFixed(0)} s` : 'FILM_CUT_WEB: no measurement');
process.exit(line ? 0 : 1);
