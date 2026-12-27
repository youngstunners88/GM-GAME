#!/usr/bin/env python3
"""Paint the GoldMine town's sign boards (skill ep2-gold-rush-town): cream serif letters with a dark outline and a hairline border on
weathered dark-brown boards, like the founder's town target. Writes src/episode2/assets/town/sign_<WORD>.png (1024 wide).
Never a DIAMONDS sign in Episode 2 (ep2-fort-knox-arc rule 4).

    python3 tools/ep2_forge/paint_town_signs.py                    # every sign
    python3 tools/ep2_forge/paint_town_signs.py ARMS               # just the armory board
    python3 tools/ep2_forge/paint_town_signs.py ARMS --font <ttf>  # a specific face
"""
import argparse
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = Path("src/episode2/assets/town")
# DejaVu is the original face; fall back to any serif present, then to the in-repo Western bookman.
FONT_CANDIDATES = [
    "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf",
    "/usr/share/fonts/liberation/LiberationSerif-Bold.ttf",
    "src/episode2/assets/weapons/armory/western_bookman.otf",
]
WORDS = {"CERTIFICATES": "CERTIFICATES", "SALOON": "SALOON", "TREASURY": "TREASURY", "GENERAL": "GENERAL STORE", "HOTEL": "HOTEL",
         "ASSAY": "ASSAY OFFICE", "AUCTIONS": "AUCTIONS", "STATS": "STATS", "RESERVE": "RESERVE", "FORTKNOX": "FORT KNOX",
         "ARMS": "RICH & UTAH ARMS", "JAIL": "JAILHOUSE",
         # FIX THE SHIT F5 + F12 (founder 2026-12-06): the Stockpile header and every auction sign as painted boards, never Label3D text
         "STOCKPILE": "STOCKPILE", "AUCTIONHOUSE": "AUCTION HOUSE", "AUCTIONGROUNDS": "AUCTION GROUNDS - NUMBERS TAKEN HERE",
         "CLAIMOFFICE": "CLAIM OFFICE - LICENSES CHECKED", "POT": "THE WEEK'S POT - GOLD + BITCOIN", "XAUT": "XAUT",
         "GOLDRUSH": "GOLD RUSH AUCTION", "THISWEEK": "THIS WEEK'S CLAIM",
         # FIX THE SHIT 4 J4 (founder 2026-12-14): the RESERVE beside AUCTIONS is now a hotel (Bldg_B is already HOTEL)
         "GRANDHOTEL": "GRAND HOTEL", "BATHHOUSE": "BATHHOUSE"}
# notices: hand-lettered dark ink on an old paper sheet pinned to a board (sign_<KEY>.png, any aspect)
NOTICES = {"NOTICE_BATHS": ["HOT BATHS", "TUB, SOAP AND TOWEL - TWO BITS", "WASH BASIN - ONE BIT", "BOOTS OFF AT THE DOOR"],
           "NOTICE_CLAIM": ["THIS WEEK'S CLAIM", "SEVEN DAYS - ONE POOL", "GOLD IN - XAUT OUT, PRO-RATA", "NUMBERS TAKEN AT THE DOOR"]}
# FIX THE SHIT 7 M6 (founder 2026-12-18, "make this clearer"): the claim wagon's board is a two-line placard, the first line huge, so it
# reads from the saddle at 15 m at dusk (one long 180 px strip shrank its letters to ~4 px there). key -> (lines, width, height)
PLACARDS = {"CLAIMOFFICE": (["CLAIM OFFICE", "LICENSES CHECKED"], 1024, 480)}
# long boards are painted wider (same 180 px height, so the letters stay the town's size); the game sizes the quad by this aspect
WIDTHS = {"AUCTIONGROUNDS": 2048, "CLAIMOFFICE": 1792, "POT": 1792, "XAUT": 512, "GOLDRUSH": 1280}


def notice(lines, w=768, h=560, seed=0, font_file=None):
    """An old paper sheet, dark ink lettering, foxed edges (the notice board's posted terms)."""
    rng = random.Random(seed)
    im = Image.new("RGB", (w, h), (214, 196, 156))
    px = im.load()
    for y in range(h):
        for x in range(w):
            edge = min(x, y, w - 1 - x, h - 1 - y)
            n = rng.random() * 12 - 6 - max(0, 30 - edge) * 1.2
            r, g, b = px[x, y]
            px[x, y] = (max(0, int(r + n)), max(0, int(g + n * 0.95)), max(0, int(b + n * 0.85)))
    d = ImageDraw.Draw(im)
    d.rectangle([24, 24, w - 25, h - 25], outline=(70, 50, 32), width=3)
    y = 52
    for i, line in enumerate(lines):
        size = 64 if i == 0 else 40
        font = ImageFont.truetype(font_file, size)
        while d.textlength(line, font=font) > w - 90 and size > 20:
            size -= 2
            font = ImageFont.truetype(font_file, size)
        tw = d.textlength(line, font=font)
        d.text(((w - tw) / 2, y), line, font=font, fill=(38, 24, 14))
        y += size + (40 if i == 0 else 28)
        if i == 0:
            d.line([(w * 0.2, y - 20), (w * 0.8, y - 20)], fill=(70, 50, 32), width=3)
    for _ in range(40):                    # foxing
        cx, cy = rng.randrange(w), rng.randrange(h)
        rr = rng.randrange(3, 14)
        d.ellipse([cx, cy, cx + rr, cy + rr], fill=(190, 160, 112))
    return im


