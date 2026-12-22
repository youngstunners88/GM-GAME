#!/usr/bin/env python3
"""Paints the pasture's meadow cards (grass and wildflower clumps, alpha cut-outs) and its tiling ground.

python3 tools/ep2_forge/paint_meadow.py  ->  src/episode2/assets/ufo/meadow_*.png
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "src/episode2/assets/ufo"
S = 2            # supersample
W = H = 512
BLADES = [(52, 84, 24), (70, 108, 30), (92, 130, 36), (118, 150, 46), (142, 164, 62), (168, 170, 88)]


def blade(d, x, base, height, lean, width, colour):
    """A curved tapering blade from (x, base) rising `height`, its tip drifting `lean` sideways."""
    n = 14
    left, right = [], []
    for i in range(n + 1):
        u = i / n
        cx = x + lean * u * u
        cy = base - height * (u - 0.18 * u * u * abs(lean) / max(height, 1))
        w = width * (1.0 - u) ** 0.7 * 0.5
        left.append((cx - w, cy))
        right.append((cx + w, cy))
    shade = tuple(min(255, int(c * 1.22)) for c in colour)
    d.polygon(left + right[::-1], fill=colour + (255,))
    d.line(left, fill=shade + (255,), width=S)
    return (x + lean, base - height * (1.0 - 0.18 * abs(lean) / max(height, 1)))


def turf(d, rng, count, tall, spread):
    order = sorted((rng.random() for _ in range(count)), reverse=True)
    for depth in order:                      # back (tall, dark) first, front (short, bright) last
        x = W * S * 0.5 + rng.gauss(0, W * S * spread)
        x = min(max(x, W * S * 0.07), W * S * 0.93)
        h = H * S * tall * rng.uniform(0.35, 1.0) * (0.55 + 0.45 * depth)
        lean = rng.gauss(0, h * 0.28)
        ci = min(len(BLADES) - 1, max(0, int((1.0 - depth) * 4 + rng.uniform(-0.8, 1.8))))
        blade(d, x, H * S, h, lean, rng.uniform(5, 11) * S, BLADES[ci])


def stem(d, rng, height):
    x = W * S * 0.5 + rng.uniform(-0.33, 0.33) * W * S
    lean = rng.gauss(0, 34 * S)
    return blade(d, x, H * S, height * H * S, lean, 6 * S, (78, 112, 34))


def seed_head(d, rng, p):
    x, y = p
    for i in range(16):
        ox = rng.uniform(-6, 6) * S
        oy = (i - 4) * 4.2 * S
        d.ellipse([x + ox - 3 * S, y + oy - 4 * S, x + ox + 3 * S, y + oy + 4 * S], fill=(158, 152, 82, 255))


def cup(d, rng, p, r, petal, heart):
    x, y = p
    turn = rng.random() * math.tau
    squash = rng.uniform(0.55, 0.85)
    for i in range(5):
        a = turn + i * math.tau / 5
        cx, cy = x + math.cos(a) * r * 0.55, y + math.sin(a) * r * 0.55 * squash
        tone = tuple(min(255, max(0, c + rng.randint(-14, 14))) for c in petal)
        d.ellipse([cx - r * 0.6, cy - r * 0.6 * squash, cx + r * 0.6, cy + r * 0.6 * squash], fill=tone + (255,))
    d.ellipse([x - r * 0.3, y - r * 0.3 * squash, x + r * 0.3, y + r * 0.3 * squash], fill=heart + (255,))


def yarrow(d, rng, p):
    x, y = p
    for _ in range(70):
        ox, oy = rng.gauss(0, 13) * S, rng.gauss(0, 4.5) * S
        v = rng.randint(212, 250)
        d.ellipse([x + ox - 3 * S, y + oy - 3 * S, x + ox + 3 * S, y + oy + 3 * S], fill=(v, v, v - 26, 255))


def vetch(d, rng, p):
    x, y = p
    for i in range(14):
        k = 1.0 - i / 18
        ox = rng.uniform(-3, 3) * S
        d.ellipse([x + ox - 6 * k * S, y + i * 5 * S, x + ox + 6 * k * S, y + (i * 5 + 8) * S],
                  fill=(122 + rng.randint(-12, 24), 74, 170 + rng.randint(-10, 30), 255))


def finish(img, name):
    img = img.resize((W, H), Image.LANCZOS)
    # bleed leaf colour into the clear pixels so the cut-out edge has no dark fringe
    under = Image.new("RGBA", img.size, (86, 120, 36, 255))
    under.alpha_composite(img.filter(ImageFilter.GaussianBlur(4)))
    under.alpha_composite(img)
    under.putalpha(img.getchannel("A"))
    under.save(OUT / name, optimize=True)


def card(name, seed, flowers):
    rng = random.Random(seed)
    img = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    turf(d, rng, 230, 0.66 if flowers else 0.93, 0.19)
    for kind, count, low, high in flowers:
        for _ in range(count):
            p = stem(d, rng, rng.uniform(low, high))
            if kind == "buttercup":
                cup(d, rng, p, rng.uniform(13, 19) * S, (246, 206, 30), (214, 140, 16))
            elif kind == "poppy":
                cup(d, rng, p, rng.uniform(20, 29) * S, (240, 134, 24), (120, 62, 12))
            elif kind == "daisy":
                cup(d, rng, p, rng.uniform(12, 17) * S, (252, 180, 34), (150, 90, 10))
            elif kind == "yarrow":
                yarrow(d, rng, p)
            elif kind == "vetch":
                vetch(d, rng, p)
            else:
                seed_head(d, rng, p)
    turf(d, rng, 90, 0.34, 0.2)
    finish(img, name)


def ground(name, seed):
    rng = random.Random(seed)
    n = 512
    img = Image.new("RGB", (n, n), (58, 80, 26))
    d = ImageDraw.Draw(img)
    for _ in range(5200):
        x, y = rng.uniform(0, n), rng.uniform(0, n)
        a, length = rng.uniform(0, math.tau), rng.uniform(5, 15)
        c = BLADES[rng.randrange(4)]
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                d.line([(x + ox, y + oy), (x + ox + math.cos(a) * length, y + oy + math.sin(a) * length)], fill=c, width=2)
    img.save(OUT / name, optimize=True)


def straw(name, seed):
    rng = random.Random(seed)
    n = 256
    img = Image.new("RGB", (n, n), (150, 116, 52))
    d = ImageDraw.Draw(img)
    for _ in range(2600):
        x, y = rng.uniform(0, n), rng.uniform(0, n)
        a, length = rng.gauss(0.0, 0.5), rng.uniform(8, 24)
        c = rng.choice([(214, 180, 92), (188, 150, 70), (232, 204, 120), (112, 84, 36), (164, 128, 58)])
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                d.line([(x + ox, y + oy), (x + ox + math.cos(a) * length, y + oy + math.sin(a) * length)], fill=c, width=2)
    img.save(OUT / name, optimize=True)


if __name__ == "__main__":
    card("meadow_grass.png", 11, [("seed", 16, 0.62, 0.93)])
    card("meadow_buttercup.png", 23, [("buttercup", 17, 0.45, 0.9), ("seed", 4, 0.7, 0.93)])
    card("meadow_poppy.png", 37, [("poppy", 7, 0.5, 0.85), ("yarrow", 3, 0.6, 0.86), ("daisy", 6, 0.35, 0.6)])
    card("meadow_vetch.png", 41, [("vetch", 6, 0.55, 0.8), ("daisy", 9, 0.35, 0.72), ("buttercup", 5, 0.6, 0.9)])
    ground("meadow_ground.png", 5)
    straw("meadow_straw.png", 9)
    print("painted", sorted(p.name for p in OUT.glob("meadow_*.png")))
