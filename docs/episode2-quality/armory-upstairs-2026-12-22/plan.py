"""Draws plan.svg: the Armory's two floors to scale (metres, from tools/ep2_blender/build_armory2.py) with the proposed stair and displays."""
S = 62
o = []
def X(ox, x): return ox + (x + 5) * S
def Z(oy, z): return oy + (12 + z) * S
def box(ox, oy, x0, x1, z0, z1, fill, label="", stroke="#4a3a2a", size=12, dash=""):
    a, b, c, d = X(ox, x0), Z(oy, min(z0, z1)), (x1 - x0) * S, abs(z1 - z0) * S
    o.append(f'<rect x="{a:.1f}" y="{b:.1f}" width="{c:.1f}" height="{d:.1f}" fill="{fill}" stroke="{stroke}" stroke-width="1.5" {dash}/>')
    for i, t in enumerate(label.split("|") if label else []):
        o.append(f'<text x="{a + c / 2:.1f}" y="{b + d / 2 + 4 + (i - (label.count("|")) / 2) * (size + 2):.1f}" font-size="{size}" text-anchor="middle">{t}</text>')
def text(ox, oy, x, z, t, size=13, col="#222", anchor="middle", w="normal"):
    o.append(f'<text x="{X(ox, x):.1f}" y="{Z(oy, z):.1f}" font-size="{size}" fill="{col}" text-anchor="{anchor}" font-weight="{w}">{t}</text>')
def path(ox, oy, pts):
    o.append('<polyline points="' + " ".join(f"{X(ox, x):.1f},{Z(oy, z):.1f}" for x, z in pts) + '" fill="none" stroke="#c8321e" stroke-width="4" stroke-dasharray="11 7" marker-end="url(#a)"/>')
def dim(ox, oy, x0, z0, x1, z1, t, dx=0, dz=0):
    o.append(f'<line x1="{X(ox, x0):.1f}" y1="{Z(oy, z0):.1f}" x2="{X(ox, x1):.1f}" y2="{Z(oy, z1):.1f}" stroke="#1450a0" stroke-width="2" marker-start="url(#d)" marker-end="url(#d)"/>')
    text(ox, oy, (x0 + x1) / 2 + dx, (z0 + z1) / 2 + dz, t, 13, "#1450a0", w="bold")
def shell(ox, oy, title):
    o.append(f'<rect x="{X(ox, -5):.1f}" y="{Z(oy, -12):.1f}" width="{10 * S}" height="{12 * S}" fill="#f4ead8" stroke="#3a2a1a" stroke-width="9"/>')
    text(ox, oy, 0, -12.35, title, 19, w="bold")
def stair(ox, oy, x0, x1, z0, z1, n, up=True):
    box(ox, oy, x0, x1, z0, z1, "#d9b98a")
    for k in range(1, n):
        z = z0 + (z1 - z0) * k / n
        o.append(f'<line x1="{X(ox, x0):.1f}" y1="{Z(oy, z):.1f}" x2="{X(ox, x1):.1f}" y2="{Z(oy, z):.1f}" stroke="#8a6a40" stroke-width="1"/>')
def ground(ox, oy):
    box(ox, oy, -3.5, 1.7, -4.8, -5.6, "#a9825a", "Rich's counter (you buy here)")
    box(ox, oy, 2.35, 2.85, -4.35, -6.05, "#bcd8de", "Sharps|glass|case", size=10)
    box(ox, oy, -4.0, -2.4, -1.85, -2.55, "#bcd8de", "pistol case", size=11)
    box(ox, oy, -4.84, -4.3, -2.3, -6.9, "#c9b190", "ammo", size=11)
    box(ox, oy, -4.2, -2.2, -9.25, -9.95, "#c9b190", "cleaning bench", size=11)
    box(ox, oy, -4.6, 4.6, -11.5, -11.84, "#c9b190", "rifle racks (stay)", size=11)
    o.append(f'<rect x="{X(ox, -1):.1f}" y="{Z(oy, 0) - 6:.1f}" width="{2 * S}" height="12" fill="#fff"/>')
    text(ox, oy, 0, 0.42, "DOOR", 15, w="bold")
