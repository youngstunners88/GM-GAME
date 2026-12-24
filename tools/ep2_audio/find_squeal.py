#!/usr/bin/env python3
"""Find feedback-like squeals in a recording: a narrow tone between 900 and 9000 Hz that owns the mix and lasts.

  python3 tools/ep2_audio/find_squeal.py ride.avi [ride.log] [sound.ogg ...]     # needs numpy + ffmpeg

`share` is the part of the frame's energy inside the tone's few FFT bins (a pure tone ~1, speech and music far less). A row is printed for
each stretch of at least MIN_S where the tone keeps over MIN_SHARE and MIN_DB, gliding allowed. With auction_ride_audio's log, the sounds
playing at that moment are listed.
"""
import re
import subprocess
import sys

import numpy as np

SR, N, HOP = 22050, 1024, 256
MIN_SHARE, MIN_DB, MIN_S = 0.6, -34.0, 0.12


def tones(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-vn", "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, "<f4")
    win = np.hanning(N)
    f = np.fft.rfftfreq(N, 1 / SR)
    lo, hi = np.searchsorted(f, [900, 9000])
    rows, run = [], []
    for i in range(0, len(x) - N, HOP):
        p = np.abs(np.fft.rfft(x[i:i + N] * win)) ** 2
        k = lo + int(p[lo:hi].argmax())
        share = p[k - 2:k + 3].sum() / (p.sum() + 1e-12)
        db = 10 * np.log10(p[k - 2:k + 3].sum() * 2 / (N * (win ** 2).sum()) + 1e-12)
        good = share > MIN_SHARE and db > MIN_DB
        if good and (not run or abs(k - run[-1][1]) <= 3):
            run.append((i / SR, k, share, db))
            continue
        if run and run[-1][0] - run[0][0] >= MIN_S:
            rows.append((run[0][0], run[-1][0] + N / SR, f[run[0][1]], f[run[-1][1]], np.mean([r[2] for r in run]), max(r[3] for r in run)))
        run = [(i / SR, k, share, db)] if good else []
    return rows, len(x) / SR


def playing(log, t):
    on = {}
    for line in open(log, errors="replace"):
        m = re.match(r"SOUND ([\d.]+) (start|stop) \S+ (.*?) -?[\d.]+ dB", line)
        if m and float(m[1]) <= t + 0.05:
            on[m[3]] = on.get(m[3], 0) + (1 if m[2] == "start" else -1)
    return ", ".join(sorted(k for k, n in on.items() if n > 0))


def main():
    log = next((a for a in sys.argv[1:] if a.endswith(".log")), None)
    for path in [a for a in sys.argv[1:] if not a.endswith(".log")]:
        rows, length = tones(path)
        print("%s: %d squeals in %.1f s" % (path, len(rows), length))
        for a, b, f0, f1, share, db in rows:
            print("  %6.2f-%.2f s  %4.0f -> %4.0f Hz  share %.2f  %.0f dB  %s" % (a, b, f0, f1, share, db, playing(log, a) if log else ""))


if __name__ == "__main__":
    main()
