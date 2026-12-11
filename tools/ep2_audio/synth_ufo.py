#!/usr/bin/env python3
"""Synthesize the UFO-abduction gag's sounds (founder 2026-12-11: the cow taken up by a UFO on the way to Dude).

License-clean and deterministic, the same way as synth_wildlife.py (no recordings, no paid audio API):

    python3 tools/ep2_audio/synth_ufo.py       # needs numpy + ffmpeg

  ufo_hum.ogg      4.0 s seamless loop: the classic saucer warble - two detuned sines under a slow vibrato, a soft electric buzz.
  ufo_beam.ogg     4.0 s seamless loop: the tractor beam - a shimmering high chord with a rising sparkle.
  ufo_zip.ogg      1.1 s one-shot: the saucer leaves - a fast upward sweep that thins into the distance.
  cow_moo.ogg      1.7 s one-shot: a calm grazing moo (mmm-ooo), low glottal buzz through nasal then open formants.
  cow_moo_up.ogg   1.5 s one-shot: the alarmed moo as the beam lifts her - higher, rising, wobbling.

Written to src/episode2/assets/ufo/ (main pack, ~80 KB in all), beside the two GLBs from tools/ep2_blender/build_ufo_cow.py.
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import synth_wildlife as sw  # noqa: E402  (shared filters + loudness-normalised OGG writer)

SR = sw.SR
sw.OUT = Path(__file__).resolve().parents[2] / "src/episode2/assets/ufo"


def _t(seconds: float) -> np.ndarray:
    return np.arange(int(seconds * SR)) / SR


def ufo_hum() -> np.ndarray:
    t = _t(4.0)
    # every rate is a whole number of cycles in 4 s, so the loop is seamless
    vib = 0.5 * np.sin(2 * np.pi * 1.5 * t)                       # 6 wobbles per loop
    f = 210.0 + 14.0 * vib
    ph = 2 * np.pi * np.cumsum(f) / SR
    ph2 = 2 * np.pi * np.cumsum(f * 1.5 + 3.0) / SR
    x = np.sin(ph) + 0.45 * np.sin(ph2) + 0.25 * np.sin(2 * ph)
    buzz = np.sign(np.sin(2 * np.pi * 60.0 * t)) * 0.06             # mains-like electric edge
    x = x * (0.85 + 0.15 * np.sin(2 * np.pi * 0.5 * t)) + buzz
    return x


def ufo_beam() -> np.ndarray:
    t = _t(4.0)
    rng = np.random.default_rng(1211)
    x = np.zeros_like(t)
    for k, f in enumerate((880.0, 1108.75, 1318.5, 1760.0)):          # an airy A major
        trem = 0.6 + 0.4 * np.sin(2 * np.pi * (3.0 + k) * t + k)
        x += trem * np.sin(2 * np.pi * f * t) / (k + 1.5)
    sparkle = sw._biquad_bp(rng.standard_normal(t.size), 4200.0, 4.0) * (0.5 + 0.5 * np.sin(2 * np.pi * 2.0 * t))
    low = np.sin(2 * np.pi * 110.0 * t) * 0.35
    return x + 0.6 * sparkle + low


def ufo_zip() -> np.ndarray:
    t = _t(1.1)
    f = 260.0 * np.exp(np.log(2600.0 / 260.0) * (t / t[-1]) ** 0.7)
    ph = 2 * np.pi * np.cumsum(f) / SR
    env = np.minimum(1.0, t / 0.04) * np.exp(-2.6 * t)
    return (np.sin(ph) + 0.3 * np.sin(2 * ph)) * env


def _moo(dur: float, f_contour, open_at: float, seed: int, wobble: float) -> np.ndarray:
    t = _t(dur)
    rng = np.random.default_rng(seed)
    f = f_contour(t / dur) * (1.0 + wobble * np.sin(2 * np.pi * 5.5 * t))
    ph = np.cumsum(f) / SR
    saw = 2.0 * (ph - np.floor(ph + 0.5))                              # glottal buzz, rich in harmonics
    src = saw + 0.04 * rng.standard_normal(t.size)                     # breath
    nasal = sw._onepole_lp(src, 380.0)                                 # "mmm": closed mouth
    f1 = sw._biquad_bp(src, 420.0, 3.0)                                # "ooo": open
    f2 = sw._biquad_bp(src, 900.0, 4.0)
    mix = np.clip((t / dur - open_at) / 0.15, 0.0, 1.0)
    voice = (1.0 - mix) * nasal * 1.6 + mix * (f1 * 2.2 + f2 * 1.1)
    env = np.minimum(1.0, t / 0.08) * np.minimum(1.0, (dur - t) / 0.35)
    return voice * env


def cow_moo() -> np.ndarray:
    return _moo(1.7, lambda u: 112.0 + 22.0 * np.sin(np.pi * np.minimum(u * 1.2, 1.0)) - 12.0 * u, 0.22, 7, 0.01)


def cow_moo_up() -> np.ndarray:
    return _moo(1.5, lambda u: 150.0 + 95.0 * u ** 0.8, 0.12, 9, 0.05)


def main() -> int:
    sw.OUT.mkdir(parents=True, exist_ok=True)
    sw._write("ufo_hum", ufo_hum(), -20.0)
    sw._write("ufo_beam", ufo_beam(), -22.0)
    sw._write("ufo_zip", ufo_zip(), -18.0)
    sw._write("cow_moo", cow_moo(), -18.0, drive=1.4)
    sw._write("cow_moo_up", cow_moo_up(), -17.0, drive=1.6)
    return 0


if __name__ == "__main__":
    sys.exit(main())
