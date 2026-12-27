#!/usr/bin/env node
// Times two story cuts in a gm_harness web export (GM_HARNESS=1 bash scripts/ep2-local-export.sh):
//   boss : Stage 3 boss dies -> film -> first runner frame
//   skip : cart leaves the mine -> film -> SPACE held to skip -> first playable hideout frame
// Prints the engine's own log lines on the page clock with the longest frame gaps and black spells between them.
// Software GL: compare two builds with it, never quote it as a player's machine.
//   node scripts/transition-timing-probe.mjs boss|skip <out-dir> [hold-at-seconds]
import fs from 'node:fs';
import { launch, newProfilePage } from './lib/pw.mjs';

const [scn, out = '.farm/transition-timing', holdAt = '2.2'] = process.argv.slice(2);
const url = process.env.GM_URL || 'http://localhost:8899/game/index.html';
const query = { boss: '?boss=3&bosskill=2&ep2probe=1&debug=beacon', skip: '?ep2=1&ep2gate=skip&ep2chamber=1&ep2probe=1&debug=beacon' }[scn];
if (!query) { console.error('usage: transition-timing-probe.mjs boss|skip <out-dir> [hold-at-seconds]'); process.exit(2); }
fs.mkdirSync(out, { recursive: true });
const browser = await launch();
const { page } = await newProfilePage(browser, 'desktop', { hooks: { lum: true }, dpr: 1, size: [480, 270] });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const now = () => page.evaluate(() => performance.now());
const seen = (src, after = 0) => page.evaluate(([s, a]) => window.__logT.find((e) => e[0] > a && new RegExp(s).test(e[1])) || null, [src, after]);
const wait = async (src, after, ms) => {
  for (const end = Date.now() + ms; Date.now() < end; await sleep(100)) { const e = await seen(src, after); if (e) return e[0]; }
  return null;
};
const marks = [];
const mark = (name, t) => { if (t == null) throw new Error(`never reached: ${name}`); marks.push([name, t]); console.log(`${(t / 1000).toFixed(2)}s  ${name}`); return t; };
let shots = 0;
const film = async (seconds) => { for (const end = Date.now() + seconds * 1000; Date.now() < end; await sleep(120)) {
  const t = Math.round(await now()); await page.screenshot({ path: `${out}/${scn}-${String(shots++).padStart(3, '0')}-${t}.jpg`, type: 'jpeg', quality: 60 }); } };
let failed = '';
try {
  await page.goto(url + query, { waitUntil: 'domcontentloaded' });
  if (scn === 'boss') {
    let t = 0;
    for (let i = 0; i < 6 && !t; i++) {
      const armed = await wait('bosskill armed', marks.at(-1)?.[1] || 0, 120000);
      if (armed == null) throw new Error('the boss was never armed');
      t = await wait('boss die\\(\\)', armed, 9000) || 0;
    }
    mark('boss dies', t || null);
    mark('film starts', await wait('\\[VIDEO\\] boss film starts', t, 60000));
    const go = mark('film over', await wait('->COVERING', t, 90000));
    await film(0.5);
    mark('reveal', await wait('->REVEALING', go, 90000));
    await sleep(1500);
  } else {
    const leg = mark('runner', await wait('leg start', 0, 150000));
    const chamber = mark('film', await wait('chamber beat=CINEMATIC', leg, 90000));
    await sleep(Number(holdAt) * 1000);
    await page.keyboard.down('Space');
    mark('SPACE down', await now());
    await Promise.all([film(12), wait('Ep2 film: finished', chamber, 12000).then(async (t) => { await page.keyboard.up('Space'); mark('skip taken', t); })]);
    mark('hideout', await wait('beat=(?!CINEMATIC)', chamber, 60000));
    await sleep(2500);
  }
} catch (e) { failed = e.message; }
const raw = await page.evaluate(() => ({ gaps: window.__fr.gaps, lum: window.__lum, logs: window.__logT }));
marks.push(['end', await now()]);
fs.writeFileSync(`${out}/${scn}.json`, JSON.stringify({ marks, ...raw }));
for (let i = 0; i + 1 < marks.length; i++) {
  const [name, a] = marks[i]; const b = marks[i + 1][1];
  const g = raw.gaps.filter(([t]) => t > a && t <= b).map(([, d]) => Math.round(d)).sort((x, y) => y - x);
  const l = raw.lum.filter(([t]) => t > a && t <= b);
  let black = 0; for (let k = 1; k < l.length; k++) if (l[k][1] < 0.03 && l[k - 1][1] < 0.03) black += l[k][0] - l[k - 1][0];
  console.log(`${name} -> ${marks[i + 1][0]}: ${((b - a) / 1000).toFixed(2)} s | worst gaps ${g.slice(0, 6).join(' ')} ms | frozen ${g.filter((d) => d > 120).reduce((s, d) => s + d, 0)} ms | black ${Math.round(black)} ms`);
}
for (const [t, s] of raw.logs) if (t > (marks[0]?.[1] ?? 0) - 100 && /\[TD\]|\[VIDEO\]|\[EP2\] (?!d=)/.test(s)) console.log(`   ${(t / 1000).toFixed(2)} ${s.slice(0, 170)}`);
await browser.close();
if (failed) { console.log(`FAILED: ${failed}`); process.exit(1); }
