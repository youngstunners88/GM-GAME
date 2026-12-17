"""FIX THE SHIT 6 boards (ep2-reference-match-loop): the founder's image | the old build's frame (optional) | the fixed frame, captioned.
  python3 tools/ep2_shots/fix6_board.py <out.jpg> "<title>" <his.jpg> [<before.png>] <after.png>
"""
import sys
from PIL import Image, ImageDraw

out, title, paths = sys.argv[1], sys.argv[2], sys.argv[3:]
labels = ["HIS FRAME (founder 2026-12-17)"] + (["OLD BUILD, same frame"] if len(paths) == 3 else []) + ["FIXED, same moment"]
H = 380
tiles = []
for p in paths:
    im = Image.open(p).convert("RGB")
    tiles.append(im.resize((int(im.width * H / im.height), H)))
W = sum(t.width for t in tiles) + 10 * (len(tiles) - 1)
board = Image.new("RGB", (W, H + 64), (18, 18, 18))
d = ImageDraw.Draw(board)
d.text((10, 6), title, fill=(255, 230, 120))
x = 0
for t, lab in zip(tiles, labels):
    board.paste(t, (x, 30))
    d.text((x + 8, H + 38), lab, fill=(230, 230, 230))
    x += t.width + 10
board.save(out, quality=88)
print("board", out)
