#!/usr/bin/env python3
"""Lil Blunt's call for his horse, from one generated take to mount_whistle.ogg: a few tongue clicks, then one soft low whistle under them.

  python3 tools/ep2_audio/build_mount_call.py take.mp3 [whistle_from_seconds]     # needs numpy + ffmpeg

The take: ElevenLabs sound generation (scripts/elevenlabs-client.mjs), 1.5 s, prompt influence 0.5, prompt:
  "A man clicks his tongue twice and then gives one short soft breathy human whistle to call his horse over, outdoors, dry and close,
   natural foley, low mellow pitch, not shrill, no music, no speech."
A whistle is nearly a pure tone. Loud and high it is heard as microphone feedback, so it stays under the clicks, low and breathy.
Check in the mix: tools/ep2_shots/auction_ride_audio.tscn + tools/ep2_audio/find_squeal.py must find nothing at the mount.
"""
import subprocess
import sys
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parents[2] / "src/episode2/extras/audio/horse/mount_whistle.ogg"
CLICKS_PEAK, WHISTLE_PEAK, BREATH = 0.55, 0.085, 0.05


def main() -> None:
    split = float(sys.argv[2]) if len(sys.argv) > 2 else 0.82
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", sys.argv[1], "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, "<f4").copy()
    x = x[int(0.08 * SR):int(1.36 * SR)]
    cut = int((split - 0.08) * SR)
    clicks, whistle = x[:cut], x[cut:]
    clicks *= CLICKS_PEAK / np.abs(clicks).max()
    level = np.convolve(np.abs(whistle), np.ones(882) / 882, "same")
    whistle *= WHISTLE_PEAK / np.abs(whistle).max()
    air = np.random.default_rng(7).standard_normal(len(whistle))
    air = np.convolve(air, np.hanning(9) / np.hanning(9).sum(), "same") - np.convolve(air, np.hanning(60) / np.hanning(60).sum(), "same")
    whistle += air / np.abs(air).max() * BREATH * level / level.max()
    y = np.concatenate([clicks, whistle])
    edge = int(0.01 * SR)
    y[:edge] *= np.linspace(0, 1, edge)
    y[-4 * edge:] *= np.linspace(1, 0, 4 * edge)
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", str(OUT)],
                   input=y.astype("<f4").tobytes(), check=True)
    print("wrote", OUT, "%.2f s" % (len(y) / SR))


if __name__ == "__main__":
    main()
