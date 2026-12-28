#!/usr/bin/env python3
"""The two sounds before a hotel night's blackout, built from first principles (fixed seed, license-clean):

    python3 tools/ep2_audio/synth_hotel_night.py

  hotel_door_shut.wav   1.35 s: the hinges creak as it swings, then the leaf meets the frame and the latch drops (at SHUT_AT)
  hotel_lamp_out.wav    0.5 s: a breath over the chimney and the wick going out
"""
import wave
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parents[2] / "src/episode2/extras/audio/town"
SHUT_AT = 1.0                     # Ep2HotelNight.DOOR_S: the thud lands as the leaf stops


def noise(n, rng, lo, hi):
    f = np.fft.rfft(rng.standard_normal(n))
    hz = np.fft.rfftfreq(n, 1 / SR)
    f *= (hz > lo) * (hz < hi)
    v = np.fft.irfft(f, n)
    return v / np.abs(v).max()


def door(rng):
    n = int(1.35 * SR)
    t = np.arange(n) / SR
    pitch = 210 + 130 * np.sin(np.pi * t / SHUT_AT) + 18 * np.sin(2 * np.pi * 3.1 * t)
    ph = np.cumsum(pitch) / SR
    stick = np.maximum(0, np.sin(2 * np.pi * ph)) ** 6                       # stick-slip pulses of a dry hinge
    creak = stick * (0.6 + 0.4 * noise(n, rng, 400, 3000)) * np.sin(np.pi * np.clip(t / (SHUT_AT - 0.08), 0, 1)) ** 1.5
    creak = np.convolve(creak - creak.mean(), np.hanning(24) / 12, "same")
    u = np.maximum(t - SHUT_AT, 0)
    on = t >= SHUT_AT
    thud = on * (np.exp(-u / 0.07) * np.sin(2 * np.pi * 88 * u) + 0.7 * np.exp(-u / 0.03) * noise(n, rng, 120, 900))
    v = np.maximum(t - SHUT_AT - 0.09, 0)
    latch = (t >= SHUT_AT + 0.09) * np.exp(-v / 0.012) * (np.sin(2 * np.pi * 2100 * v) + 0.6 * noise(n, rng, 1500, 6000))
    return 0.30 * creak + 1.0 * thud + 0.35 * latch


def lamp(rng):
    n = int(0.5 * SR)
    t = np.arange(n) / SR
    puff = noise(n, rng, 250, 2600) * np.clip(t / 0.03, 0, 1) * np.exp(-np.maximum(t - 0.08, 0) / 0.09)
    return puff + 0.25 * noise(n, rng, 2500, 7000) * np.exp(-np.abs(t - 0.2) / 0.05)


def write(name, sig, peak):
    sig = peak * sig / np.abs(sig).max()
    sig[-400:] *= np.linspace(1, 0, 400)
    with wave.open(str(OUT / (name + ".wav")), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((sig * 32767).astype("<i2").tobytes())
    print(name, len(sig) / SR)


rng = np.random.default_rng(1228)
write("hotel_door_shut", door(rng), 0.75)
write("hotel_lamp_out", lamp(rng), 0.4)
