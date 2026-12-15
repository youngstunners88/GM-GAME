"""K6 (founder 2026-12-15, image3: "Make the mountain an actual mountain. Not bricked. Remove the bricks.").

The desert mesas, rocks and the town plateau were textured with tex_sandstone.jpg, which is a photo of a laid BRICK wall (mortar
lines and all) - from any distance the mountain read as a brick wall. This writes a natural weathered desert-rock texture instead:
seamless (built in the frequency domain, so it tiles with no seam), mottled ochre/rust/bone sandstone with soft, irregular,
wind-cut bedding (warped, broken, never straight rows) and dark hairline cracks. No mortar, no rectangles.

    python3 tools/ep2_forge/make_desert_rock_tex.py      -> src/episode2/assets/town/tex_desert_rock.jpg (1024 px)
"""
import numpy as np
from PIL import Image

N = 1024
rng = np.random.default_rng(1215)


def fbm(beta, lo=1.0, hi=None):
    """Periodic 1/f^beta noise in [-1, 1]."""
    f = np.fft.fftfreq(N)[:, None] ** 2 + np.fft.fftfreq(N)[None, :] ** 2
    f = np.sqrt(f) * N
    f[0, 0] = 1.0
    amp = 1.0 / f ** beta
    amp[f < lo] = 0.0
    if hi is not None:
        amp[f > hi] = 0.0
    spec = amp * np.exp(2j * np.pi * rng.random((N, N)))
    n = np.real(np.fft.ifft2(spec))
    n -= n.mean()
    return n / (np.abs(n).max() + 1e-9)


y, x = np.mgrid[0:N, 0:N] / N
big = fbm(2.2, 1, 12)                     # large patches of colour
mid = fbm(1.6, 4, 80)
fine = fbm(1.0, 40)
warp = fbm(2.0, 1, 6) * 0.06
# soft wind-cut bedding: periodic in y (integer cycles), warped and broken by noise so it never forms rows
bed = np.sin(2 * np.pi * (9 * (y + warp) + 0.8 * big)) * (0.5 + 0.5 * fbm(1.8, 2, 20))
crack_n = np.abs(fbm(1.7, 3, 120))
cracks = np.clip(1.0 - crack_n / 0.02, 0.0, 1.0) * np.clip(fbm(2.0, 1, 8) * 3.0, 0, 1)
facet = 1.0 - np.abs(fbm(1.3, 8, 200))                  # ridged: weathered rock facets and pits
grain = fbm(0.4, 120)                                   # sand grain

ochre = np.array([0.80, 0.60, 0.40])
rust = np.array([0.66, 0.40, 0.25])
bone = np.array([0.88, 0.78, 0.62])
shade = np.array([0.52, 0.38, 0.27])
t1 = np.clip(0.5 + 0.9 * big, 0, 1)[..., None]
t2 = np.clip(0.5 + 1.2 * mid, 0, 1)[..., None]
col = ochre * (1 - t1) + rust * t1
col = col * (1 - 0.45 * t2) + bone * 0.45 * t2
col = col * (0.78 + 0.07 * bed[..., None] + 0.16 * fine[..., None] + 0.30 * (facet[..., None] - 0.5) * 1.6 + 0.10 * grain[..., None])
col = col * (1 - 0.45 * cracks[..., None])
col = np.clip(col, 0, 1)
img = Image.fromarray((col ** (1 / 1.0) * 255).astype(np.uint8))
out = "src/episode2/assets/town/tex_desert_rock.jpg"
img.save(out, quality=90)
print("wrote", out)
