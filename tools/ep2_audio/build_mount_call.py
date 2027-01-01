#!/usr/bin/env python3
"""Lil Blunt's call for his horse, from one generated take to mount_whistle.wav: a loud two-finger whistle that swoops up, then falls.

  python3 tools/ep2_audio/build_mount_call.py take.mp3     # needs numpy + ffmpeg

The take: ElevenLabs sound generation (scripts/elevenlabs-client.mjs), 1.6 s, prompt influence 0.6, prompt:
  "A man whistles loudly with his fingers to call his horse: one short whistle, then one longer whistle that swoops up and falls, dry
   outdoor recording, powerful and breathy, no music, no voices."
A whistle held on one pitch is heard as microphone feedback. Pick a take that keeps moving: this refuses one that stays within 15 Hz
for longer than HOLD_MAX seconds.
"""
import subprocess
import sys
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parents[2] / "src/episode2/extras/audio/horse/mount_whistle.wav"
LENGTH, RMS_DB, PEAK, BREATH, HOLD_MAX = 1.28, -13.0, 0.85, 0.16, 0.2


def longest_hold(x: np.ndarray) -> float:
    n, hop = 4096, 882
    freq = np.fft.rfftfreq(n * 4, 1 / SR)
    best = run = 0
    last = -1e9
    for i in range(0, len(x) - n, hop):
        w = x[i:i + n]
        f = freq[np.abs(np.fft.rfft(w * np.hanning(n), n * 4)).argmax()]
        loud = np.sqrt((w ** 2).mean()) > 0.1 * np.sqrt((x ** 2).mean())
        if loud and abs(f - last) < 15:
            run += 1
        else:
            run, last = 0, f
        best = max(best, run)
    return best * hop / SR


def main() -> None:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", sys.argv[1], "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, "<f4")[:int(LENGTH * SR)].copy()
    hold = longest_hold(x)
    if hold > HOLD_MAX:
        sys.exit("this take holds one pitch for %.2f s: it will sound like feedback" % hold)
    level = np.sqrt(np.convolve(x ** 2, np.ones(882) / 882, "same"))
    air = np.random.default_rng(7).standard_normal(len(x))
    air = np.convolve(air, np.hanning(9) / np.hanning(9).sum(), "same") - np.convolve(air, np.hanning(60) / np.hanning(60).sum(), "same")
    y = x + air / air.std() * BREATH * level
    y *= 10 ** (RMS_DB / 20) / np.sqrt((y[:int(1.1 * SR)] ** 2).mean())
    y = PEAK * np.tanh(y / PEAK)
    edge = int(0.01 * SR)
    y[:edge] *= np.linspace(0, 1, edge)
    y[-4 * edge:] *= np.linspace(1, 0, 4 * edge)
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "pcm_s16le", str(OUT)],
                   input=y.astype("<f4").tobytes(), check=True)
    print("wrote", OUT, "%.2f s, longest held pitch %.2f s" % (len(y) / SR, hold))


if __name__ == "__main__":
    main()
