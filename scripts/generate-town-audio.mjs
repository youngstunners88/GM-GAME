// Generate only the requested town cast and effects, then emit the game's resource bank.
// node scripts/generate-town-audio.mjs --plan
// node scripts/generate-town-audio.mjs --generate [--speakers rich,lil_blunt] [--sfx]
import { readFile, writeFile, mkdir } from 'node:fs/promises';
import { existsSync } from 'node:fs';
import { createHash } from 'node:crypto';
import { spawnSync } from 'node:child_process';

const config = JSON.parse(await readFile('assets/town-audio.json', 'utf8'));
const args = process.argv.slice(2);
const option = k => args.includes(k) ? args[args.indexOf(k) + 1] : '';
const speakers = new Set((option('--speakers') || Object.keys(config.voices).join(',')).split(','));
const work = 'work/town-voices/recordings';
const out = 'src/episode2/extras/audio/town';
// A voice may name its own folder: `out_dir` outside src/episode2/extras/ ships in the main web pack instead of the streamed
// extras pack (Logan, 2026-11-22: the extras pack had ~107 KB left under its 190 MiB gate, the main pack ~4 MB).
// A line may name its own `out_dir` too (Mike Dean's two licence lines, recorded late, ship in the main pack).
const lineOut = Object.fromEntries([...config.lines, ...(config.lines_pending_rerecord || []), ...config.sfx].filter(r => r.out_dir).map(r => [r.id, r.out_dir]));
const outFor = (speaker, id) => lineOut[id] || config.voices[speaker]?.out_dir || out;
// A line may carry its own `encode` ({rate, q}): the Grand Hotel's 24 lines (2026-12-15) are 16 kHz / q1 speech so they fit the main
// pack's margin. Lines without it keep the house encoding below (24 kHz / q2 voices, 44.1 kHz / q3 effects).
const lineEnc = Object.fromEntries([...config.lines, ...(config.lines_pending_rerecord || [])].filter(r => r.encode).map(r => [r.id, r.encode]));
await mkdir(work, { recursive: true });
// Raw production takes stay local and must never enter the playable pack.
await writeFile('work/town-voices/.gdignore', '');
await mkdir(out, { recursive: true });
const receiptPath = 'assets/town-audio-generated.json';
const receipts = existsSync(receiptPath) ? JSON.parse(await readFile(receiptPath, 'utf8')) : {};
const hash = x => createHash('sha256').update(JSON.stringify(x)).digest('hex');
const processingVersion = 2;
// A line with `made_with` was not spoken by the text-to-speech call (a sung take, tools/ep2_song/README.md): it is never recorded here,
// and its receipt names how it was made.
const madeSource = r => ({ text: r.text, speaker: r.speaker, made_with: r.made_with });
const candidates = config.lines.filter(r => speakers.has(r.speaker));
console.log(JSON.stringify({ lines: candidates.length, characters: candidates.reduce((n, r) => n + r.text.length, 0), pendingVoices: [...speakers].filter(k => !config.voices[k]?.voice_id), sfx: args.includes('--sfx') ? config.sfx.length : 0 }));

function run(command, argv) {
  const r = spawnSync(command, argv, { encoding: 'utf8' });
  if (r.status !== 0) throw new Error(`${command} failed: ${r.stderr?.slice(-400)}`);
  return r.stdout;
}
async function save(id, audio, source, effect = false) {
  const dir = outFor(source.speaker, id);
  await mkdir(dir, { recursive: true });
  const raw = `${work}/${id}.mp3`;
  if (audio) await writeFile(raw, Buffer.from(await new Response(audio).arrayBuffer()));
  await writeFile(`${raw}.source.json`, JSON.stringify(source));
  const enc = lineEnc[id] || {};
  // `encode.lufs` masters a line louder than the house -20 LUFS (a speaker who must carry across a room).
  // Keep the complete ambience loop. Normalize quiet foley before any onset trim.
  // `encode.pitch` lowers (<1) or raises a voice at its own speed: a giant from an ordinary take.
  const pitch = enc.pitch ? `aresample=44100,asetrate=${Math.round(44100 * enc.pitch)},atempo=${(1 / enc.pitch).toFixed(4)},aresample=44100,` : '';
  const filters = effect
    ? (source.loop ? 'highpass=f=70,loudnorm=I=-19:TP=-4:LRA=9,alimiter=limit=0.65:level=false:latency=true' : 'highpass=f=70,loudnorm=I=-19:TP=-4:LRA=9,silenceremove=start_periods=1:start_duration=0.001:start_threshold=-35dB,alimiter=limit=0.65:level=false:latency=true')
    : enc.lufs
      ? `silenceremove=start_periods=1:start_duration=0.015:start_threshold=-45dB,acompressor=threshold=-24dB:ratio=3:attack=5:release=120,loudnorm=I=${Number(enc.lufs)}:TP=-3.5:LRA=5,alimiter=limit=0.66:level=false:latency=true`
      : 'silenceremove=start_periods=1:start_duration=0.015:start_threshold=-45dB,loudnorm=I=-20:TP=-4:LRA=9,alimiter=limit=0.65:level=false:latency=true';
  run('ffmpeg', ['-y', '-v', 'error', '-i', raw, '-af', pitch + filters, '-ac', '1', '-ar', String(enc.rate || (effect ? 44100 : 24000)), '-c:a', 'libvorbis', '-q:a', String(enc.q ?? (effect ? 3 : 2)), `${dir}/${id}.ogg`]);
  const duration = Number(run('ffprobe', ['-v', 'error', '-show_entries', 'format=duration', '-of', 'default=nw=1:nk=1', `${dir}/${id}.ogg`]).trim());
  const probe = JSON.parse(run('ffprobe', ['-v', 'error', '-show_entries', 'stream=start_time', '-of', 'json', `${dir}/${id}.ogg`]));
  const startSeconds = Number(probe.streams[0].start_time || 0);
  const bytes = await readFile(`${dir}/${id}.ogg`);
  receipts[id] = { source_hash: hash(source), processing_version: processingVersion, sha256: createHash('sha256').update(bytes).digest('hex'), bytes: bytes.length, ...source, seconds: duration, start_seconds: startSeconds };
  await writeFile(receiptPath, JSON.stringify(receipts, null, 2) + '\n');
  console.log(`${id}: ${duration.toFixed(2)}s, ${bytes.length}B`);
}

