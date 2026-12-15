#!/usr/bin/env python3
"""Synthesize the Grand Hotel's sounds (FIX THE SHIT 4 J4, founder 2026-12-14: women at the windows who whistle and call to Lil Blunt,
a receptionist at the desk).

No recordings of these ship in the repo and no text-to-audio key is on this box, so they are built from first principles like the
mount whistle (tools/ep2_audio/synth_mount_whistle.py): license-clean and deterministic (fixed seed), one command:

    python3 tools/ep2_audio/synth_hotel_calls.py      # needs numpy + ffmpeg

  hotel_whistle_0/1/2.ogg  ~0.9 s: the classic two-part wolf whistle - a quick rising "wheet" then a long glide up and down -
                           one pitch per window woman, so the three are not one sound
  hotel_kiss.ogg           0.25 s: a blown kiss - a soft lip smack with a little breath
  hotel_bell.ogg           1.6 s: the brass desk bell, struck once (inharmonic partials ringing down)

Streamed with the Episode 2 extras (src/episode2/extras/audio/town/). Every player of them checks the file exists first.
The women's SPOKEN lines are not recorded here (no voice key in the cloud session): see STATUS.md, J4.
"""
from __future__ import annotations

import subprocess
import wave
from pathlib import Path

import numpy as np

SR = 44100
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "src/episode2/extras/audio/town"


def _hp_noise(n: int, rng: np.random.Generator, fc: float) -> np.ndarray:
    v = rng.standard_normal(n)
    out = np.empty_like(v)
    acc = 0.0
    a = np.exp(-2 * np.pi * fc / SR)
    for i, x in enumerate(v):
        acc = a * acc + (1 - a) * x
        out[i] = x - acc
    return out


def glide(points: list[tuple[float, float]], rng: np.random.Generator) -> np.ndarray:
    """A whistle following (time, Hz) breakpoints, eased between them, with breath and a little vibrato."""
    dur = points[-1][0]
    n = int(dur * SR)
    t = np.arange(n) / SR
    freq = np.interp(t, [p[0] for p in points], [p[1] for p in points])
    freq *= 1.0 + 0.01 * np.sin(2 * np.pi * 5.5 * t)
    phase = 2 * np.pi * np.cumsum(freq) / SR
    tone = np.sin(phase) + 0.06 * np.sin(2 * phase)
    env = np.clip(np.minimum(t / 0.03, (dur - t) / 0.09), 0.0, 1.0) ** 1.3
    return env * (0.85 * tone + 0.08 * _hp_noise(n, rng, 3000.0))


def wolf(k: float, rng: np.random.Generator) -> np.ndarray:
    a = glide([(0.0, 1050 * k), (0.16, 2450 * k), (0.2, 2500 * k)], rng)
    b = glide([(0.0, 1250 * k), (0.2, 2700 * k), (0.32, 2650 * k), (0.62, 900 * k)], rng)
    return np.concatenate([a, np.zeros(int(0.09 * SR)), b, np.zeros(int(0.08 * SR))])


def kiss(rng: np.random.Generator) -> np.ndarray:
    n = int(0.25 * SR)
    t = np.arange(n) / SR
    smack = np.exp(-t / 0.006) * np.sin(2 * np.pi * 900 * t) * (t < 0.04)
    pop = np.exp(-np.maximum(t - 0.035, 0) / 0.01) * (t > 0.035) * _hp_noise(n, rng, 1800.0)
    air = 0.25 * np.exp(-np.maximum(t - 0.04, 0) / 0.06) * (t > 0.04) * _hp_noise(n, rng, 4000.0)
    return smack + 0.6 * pop + air


def bell() -> np.ndarray:
    n = int(1.6 * SR)
    t = np.arange(n) / SR
    sig = np.zeros(n)
    for ratio, amp, dec in ((1.0, 1.0, 0.9), (2.76, 0.5, 0.5), (5.4, 0.28, 0.25), (8.93, 0.14, 0.12), (13.3, 0.06, 0.06)):
        sig += amp * np.exp(-t / dec) * np.sin(2 * np.pi * 2350.0 * ratio * t)
    return sig * np.minimum(1.0, t / 0.0015)


def write(name: str, sig: np.ndarray) -> None:
    sig = 0.7 * sig / np.max(np.abs(sig))
    wav = OUT / (name + ".wav")
    with wave.open(str(wav), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((sig * 32767).astype(np.int16).tobytes())
    ogg = OUT / (name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", str(wav), "-ar", str(SR), "-ac", "1",
                    "-c:a", "libvorbis", "-q:a", "3", str(ogg)], check=True)
    wav.unlink()
    print("wrote", ogg, ogg.stat().st_size, "bytes")


def main() -> None:
    rng = np.random.default_rng(1214)
    OUT.mkdir(parents=True, exist_ok=True)
    for i, k in enumerate((1.0, 1.12, 0.92)):
        write("hotel_whistle_%d" % i, wolf(k, rng))
    write("hotel_kiss", kiss(rng))
    write("hotel_bell", bell())


if __name__ == "__main__":
    main()