A, B, C, top = 40, 760, 1480, 130
shell(A, top, "GROUND FLOOR - option A (recommended)")
ground(A, top)
box(A, top, 2.2, 2.9, -1.75, -3.35, "#bcd8de", "case|turned", size=10)
stair(A, top, 3.15, 4.84, -1.3, -8.0, 24)
text(A, top, 4.0, -4.9, "24 steps", 13, w="bold"); text(A, top, 4.0, -4.6, "15.8 cm rise", 11); text(A, top, 4.0, -4.35, "27.9 cm tread", 11)
path(A, top, [(0, 0.1), (0.3, -0.75), (3.6, -0.75), (4.0, -1.2), (4.0, -3.6)])
dim(A, top, 3.2, -7.4, 4.8, -7.4, "1.6 m clear", dz=-0.15)
dim(A, top, 2.45, -0.12, 2.45, -1.7, "1.6 m", dx=-0.45, dz=0.1)
shell(B, top, "UPSTAIRS SHOWROOM (3.8 m up)")
o.append(f'<rect x="{X(B, -2.6):.1f}" y="{Z(top, -8):.1f}" width="{5.75 * S}" height="{7.84 * S}" fill="#e2e2e2" stroke="#7a5a30" stroke-width="5"/>')
text(B, top, 0.3, -4.2, "open to the shop below", 14, "#777"); text(B, top, 0.3, -3.85, "(railing 0.95 m all round)", 12, "#777")
stair(B, top, 3.15, 4.84, -1.3, -8.0, 24)
o.append(f'<rect x="{X(B, 3.15):.1f}" y="{Z(top, -1.3):.1f}" width="{1.69 * S}" height="{1.14 * S}" fill="#e2e2e2"/>')
text(B, top, 4.0, -4.5, "down", 13)
guns = [("1 Sharps 1874", "3"), ("2 Winchester 1886", "3"), ("3 Golden Remington", "4"), ("4 Bear Bow", "2")]
for i, (g, p) in enumerate(guns):
    x = 1.95 - i * 1.75
    box(B, top, x - 0.78, x + 0.78, -11.35, -11.84, "#f0cf6a", f"{g}|{p} BTC", size=11)
for i, (g, p) in enumerate([("5 Borchardt C-93", "3"), ("6 Winch. 1887", "3"), ("7 MP18", "4"), ("8 Gold Thompson", "6")]):
    z = -9.3 + i * 1.95
    box(B, top, -4.84, -4.35, z - 0.78, z + 0.78, "#f0cf6a")
    text(B, top, -4.28, z - 0.02, g, 11, anchor="start"); text(B, top, -4.28, z + 0.2, f"{p} BTC", 11, anchor="start")
box(B, top, 3.3, 4.84, -10.1, -11.84, "#c9b190", "Utah's bench|and river|crates", size=11)
box(B, top, 0.1, 1.1, -8.15, -8.95, "#b9b2a6", "Gatling", size=11)
path(B, top, [(4.0, -7.6), (4.0, -8.9), (3.1, -10.4), (-2.6, -10.4), (-3.1, -9.8), (-3.1, -1.9)])
dim(B, top, 1.7, -9.0, 1.7, -11.3, "2.3 m", dx=0.45, dz=0.55)
dim(B, top, -4.32, -1.2, -2.66, -1.2, "1.7 m aisle", dz=-0.15)
shell(C, top, "GROUND FLOOR - option B (corner stair)")
ground(C, top)
box(C, top, 3.15, 4.84, -0.16, -1.85, "#cfa870", "landing", size=12)
for k in range(7):
    x = 1.35 + k * 0.257
    box(C, top, x, x + 0.257, -0.16, -1.85, "#d9b98a")
stair(C, top, 3.15, 4.84, -1.85, -6.6, 17)
path(C, top, [(0, 0.1), (0.4, -1.0), (3.9, -1.0), (4.0, -1.4), (4.0, -4.6)])
text(C, top, 1.9, -2.15, "first steps face the door", 12)
box(C, top, 3.15, 4.84, -6.6, -8.0, "#eee0c4", "upper floor|starts here", size=11)
W, H = 2150, 1010
notes = ["Red dashes: your route. Blue: clear widths. Yellow: one weapon each, at eye height (1.5 m), own lamp, name plate and price, in the shop's own order.",
         "Now: 1.15 m wide, 18.1 cm steps, 34 degrees, chained off.   A: 1.6 m wide, 15.8 cm steps, 30 degrees, one straight run, nothing overhead.   B: same width, turns a corner and covers the right shop window."]
for i, t in enumerate(notes):
    o.append(f'<text x="40" y="{940 + i * 28}" font-size="17">{t}</text>')
open("plan.svg", "w").write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" font-family="DejaVu Sans, sans-serif"><defs><marker id="a" markerWidth="5" markerHeight="5" refX="3" refY="2.5" orient="auto"><path d="M0,0 L5,2.5 L0,5 z" fill="#c8321e"/></marker><marker id="d" markerWidth="6" markerHeight="6" refX="3" refY="3"><circle cx="3" cy="3" r="2" fill="#1450a0"/></marker></defs><rect width="{W}" height="{H}" fill="white"/><text x="40" y="46" font-size="27" font-weight="bold">Rich &amp; Utah\'s Armory: opening the upstairs (seen from above, to scale)</text>' + "".join(o) + "</svg>")
