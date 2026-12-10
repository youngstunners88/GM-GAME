#!/usr/bin/env python3
"""Contact sheet + film for game captures (skill: game-film-proof).

The eye-pass half of the two-gate check (idea from mylxsw/cinematic-video-skill, MIT): every capture tool writes frames,
this tiles them, labelled, so a person (or Claude) looks at ALL of them at once, then cuts the same frames into an MP4.

  python3 tools/ep2_shots/contact_sheet.py sheet <out.jpg> <frame> [<frame> ...] [--cols 4] [--width 480] [--title T]
  python3 tools/ep2_shots/contact_sheet.py film  <out.mp4> <glob> [--fps 30]
  python3 tools/ep2_shots/contact_sheet.py pick  <out.jpg> <glob> <n> [--cols 4] [--title T]   (n frames evenly spread)

Labels are the file stems. A frame whose name contains "FAIL" or "swap" gets a red / yellow border, so the moments that matter
stand out on a sheet of dozens.
"""
import glob
import subprocess
import sys
from PIL import Image, ImageDraw, ImageFont


def _font(size):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf"):
        try:
            return ImageFont.truetype(p, size)
        except OSError:
            pass
    return ImageFont.load_default()


def _opt(args, name, default):
    if name in args:
        i = args.index(name)
        v = args[i + 1]
        del args[i:i + 2]
        return type(default)(v)
    return default


def sheet(out, frames, cols=4, width=480, title=""):
    if not frames:
        sys.exit("no frames")
    first = Image.open(frames[0])
    h = int(width * first.height / first.width)
    lab = 26
    top = 44 if title else 0
    rows = (len(frames) + cols - 1) // cols
    board = Image.new("RGB", (cols * (width + 6) + 6, top + rows * (h + lab + 6) + 6), (18, 18, 18))
    d = ImageDraw.Draw(board)
    f, ft = _font(16), _font(26)
    if title:
        d.text((8, 8), title, fill="white", font=ft)
    for i, p in enumerate(frames):
        im = Image.open(p).convert("RGB").resize((width, h))
        x = 6 + (i % cols) * (width + 6)
        y = top + 6 + (i // cols) * (h + lab + 6)
        stem = p.rsplit("/", 1)[-1].rsplit(".", 1)[0]
        col = (220, 40, 40) if "FAIL" in stem else (240, 200, 0) if "swap" in stem else None
        if col:
            d.rectangle((x - 4, y - 4, x + width + 3, y + h + lab + 1), outline=col, width=4)
        board.paste(im, (x, y))
        d.text((x + 4, y + h + 3), stem, fill="white", font=f)
    board.save(out, quality=88)
    print(f"sheet {out}: {len(frames)} frames")


def film(out, pattern, fps=30):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-framerate", str(fps), "-pattern_type", "glob", "-i", pattern,
                    "-vf", "scale=trunc(iw/2)*2:trunc(ih/2)*2", "-pix_fmt", "yuv420p", "-crf", "23", out], check=True)
    print(f"film {out}")


if __name__ == "__main__":
    a = sys.argv[1:]
    if not a:
        sys.exit(__doc__)
    cols, width, title, fps = _opt(a, "--cols", 4), _opt(a, "--width", 480), _opt(a, "--title", ""), _opt(a, "--fps", 30)
    cmd = a[0]
    if cmd == "sheet":
        sheet(a[1], a[2:], cols, width, title)
    elif cmd == "film":
        film(a[1], a[2], fps)
    elif cmd == "pick":
        fr = sorted(glob.glob(a[2]))
        n = int(a[3])
        step = max(1, (len(fr) - 1) / max(1, n - 1)) if len(fr) > 1 else 1
        sel = [fr[min(len(fr) - 1, round(i * step))] for i in range(min(n, len(fr)))]
        sheet(a[1], sel, cols, width, title)
    else:
        sys.exit(__doc__)
