#!/usr/bin/env python3
"""Synthesize Lil Blunt's mount whistle (FIX THE SHIT 4 J12, founder 2026-12-14: "Lil Blunt should whistle when pressing E to mount
so that its clear why the horse stops drinking").

No whistle recording ships in the repo and no text-to-audio key is on this box, so, like the wildlife and river layers, it is built
from first principles: license-clean and deterministic (fixed seed), one command:

    python3 tools/ep2_audio/synth_mount_whistle.py      # needs numpy + ffmpeg

  mount_whistle.ogg   0.8 s one-shot: a short two-note call whistle through the lips - a quick rising "wheet" and a falling "whee-oo",
                      a little breath on each note, the way a man calls his horse over.

Streamed with the Episode 2 extras (src/episode2/extras/audio/horse/): the main pack has no margin. Every mount point plays it only when
the file exists, so before the pack mounts the horse still comes, only without the sound.
"""
from __future__ import annotations

import subprocess
import wave
from pathlib import Path

import numpy as np

SR = 44100
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "src/episode2/extras/audio/horse"


def note(f0: float, f1: float, dur: float, rng: np.random.Generator) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    k = t / dur
    freq = f0 + (f1 - f0) * (k * k * (3 - 2 * k))                      # an eased glide, as lips move
    freq *= 1.0 + 0.012 * np.sin(2 * np.pi * 6.0 * t)                    # a little vibrato
    phase = 2 * np.pi * np.cumsum(freq) / SR
    tone = np.sin(phase) + 0.08 * np.sin(2 * phase)
    env = np.minimum(1.0, t / 0.025) * np.minimum(1.0, (dur - t) / 0.06)
    env = np.clip(env, 0.0, 1.0) ** 1.2
    breath = rng.standard_normal(n)
    # breath: band-ish noise around the note (two one-pole stages)
    b = np.empty_like(breath)
    acc = 0.0
    a = np.exp(-2 * np.pi * 3000.0 / SR)
    for i, v in enumerate(breath):
        acc = a * acc + (1 - a) * v
        b[i] = v - acc
    return env * (0.85 * tone + 0.10 * b)


def main() -> None:
    rng = np.random.default_rng(1214)
    gap = np.zeros(int(0.06 * SR))
    sig = np.concatenate([note(1350.0, 2150.0, 0.22, rng), gap, note(2350.0, 1650.0, 0.38, rng), np.zeros(int(0.12 * SR))])
    sig = 0.7 * sig / np.max(np.abs(sig))
    OUT.mkdir(parents=True, exist_ok=True)
    wav = OUT / "mount_whistle.wav"
    with wave.open(str(wav), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((sig * 32767).astype(np.int16).tobytes())
    ogg = OUT / "mount_whistle.ogg"
    subprocess.run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", str(wav), "-ar", str(SR), "-ac", "1",
                    "-c:a", "libvorbis", "-q:a", "4", str(ogg)], check=True)
    wav.unlink()
    print("wrote", ogg, ogg.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
