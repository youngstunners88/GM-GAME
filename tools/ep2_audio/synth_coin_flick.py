#!/usr/bin/env python3
"""Synthesize the saloon coin flick: Lil Blunt flicks a quarter of a Bitcoin coin at the barman.

Deterministic (fixed seed), built from first principles, one command:

    python3 tools/ep2_audio/synth_coin_flick.py      # needs numpy + ffmpeg

  coin_flick.ogg   0.9 s: the thumb snap and the coin's ringing "ting" as it spins away
  coin_land.ogg    0.8 s: the coin hitting the wooden bar, a few bounces and the spin-down rattle

Streamed with the Episode 2 extras (src/episode2/extras/audio/town/); the game plays each only when the file exists.
"""
from __future__ import annotations

import subprocess
import wave
from pathlib import Path

import numpy as np

SR = 44100
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "src/episode2/extras/audio/town"
MODES = [(3150.0, 1.0, 9.0), (5480.0, 0.55, 14.0), (7920.0, 0.35, 20.0), (11300.0, 0.18, 30.0)]   # Hz, level, decay/s


def ring(dur: float, level: float, decay_mul: float, rng: np.random.Generator) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for f, a, d in MODES:
        f *= 1.0 + rng.uniform(-0.01, 0.01)
        out += a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-d * decay_mul * t)
    return level * out * np.minimum(1.0, t / 0.0015)


def click(dur: float, level: float, rng: np.random.Generator) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    return level * rng.standard_normal(n) * np.exp(-t / 0.004)


def thud(dur: float, level: float) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    return level * np.sin(2 * np.pi * 180.0 * t) * np.exp(-t / 0.02)


def mix_at(buf: np.ndarray, part: np.ndarray, at: float) -> None:
    i = int(at * SR)
    j = min(len(buf), i + len(part))
    buf[i:j] += part[: j - i]


def flick(rng: np.random.Generator) -> np.ndarray:
    buf = np.zeros(int(0.9 * SR))
    mix_at(buf, click(0.05, 0.5, rng), 0.0)                          # the thumb snap
    r = ring(0.9, 0.55, 0.6, rng)
    t = np.arange(len(r)) / SR
    r *= 0.75 + 0.25 * np.sin(2 * np.pi * 14.0 * t)                  # the spin's shimmer
    mix_at(buf, r, 0.01)
    return buf


def land(rng: np.random.Generator) -> np.ndarray:
    buf = np.zeros(int(0.8 * SR))
    at, lvl = 0.0, 0.9
    for _ in range(4):                                                # bounces, each closer and quieter
        mix_at(buf, thud(0.06, 0.5 * lvl) + click(0.06, 0.3 * lvl, rng), at)
        mix_at(buf, ring(0.4, 0.45 * lvl, 1.6, rng), at)
        at += 0.09 * lvl
        lvl *= 0.55
    n = int(0.35 * SR)                                                # the spin-down rattle, speeding up
    t = np.arange(n) / SR
    rate = 18.0 + 60.0 * (t / 0.35) ** 2
    pulses = (np.sin(2 * np.pi * np.cumsum(rate) / SR) > 0.97).astype(float)
    rattle = np.convolve(pulses, ring(0.03, 0.25, 3.0, rng))[:n] * np.linspace(1.0, 0.2, n)
    mix_at(buf, rattle, at)
    return buf


def write(name: str, data: np.ndarray) -> None:
    data = data / max(1e-6, np.abs(data).max()) * 0.8
    pcm = (data * 32767).astype(np.int16)
    tmp = OUT / (name + ".wav")
    with wave.open(str(tmp), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(tmp), "-c:a", "libvorbis", "-q:a", "4",
                    str(OUT / (name + ".ogg"))], check=True)
    tmp.unlink()
    print("wrote", OUT / (name + ".ogg"))


def main() -> None:
    rng = np.random.default_rng(1874)
    write("coin_flick", flick(rng))
    write("coin_land", land(rng))


if __name__ == "__main__":
    main()
