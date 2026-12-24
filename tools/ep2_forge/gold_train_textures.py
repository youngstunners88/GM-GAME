"""Cut the GoldMine train's game textures out of its reference elevations (artifacts/.../train_288).

    python3 tools/ep2_forge/gold_train_textures.py      # writes src/episode2/extras/train/*.jpg and gold_train_atlas.json

The atlas json is read by tools/ep2_blender/build_gold_train.py: re-run that after moving a cell.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
REF = ROOT / "artifacts/episode2-gold-mine/references/train_288"
OUT = ROOT / "src/episode2/extras/train"
W, H = 2048, 1024
# name: (picture, crop box in it, cell in the atlas)
CELLS = {
    "tender": ("side", (1790, 686, 2416, 882), (0, 0, 1020, 326)),
    "clere": ("cars", (1012, 535, 1682, 580), (0, 334, 1020, 402)),
    "coach": ("cars", (922, 620, 1763, 854), (0, 410, 1020, 694)),
    "vault": ("vault", (368, 352, 2308, 1040), (0, 702, 908, 1024)),
    "ore": ("cars", (1874, 703, 2501, 853), (1028, 534, 2048, 778)),
    "cab": ("side", (1432, 472, 1720, 798), (1028, 0, 1496, 526)),
    "lamp": ("side", (298, 436, 388, 552), (1504, 0, 1752, 320)),
}
VAULT_PX_PER_M, VAULT_DOOR = 295.0, (1325, 705, 270)


def tile(name, size, gain=1.0):
    """Make the plate wrap: cross-fade each edge into the half-shifted picture."""
    a = np.asarray(Image.open(REF / f"{name}.jpg").resize((size, size), 1), np.float32)
    for axis in (0, 1):
        b = np.roll(a, size // 2, axis)
        t = np.abs(np.linspace(-1, 1, size))
        w = np.clip((t - 0.62) / 0.34, 0, 1).reshape((-1, 1, 1) if axis == 0 else (1, -1, 1))
        a = a * (1 - w) + b * w
    if name == "iron":                        # lift the rust and the scuffs out of the black so they read at track distance
        mean = a.mean((0, 1), keepdims=True)
        warm = np.clip((a[..., 0] - a[..., 2] - 6) / 22, 0, 1)[..., None]
        a = mean + (a - mean) * 1.7
        a = a * (1 - warm * 0.6) + np.array([112, 68, 42], np.float32) * warm * 0.6 + a * warm * 0.25
    Image.fromarray(np.clip(a * gain, 0, 255).astype(np.uint8)).save(OUT / f"train_{name}.jpg", quality=90)


def day_plate(digits):
    """A sister of the DAY 288 plate carrying other digits, set from its own 2 and 8 on its own black field."""
    a = np.asarray(Image.open(REF / "day288.jpg").convert("RGB")).copy()
    top, bottom = 284, 704
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    field = np.hypot(xx - 511, yy - 510) < 404                      # inside the ring's inner line
    band = field & (yy >= top) & (yy < bottom)
    dark = a[band & (a.max(2) < 45)]
    ink = np.where(field[..., None], a, 0)
    glyph = {"2": Image.fromarray(ink[top:bottom, 126:376]), "8": Image.fromarray(ink[top:bottom, 386:638])}
    a[band] = dark[np.random.default_rng(288).integers(0, len(dark), int(band.sum()))]
    out = Image.fromarray(a)
    w = min(252, 772 // len(digits))
    x = 511 - w * len(digits) // 2
    for d in digits:
        g = np.asarray(glyph[d].resize((w, bottom - top), 1))
        under = np.asarray(out.crop((x, top, x + w, bottom)))
        out.paste(Image.fromarray(np.maximum(g, under)), (x, top))
        x += w
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGB", (W, H), (28, 26, 25))
    atlas = {}
    for name, (pic, box, cell) in CELLS.items():
        im = Image.open(REF / f"{pic}.jpg").crop(box)
        sheet.paste(im.resize((cell[2] - cell[0], cell[3] - cell[1]), 1), cell[:2])
        atlas[name] = [(cell[0] + 1) / W, (cell[1] + 1) / H, (cell[2] - 1) / W, (cell[3] - 1) / H]
    x0, y0, x1, y1 = CELLS["vault"][1]
    k = VAULT_PX_PER_M
    atlas["_vault"] = {"half": (x1 - x0) / 2 / k, "height": (y1 - y0) / k,
                       "door": [(VAULT_DOOR[0] - (x0 + x1) / 2) / k, (y1 - VAULT_DOOR[1]) / k, VAULT_DOOR[2] / k]}
    sheet.save(OUT / "train_sides.jpg", quality=92)
    # what glows on the cars: the lamplit glass, and the gold lettering and lining at a third of that
    a = np.asarray(sheet, np.float32)
    warm = np.clip((a[..., 0] - 105) / 90, 0, 1) * np.clip((a[..., 0] - a[..., 2] - 25) / 50, 0, 1)
    keep = np.zeros((H, W), np.float32)
    for name in ("tender", "vault", "ore", "coach"):
        x0, y0, x1, y1 = CELLS[name][2]
        keep[y0:y1, x0:x1] = 0.33
    keep[334:402, :1020] = 1
    keep[432:585, 60:960] = 1
    Image.fromarray((a * (warm * keep)[..., None]).astype(np.uint8)).resize((W // 2, H // 2), 1).save(OUT / "train_glow.jpg", quality=85)
    Image.open(REF / "day288.jpg").crop((2, 5, 1021, 1015)).resize((512, 512), 1).save(OUT / "day288_medallion.jpg", quality=93)
    for days in ("888", "2888"):
        day_plate(days).crop((2, 5, 1021, 1015)).resize((512, 512), 1).save(OUT / f"day{days}_medallion.jpg", quality=93)
    tile("iron", 512, 1.25)
    tile("brass", 512)
    tile("wood", 512)
    (Path(__file__).parent / "gold_train_atlas.json").write_text(json.dumps(atlas, indent=1) + "\n")
    print("ok", sorted(p.name for p in OUT.iterdir()))


if __name__ == "__main__":
    main()
