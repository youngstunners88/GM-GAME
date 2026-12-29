"""The vultures' sounds, cut from two real recordings (both CC0, credited in docs/audio_credits_doc.md):
  calls, cry:   an Andean condor hissing and grunting at its nest    https://freesound.org/s/838963/
  flaps, wings: a raven's wing strokes, passing close overhead        https://freesound.org/s/392404/  (slowed to a vulture's size)

  python3 -I tools/ep2_audio/build_vultures.py <condor.mp3> <raven.mp3>
Writes src/episode2/extras/audio/trail/vulture_{cry.wav,wings.ogg} and vulture/vulture_{call,flap}_N.wav. Then run Godot's --import."""
import pathlib
import subprocess
import sys

import numpy as np

SR = 44100
OUT = pathlib.Path(__file__).resolve().parents[2] / "src/episode2/extras/audio/trail"
# seconds in the condor recording: one breath each
CALLS = [(8.38, 9.50), (16.05, 16.76), (19.05, 19.64)]
CRY = (3.68, 4.74)
CONDOR_HUSH = (9.6, 10.5)
# centres of single strokes in the raven recording
STROKES = [4.17, 9.14, 9.37, 9.82, 10.04]
RAVEN_HUSH = (6.2, 7.8)
SLOWER = 0.7
LOOP_S = 6.0


def load(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).astype(np.float64)


def cut(x, a, b):
    return x[int(a * SR):int(b * SR)].copy()


def clean(x, hush, floor, over, low, steep):
    """Turn the recording's steady background down, band by band, never below `floor` (lower leaves a warble); fade out under `low` Hz."""
    n, hop = 2048, 512
    w = np.hanning(n + 1)[:-1]
    noise = np.mean([np.abs(np.fft.rfft(hush[i:i + n] * w)) for i in range(0, len(hush) - n, hop)], axis=0)
    pad = np.concatenate([np.zeros(n), x, np.zeros(n)])
    out, norm = np.zeros(len(pad)), np.zeros(len(pad))
    f = np.fft.rfftfreq(n, 1 / SR)
    shelf = 1 / (1 + (low / np.maximum(f, 1.0)) ** steep)
    smooth = None
    for i in range(0, len(pad) - n, hop):
        s = np.fft.rfft(pad[i:i + n] * w)
        gain = np.maximum(floor, 1 - over * noise / np.maximum(np.abs(s), 1e-9))
        gain = np.convolve(gain, np.ones(5) / 5, "same")
        smooth = gain if smooth is None else np.maximum(gain, smooth * 0.6)
        out[i:i + n] += np.fft.irfft(s * smooth * shelf, n) * w
        norm[i:i + n] += w * w
    return (out / np.maximum(norm, 1e-3))[n:n + len(x)]


def slow(x, k):
    at = np.arange(0, len(x) - 1, k)
    return np.interp(at, np.arange(len(x)), x)


def edges(x, rise, fall):
    a, b = int(rise * SR), int(fall * SR)
    x[:a] *= np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    x[-b:] *= np.cos(np.linspace(0, np.pi / 2, b)) ** 2
    return x


def level(x, rms_db, peak=0.89):
    x = x * 10 ** (rms_db / 20) / np.sqrt(np.mean(x ** 2))
    top = np.max(np.abs(x))
    return np.tanh(x / peak) * peak if top > peak else x


def save(x, name):
    path = OUT / name
    codec = ["-c:a", "libvorbis", "-q:a", "3"] if name.endswith(".ogg") else ["-c:a", "pcm_s16le"]
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-map_metadata", "-1", *codec, str(path)],
                   input=x.astype(np.float32).tobytes(), check=True)
    print("%-28s %.2f s  rms %.1f dB  peak %.2f" % (name, len(x) / SR, 20 * np.log10(np.sqrt(np.mean(x ** 2))), np.max(np.abs(x))))


def main(condor_path, raven_path):
    condor, raven = load(condor_path), load(raven_path)
    hush = cut(condor, *CONDOR_HUSH)
    for i, (a, b) in enumerate(CALLS):
        save(level(edges(clean(cut(condor, a, b), hush, 0.35, 1.0, 220.0, 6), 0.03, 0.15), -15.0), "vulture/vulture_call_%d.wav" % (i + 1))
    save(level(edges(clean(cut(condor, *CRY), hush, 0.35, 1.0, 220.0, 6), 0.03, 0.18), -15.0), "vulture_cry.wav")
    hush = cut(raven, *RAVEN_HUSH)
    strokes = [slow(clean(cut(raven, c - 0.12, c + 0.13), hush, 0.2, 1.3, 700.0, 2), SLOWER) for c in STROKES]
    for i, s in enumerate(strokes):
        save(level(edges(s.copy(), 0.06, 0.12), -16.0), "vulture/vulture_flap_%d.wav" % (i + 1))
    # the glide: the same feathers' air, so many strokes laid over each other that no beat is left, wrapped round so it loops
    rng = np.random.default_rng(7)
    n = int(LOOP_S * SR)
    air = np.zeros(n)
    for k in range(1500):
        s = slow(strokes[k % len(strokes)], rng.uniform(0.6, 1.0))
        s = s[::-1] if rng.random() < 0.5 else s
        at = int(rng.random() * n)
        air[np.arange(at, at + len(s)) % n] += s * np.hanning(len(s)) / np.sqrt(np.mean(s ** 2))
    save(level(air, -16.0), "vulture_wings.ogg")


main(sys.argv[1], sys.argv[2])
