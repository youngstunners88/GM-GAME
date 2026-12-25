#!/usr/bin/env python3
"""Synthesize the saloon bar's two set-down sounds. Deterministic; needs numpy + ffmpeg:

    python3 tools/ep2_audio/synth_bar_props.py

  rifle_on_bar.ogg   0.8 s: the butt then the fore-end of a heavy rifle on a thick wooden bar, with a short metal rattle, no ring
  glass_on_bar.ogg   0.35 s: a small whiskey tumbler set down on wood
"""
from __future__ import annotations

import subprocess
import wave
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parents[2] / "src/episode2/extras/audio/town"


def modes(dur: float, rows: list[tuple[float, float, float]], rng: np.random.Generator) -> np.ndarray:
    t = np.arange(int(dur * SR)) / SR
    out = sum(a * np.sin(2 * np.pi * f * t + rng.uniform(0, 0.6)) * np.exp(-d * t) for f, a, d in rows)
    return out * np.minimum(1.0, t / 0.0008)


def noise(dur: float, decay: float, low: float, high: float, rng: np.random.Generator) -> np.ndarray:
    n = int(dur * SR)
    spec = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    spec *= (f > low) * (f < high)
    x = np.fft.irfft(spec, n)
    return x / np.abs(x).max() * np.exp(-np.arange(n) / SR / decay)


def mix(buf: np.ndarray, part: np.ndarray, at: float, level: float) -> None:
    i = int(at * SR)
    j = min(len(buf), i + len(part))
    buf[i:j] += level * part[: j - i]


def wood_hit(rng: np.random.Generator, pitch: float) -> np.ndarray:
    body = modes(0.4, [(78 * pitch, 1.0, 17), (142 * pitch, 0.8, 22), (236 * pitch, 0.5, 30), (415 * pitch, 0.28, 45),
                       (720 * pitch, 0.16, 70)], rng)
    mix(body, noise(0.09, 0.013, 250, 3200, rng), 0.0, 0.7)
    return body


def rifle(rng: np.random.Generator) -> np.ndarray:
    buf = np.zeros(int(0.8 * SR))
    mix(buf, wood_hit(rng, 1.0), 0.0, 1.0)
    mix(buf, wood_hit(rng, 1.22), 0.075, 0.62)
    for at, level in [(0.004, 0.30), (0.05, 0.16), (0.082, 0.24), (0.118, 0.13), (0.158, 0.07)]:      # lever and loading gate
        clack = modes(0.06, [(1850, 0.6, 95), (2900, 0.5, 120), (4350, 0.3, 160)], rng)
        mix(clack, noise(0.03, 0.005, 1800, 9000, rng), 0.0, 0.8)
        mix(buf, clack, at, level)
    mix(buf, noise(0.28, 0.07, 180, 1500, rng), 0.12, 0.10)                                         # the stock settling on the wood
    return buf


def glass(rng: np.random.Generator) -> np.ndarray:
    buf = np.zeros(int(0.35 * SR))
    for at, level in [(0.0, 1.0), (0.045, 0.35)]:
        mix(buf, modes(0.12, [(210, 0.8, 45), (390, 0.4, 60)], rng), at, 0.8 * level)
        mix(buf, modes(0.2, [(2650, 0.35, 38), (4700, 0.18, 55), (7100, 0.08, 80)], rng), at, 0.6 * level)
        mix(buf, noise(0.03, 0.005, 800, 7000, rng), at, 0.35 * level)
    return buf


def save(name: str, x: np.ndarray, peak: float) -> None:
    n = int(0.02 * SR)
    x[-n:] *= np.linspace(1.0, 0.0, n)
    pcm = (x / np.abs(x).max() * peak * 32767).astype(np.int16)
    wav = OUT / (name + ".wav")
    with wave.open(str(wav), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "5", "-map_metadata", "-1",
                    str(OUT / (name + ".ogg"))], check=True)
    wav.unlink()


if __name__ == "__main__":
    save("rifle_on_bar", rifle(np.random.default_rng(1886)), 0.89)
    save("glass_on_bar", glass(np.random.default_rng(1887)), 0.42)
