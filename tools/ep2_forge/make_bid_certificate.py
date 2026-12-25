"""Draw Lil Blunt's licence to bid (the paper he shows at the claim wagon and the hall door) as a parchment PNG."""
import math, random, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = sys.argv[1] if len(sys.argv) > 1 else "src/episode2/extras/auction/certificate/bid_certificate.jpg"
W, H = 768, 544
BOOK = "src/episode2/assets/weapons/armory/western_bookman.otf"
SERIF = "/usr/share/fonts/truetype/liberation/LiberationSerif-Italic.ttf"

rnd = random.Random(42)
img = Image.new("RGB", (W, H), (226, 206, 160))
px = img.load()
for y in range(H):
    for x in range(W):
        n = rnd.random() * 10 - 5
        edge = min(x, y, W - 1 - x, H - 1 - y)
        burn = max(0.0, 1.0 - edge / 70.0) ** 2 * 55
        r, g, b = px[x, y]
        px[x, y] = (int(r + n - burn), int(g + n - burn * 1.1), int(b + n - burn * 1.3))
img = img.filter(ImageFilter.GaussianBlur(0.6))
d = ImageDraw.Draw(img)
ink = (58, 34, 18)
gold = (150, 108, 32)
d.rectangle([22, 22, W - 23, H - 23], outline=ink, width=3)
d.rectangle([32, 32, W - 33, H - 33], outline=gold, width=2)
for cx, cy in [(32, 32), (W - 33, 32), (32, H - 33), (W - 33, H - 33)]:
    d.ellipse([cx - 9, cy - 9, cx + 9, cy + 9], outline=gold, width=2)


def font(path, size):
    try:
        return ImageFont.truetype(path, size)
    except OSError:
        return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf", size)


def centre(text, y, f, fill=ink):
    w = d.textlength(text, font=f)
    d.text(((W - w) / 2, y), text, font=f, fill=fill)


centre("GOLDMINE TOWN  ·  OFFICE OF CERTIFICATES", 52, font(BOOK, 22), gold)
centre("CERTIFICATE", 84, font(BOOK, 70))
centre("LICENCE TO BID  ·  GOLD RUSH AUCTION", 166, font(BOOK, 28))
d.line([120, 210, W - 120, 210], fill=gold, width=2)
centre("This paper certifies that the bearer", 228, font(SERIF, 26))
centre("LIL BLUNT", 266, font(BOOK, 52))
centre("holds a registered claim and is free to bid", 330, font(SERIF, 26))
centre("on the grounds of the Gold Rush Auction.", 362, font(SERIF, 26))
# the signature
sig = font(SERIF, 34)
d.text((96, 420), "Mike Dean", font=sig, fill=(30, 26, 60))
d.line([90, 462, 330, 462], fill=ink, width=2)
d.text((120, 468), "Minister of Certificates", font=font(SERIF, 20), fill=ink)
# the seal: red wax with a gold GM
sx, sy, sr = W - 120, H - 108, 52
wax = Image.new("RGBA", (W, H), (0, 0, 0, 0))
wd = ImageDraw.Draw(wax)
pts = []
for i in range(36):
    a = i / 36 * math.tau
    rr = sr + (6 if i % 2 else -2) + rnd.uniform(-2, 2)
    pts.append((sx + math.cos(a) * rr, sy + math.sin(a) * rr))
wd.polygon(pts, fill=(140, 20, 18, 255))
wd.ellipse([sx - sr + 12, sy - sr + 12, sx + sr - 12, sy + sr - 12], outline=(90, 10, 10, 255), width=3)
wax = wax.filter(ImageFilter.GaussianBlur(0.8))
img.paste(wax, (0, 0), wax)
gm = font(BOOK, 38)
w = d.textlength("GM", font=gm)
d.text((sx - w / 2, sy - 25), "GM", font=gm, fill=(222, 176, 70))
img.save(OUT, quality=88, optimize=True)
print("wrote", OUT, img.size)
