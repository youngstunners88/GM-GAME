#!/usr/bin/env python3
"""Lil Blunt's own footfalls, breath and tired lines -> src/episode2/extras/audio/stride/*.ogg (played by ep2_stride.gd).

  python3 tools/ep2_audio/build_stride.py <raw_dir>            generate missing raw takes, then slice/master all
  python3 tools/ep2_audio/build_stride.py <raw_dir> --slice    master from the raw takes only

ElevenLabs key from env ELEVENLABS_API, never printed. Needs numpy + ffmpeg."""
import json, os, subprocess, sys, urllib.request, wave
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "src/episode2/extras/audio/stride"
API = "https://api.elevenlabs.io/v1"
VOICE = "HMGfKwZCRujgXyRDUW0b"
SR = 44100

SURFACES = {
    "leaf": "a forest floor of dry leaves, twigs and soft soil",
    "dirt": "a dry packed dirt road",
    "wood": "hollow wooden boardwalk planks",
    "stone": "a gritty stone floor",
}
BREATH = {
    "pant_light": "A young man breathing a little hard through the mouth while jogging, close-up, steady in and out breaths, natural, no voice, no footsteps, no music",
    "pant_heavy": "A young man panting heavily, out of breath after a long hard run, close-up, fast open-mouth in and out breaths, natural, no words, no footsteps, no music",
}
LINES = {
    "tired_1": "[panting] Man... I've been running... forever.",
    "tired_2": "[panting] Whew... my legs... are filing a complaint.",
    "tired_3": "[panting] Who made this place... so big?",
    "tired_4": "[panting] I'm built for chilling... not for cardio.",
    "tired_5": "[panting] Can we... just walk... for a minute?",
    "tired_6": "[panting] Okay... okay... my lungs... want a word with me.",
    "rest_1": "[long tired sigh] Whew... okay. Let me catch my breath.",
    "rest_2": "[sighs] Man... that was a lot of running.",
    "rest_3": "[exhales deeply] Phew... walking is so underrated.",
    "rest_4": "[sighs] Yeah... strolling. Strolling is more my speed.",
    "sigh_1": "[long tired sigh] Haaah... whew.",
    "sigh_2": "[exhales deeply] Phewww...",
}
N_FALLS = 6
PEAK = {"walk": 0.5, "run": 0.85}


def post(url, payload, out):
    req = urllib.request.Request(url, data=json.dumps(payload).encode(), method="POST",
                                 headers={"xi-api-key": os.environ["ELEVENLABS_API"].strip(), "Content-Type": "application/json"})
    out.write_bytes(urllib.request.urlopen(req, timeout=120).read())
    print("generated", out.name)


def generate(raw):
    def sfx(name, text):
        if not (raw / f"{name}.mp3").exists():
            post(f"{API}/sound-generation?output_format=mp3_44100_128", {"text": text, "duration_seconds": 10, "prompt_influence": 0.6}, raw / f"{name}.mp3")
    for s, where in SURFACES.items():
        sfx(f"{s}_walk", f"One person walking at a steady relaxed pace in boots on {where}, close-up footsteps, clean separated steps, no other sounds")
        sfx(f"{s}_run", f"One person running fast in boots on {where}, close-up heavy footfalls, clean separated steps, no voice, no breathing")
    for name, text in BREATH.items():
        sfx(name, text)
    for name, text in LINES.items():
        if not (raw / f"{name}.mp3").exists():
            post(f"{API}/text-to-speech/{VOICE}?output_format=mp3_44100_128", {"text": text, "model_id": "eleven_v3", "voice_settings": {"stability": 0.5}}, raw / f"{name}.mp3")


def load(p):
    b = subprocess.run(["ffmpeg", "-v", "error", "-i", str(p), "-ac", "1", "-ar", str(SR), "-f", "s16le", "-"], check=True, capture_output=True).stdout
    return np.frombuffer(b, np.int16).astype(float) / 32768


