#!/usr/bin/env python3
"""Mix the GoldMine train's recorded takes into the game's Ogg files.

    python3 tools/ep2_audio/mix_train.py artifacts/episode2-gold-mine/references/train_288/audio_takes      # numpy, scipy, ffmpeg

The running loop keeps the recorded chuff and gains weight under each beat: low noise shaped by that same recording's own envelope, so
the thump and the chuff are always one sound. The other takes are filtered and levelled only.
"""
import subprocess
import sys
from pathlib import Path

import numpy as np
from scipy.signal import butter, sosfiltfilt

SR = 44100
OUT = Path(__file__).resolve().parents[2] / "src/episode2/extras/audio/town"
RAW = Path(sys.argv[1])


def read(name):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(RAW / f"{name}.mp3"), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, "f4").astype(np.float64)


def band(x, lo, hi):
    if lo is None:
        return sosfiltfilt(butter(4, hi, "low", fs=SR, output="sos"), x)
    if hi is None:
        return sosfiltfilt(butter(4, lo, "high", fs=SR, output="sos"), x)
    return sosfiltfilt(butter(3, [lo, hi], "band", fs=SR, output="sos"), x)


def level(x, rms_db, peak=0.86):
    x = x * 10 ** (rms_db / 20) / (np.sqrt(np.mean(x ** 2)) + 1e-9)
    return np.tanh(x / peak) * peak


def write(name, x, q=4):
    p = subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", str(q), str(OUT / f"{name}.ogg")],
                       input=x.astype("f4").tobytes(), capture_output=True)
    assert p.returncode == 0, p.stderr
    s = np.abs(np.fft.rfft(x)) ** 2
    f = np.fft.rfftfreq(len(x), 1 / SR)
    share = [round(100 * s[(f >= a) & (f < b)].sum() / s.sum()) for a, b in ((0, 120), (120, 500), (500, 2000), (2000, 22050))]
    print(f"{name}: {len(x) / SR:.1f}s rms {20 * np.log10(np.sqrt(np.mean(x ** 2))):.1f} dB peak {np.abs(x).max():.2f} bands {share} seam {abs(x[0] - x[-1]):.3f}")


def wrap(x, seconds=0.35):
    """A loop: the tail is cross-faded into the head, so the seam is inside continuous sound."""
    n = int(seconds * SR)
    t = np.linspace(0, np.pi / 2, n)
    head = x[:n] * np.sin(t) + x[-n:] * np.cos(t)
    return np.concatenate([head, x[n:-n]])


def main():
    rng = np.random.default_rng(288)
    run = band(read("train_steam_loop_1"), 60, None)
    env = np.abs(band(np.abs(run), None, 14))
    env = (env - np.percentile(env, 15)).clip(0) / (np.percentile(env, 97) + 1e-9)
    noise = rng.standard_normal(len(run))
    thump = band(noise, 38, 95) * env ** 1.6
    chest = band(noise, 120, 420) * env ** 1.2
    norm = lambda x: x / (np.sqrt(np.mean(x ** 2)) + 1e-9)
    write("train_steam_loop", wrap(level(norm(run) * 1.0 + norm(thump) * 0.55 + norm(chest) * 0.75, -17)))
    write("train_cars_loop", wrap(level(band(read("train_cars_loop_1"), 60, 9000), -20)), 3)
    write("train_whistle_steam", level(band(read("train_whistle_steam_1"), 90, None), -14)[: int(6.6 * SR)])
    write("train_bell", level(band(read("train_bell_1"), 200, None), -19)[: int(5.5 * SR)], 3)
    write("train_steam_idle", wrap(level(band(read("train_steam_idle_1"), 90, 7000), -26)), 2)
    for name, take in (("train_hit_a", "train_hit_a_4"), ("train_hit_b", "train_hit_b_6")):
        x = read(take)
        x = x[max(0, int(np.argmax(np.abs(x) > 0.05 * np.abs(x).max())) - 60):][: int(1.4 * SR)]
        x[-4000:] *= np.linspace(1, 0, 4000)
        x[:44] *= np.linspace(0, 1, 44)
        write(name, level(x, -15), 4)


main()