if (args.includes('--generate')) {
  const { elevenlabs } = await import('./elevenlabs-client.mjs');
  for (const row of candidates) {
    if (row.made_with) {
      if (existsSync(`${work}/${row.id}.mp3`) && receipts[row.id]?.source_hash !== hash(madeSource(row))) await save(row.id, null, madeSource(row));
      continue;
    }
    const voice = config.voices[row.speaker];
    if (!voice?.voice_id) { console.log(`PENDING voice slot: ${row.id}`); continue; }
    // A voice may carry its own model and settings (Inferno keeps the model and delivery of his Episode 2 lines); the rest use the
    // manifest's model and the house settings, so their source hashes - and recordings - are unchanged.
    const model = voice.model_id || config.model_id;
    const vs = row.voice_settings || voice.voice_settings || {};
    const source = { text: row.text, speaker: row.speaker, voice_id: voice.voice_id, model_id: model };
    if (receipts[row.id]?.source_hash === hash(source)) {
      if (receipts[row.id]?.processing_version === processingVersion && existsSync(`${outFor(row.speaker, row.id)}/${row.id}.ogg`)) continue;
      if (existsSync(`${work}/${row.id}.mp3`)) { await save(row.id, null, source); continue; }
    }
    const cachedSource = `${work}/${row.id}.mp3.source.json`;
    if (existsSync(`${work}/${row.id}.mp3`) && existsSync(cachedSource) && hash(JSON.parse(await readFile(cachedSource, 'utf8'))) === hash(source)) {
      await save(row.id, null, source); continue;
    }
    const audio = await elevenlabs.textToSpeech.convert(voice.voice_id, { text: row.text, modelId: model, outputFormat: 'mp3_44100_128',
      voiceSettings: { stability: vs.stability ?? 0.55, similarityBoost: vs.similarity_boost ?? 0.8, style: vs.style, speed: vs.speed } });
    await save(row.id, audio, source);
  }
  if (args.includes('--sfx')) for (const row of config.sfx.filter(r => !option('--sfx-ids') || option('--sfx-ids').split(',').includes(r.id))) {
    const source = { prompt: row.prompt, seconds: row.seconds, loop: row.loop, model_id: 'eleven_text_to_sound_v2' };
    if (receipts[row.id]?.source_hash === hash(source) && receipts[row.id]?.processing_version === processingVersion && existsSync(`${outFor(null, row.id)}/${row.id}.ogg`)) continue;
    const raw = `${work}/${row.id}.mp3`;
    if (existsSync(`${raw}.source.json`) && hash(JSON.parse(await readFile(`${raw}.source.json`, 'utf8'))) === hash(source)) {
      await save(row.id, null, source, true);
      continue;
    }
    const audio = await elevenlabs.textToSoundEffects.convert({ text: row.prompt, durationSeconds: row.seconds, loop: row.loop, modelId: 'eleven_text_to_sound_v2', promptInfluence: 0.6 });
    await save(row.id, audio, source, true);
  }
}

const rows = Object.fromEntries(config.lines.map(r => {
  const expected = r.made_with ? madeSource(r) : { text: r.text, speaker: r.speaker, voice_id: config.voices[r.speaker]?.voice_id, model_id: config.voices[r.speaker]?.model_id || config.model_id };
  const ready = receipts[r.id]?.source_hash === hash(expected) && existsSync(`${outFor(r.speaker, r.id)}/${r.id}.ogg`);
  return [r.id, { speaker: r.speaker, text: r.text, seconds: ready ? receipts[r.id].seconds : 0, start_seconds: ready ? (receipts[r.id].start_seconds || 0) : 0, ready, path: `res://${outFor(r.speaker, r.id)}/${r.id}.ogg` }];
}));
const gd = `class_name Ep2TownVoiceBank\nextends RefCounted\n## Generated by scripts/generate-town-audio.mjs; source assets/town-audio.json.\nconst LINES: Dictionary = ${JSON.stringify(rows, null, '\t')}\nconst GREETINGS: Dictionary = ${JSON.stringify(config.greetings, null, '\t')}\n\nstatic func id_for(speaker: String, text: String) -> String:\n\tfor id in LINES:\n\t\tif LINES[id]["speaker"] == speaker and LINES[id]["text"] == text:\n\t\t\treturn str(id)\n\treturn ""\n\nstatic func seconds(id: String, fallback: float = 4.2) -> float:\n\t# Sequence speech using the engine stream duration; receipt seconds audit the encoded file.\n\tvar recording: AudioStream = stream(id)\n\treturn recording.get_length() + 0.25 if recording != null else fallback\n\nstatic func stream(id: String) -> AudioStream:\n\tif not LINES.has(id) or not LINES[id]["ready"]:\n\t\treturn null\n\tvar path: String = LINES[id]["path"]\n\treturn load(path) as AudioStream if ResourceLoader.exists(path) else null\n`;
await mkdir('src/episode2/audio', { recursive: true });
await writeFile('src/episode2/audio/town_voice_bank.gd', gd);