def save(name, x):
    b = (np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-", "-map_metadata", "-1", "-fflags", "+bitexact",
                    "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "4", str(OUT / f"{name}.ogg")], input=b, check=True)


def highpass(x, hz):
    f = np.fft.rfft(x)
    k = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(f * (1 / (1 + (hz / np.maximum(k, 1e-3)) ** 4)), len(x))


def env(x, ms):
    n = int(SR * ms / 1000)
    return np.sqrt(np.convolve(x * x, np.ones(n) / n, "same"))


def cut(x, a, b, fade_in=0.004, fade_out=0.05):
    y = x[max(0, a):min(len(x), b)].copy()
    i, o = int(SR * fade_in), int(SR * fade_out)
    y[:i] *= np.linspace(0, 1, i)
    y[-o:] *= np.linspace(1, 0, o) ** 2
    return y


def falls(x, period, length):
    """Single footfalls: energy peaks at least most of a step apart, heel to scuff, the most typical ones first."""
    e = env(x, 90)
    gap = int(period * 0.72 * SR)
    peaks, m = [], e.copy()
    while len(peaks) < 40 and m.max() > 0.25 * np.percentile(e, 98):
        i = int(m.argmax())
        peaks.append(i)
        m[max(0, i - gap):i + gap] = 0
    lead = int(0.075 * SR)
    ok = [i for i in peaks if i - lead > 0 and i - lead + length * SR < len(x)]
    mid = np.median([e[i] for i in ok])
    ok.sort(key=lambda i: abs(np.log(e[i] / mid)))
    return [cut(x, i - lead, i - lead + int(length * SR)) for i in ok[:N_FALLS]]


def breaths(x, count):
    """One breath each: the quiet draw in, then the loud puff out."""
    e = env(x, 60)
    out, m = [], e.copy()
    while len(out) < count + 4 and m.max() > 0.3 * e.max():
        i = int(m.argmax())
        out.append(i)
        m[max(0, i - int(0.36 * SR)):i + int(0.36 * SR)] = 0
    ok = [i for i in out if i > 0.4 * SR and i + 0.28 * SR < len(x)]
    mid = np.median([e[i] for i in ok])
    ok.sort(key=lambda i: abs(np.log(e[i] / mid)))
    return [cut(x, i - int(0.36 * SR), i + int(0.24 * SR), 0.03, 0.07) for i in ok[:count]]


def main():
    raw = Path(sys.argv[1])
    raw.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    if "--slice" not in sys.argv:
        generate(raw)
    for s in SURFACES:
        for gait, period, length in (("walk", 0.52, 0.34), ("run", 0.30, 0.26)):
            takes = falls(highpass(load(raw / f"{s}_{gait}.mp3"), 60), period, length)
            assert len(takes) == N_FALLS, (s, gait, len(takes))
            loud = {"walk": 0.055, "run": 0.13}[gait]                 # one loudness for the gait on every surface: a run is ~7 dB over a walk
            for i, y in enumerate(takes, 1):
                y = y * loud / np.sqrt(np.mean(y * y))
                save(f"step_{s}_{gait}_{i}", np.tanh(y / PEAK[gait]) * PEAK[gait])
    for name in BREATH:
        takes = breaths(highpass(load(raw / f"{name}.mp3"), 90), 6)
        assert len(takes) == 6, (name, len(takes))
        for i, y in enumerate(takes, 1):
            save(f"{name}_{i}", np.tanh(y * 0.1 / np.sqrt(np.mean(y * y)) / 0.7) * 0.7)
    for name in LINES:
        x = load(raw / f"{name}.mp3")
        e = env(x, 40)
        on = np.where(e > 0.012 * e.max() + 0.001)[0]
        y = cut(x, on[0] - 2000, on[-1] + 4000, 0.01, 0.08)
        loud = env(y, 400)
        y = y * 0.16 / np.percentile(loud, 90)
        save(name, np.tanh(y / 0.9) * 0.9)
    files = sorted(OUT.glob("*.ogg"))
    print(f"{len(files)} files, {sum(f.stat().st_size for f in files)} bytes")


if __name__ == "__main__":
    main()