def font_path(override=None):
    if override:
        return override
    for f in FONT_CANDIDATES:
        if Path(f).exists():
            return f
    raise SystemExit("no serif font found for the town signs")


def board(text, w=1024, h=180, seed=0, font_file=None):
    rng = random.Random(seed)
    im = Image.new("RGB", (w, h), (52, 34, 22))
    px = im.load()
    for y in range(h):                     # plank grain + weathering
        band = (y // 45) % 2
        for x in range(w):
            n = rng.random() * 14 - 7 + (6 if band else 0) + 5 * ((x * 7 + y * 3) % 23 == 0)
            r, g, b = px[x, y]
            px[x, y] = (max(0, int(r + n)), max(0, int(g + n * 0.8)), max(0, int(b + n * 0.6)))
    d = ImageDraw.Draw(im)
    for yy in (45, 90, 135):
        d.line([(0, yy), (w, yy)], fill=(30, 20, 13), width=2)
    d.rectangle([10, 10, w - 11, h - 11], outline=(214, 190, 140), width=4)
    d.rectangle([20, 20, w - 21, h - 21], outline=(120, 96, 62), width=2)
    size = 120
    font = ImageFont.truetype(font_file, size)
    while d.textlength(text, font=font) > w - 90 and size > 40:
        size -= 4
        font = ImageFont.truetype(font_file, size)
    tw = d.textlength(text, font=font)
    x = (w - tw) / 2
    y = (h - size) / 2 - size * 0.12
    d.text((x + 4, y + 5), text, font=font, fill=(20, 12, 8))
    d.text((x, y), text, font=font, fill=(232, 214, 168), stroke_width=3, stroke_fill=(70, 46, 26))
    wear = Image.new("L", (w, h), 0)
    wd = ImageDraw.Draw(wear)
    for _ in range(260):
        cx, cy = rng.randrange(w), rng.randrange(h)
        wd.ellipse([cx, cy, cx + rng.randrange(2, 9), cy + rng.randrange(1, 4)], fill=rng.randrange(40, 120))
    dark = Image.new("RGB", (w, h), (60, 40, 26))
    im = Image.composite(dark, im, wear.filter(ImageFilter.GaussianBlur(0.8)))
    return im


def placard(lines, w, h, seed=0, font_file=None):
    """M6: dark planks, cream lettering, the first line as big as the board allows, a thin rule between."""
    rng = random.Random(seed)
    im = Image.new("RGB", (w, h), (40, 26, 16))
    px = im.load()
    for y in range(h):
        band = (y // 60) % 2
        for x in range(w):
            n = rng.random() * 10 - 5 + (4 if band else 0)
            r, g, b = px[x, y]
            px[x, y] = (max(0, int(r + n)), max(0, int(g + n * 0.8)), max(0, int(b + n * 0.6)))
    d = ImageDraw.Draw(im)
    d.rectangle([10, 10, w - 11, h - 11], outline=(226, 204, 150), width=8)
    d.rectangle([26, 26, w - 27, h - 27], outline=(120, 96, 62), width=3)
    shares = [0.56, 0.44] if len(lines) == 2 else [1.0 / len(lines)] * len(lines)
    inner = h - 70
    y = 38
    for i, line in enumerate(lines):
        box = inner * shares[i]
        size = int(box * 0.86)
        font = ImageFont.truetype(font_file, size)
        while d.textlength(line, font=font) > w - 110 and size > 30:
            size -= 4
            font = ImageFont.truetype(font_file, size)
        tw = d.textlength(line, font=font)
        asc = font.getbbox(line)
        th = asc[3] - asc[1]
        ty = y + (box - th) / 2 - asc[1]
        d.text(((w - tw) / 2 + 5, ty + 6), line, font=font, fill=(14, 8, 5))
        d.text(((w - tw) / 2, ty), line, font=font, fill=(246, 230, 186), stroke_width=4, stroke_fill=(60, 38, 20))
        y += box
        if i == 0 and len(lines) > 1:
            d.line([(90, int(y)), (w - 90, int(y))], fill=(200, 170, 110), width=4)
    return im


def main():
    ap = argparse.ArgumentParser(description="paint the town sign boards")
    ap.add_argument("keys", nargs="*", help="only these sign keys (default: all)")
    ap.add_argument("--font", default=None, help="font file override")
    ap.add_argument("--out", default=None, help="output folder (default src/episode2/assets/town); streamed extras use src/episode2/extras/jail")
    args = ap.parse_args()
    chosen = font_path(args.font)
    out = Path(args.out) if args.out else OUT
    out.mkdir(parents=True, exist_ok=True)
    for i, (key, text) in enumerate(WORDS.items()):
        if args.keys and key not in args.keys:
            continue
        if key in PLACARDS:
            lines, pw, ph = PLACARDS[key]
            placard(lines, pw, ph, seed=i, font_file=chosen).save(out / f"sign_{key}.png")
        else:
            board(text, w=WIDTHS.get(key, 1024), seed=i, font_file=chosen).save(out / f"sign_{key}.png")
        print("sign", key, "->", chosen)
    for key, lines in NOTICES.items():
        if args.keys and key not in args.keys:
            continue
        notice(lines, font_file=chosen).save(out / f"sign_{key}.png")
        print("notice", key, "->", chosen)


if __name__ == "__main__":
    main()
