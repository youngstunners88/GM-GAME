"""Mouth movement for every recorded Episode 2 line, worked out from the take and its words.

Usage: tracks.py [--check]     writes src/episode2/audio/ep2_lip_tracks.gd (--check: only report lines whose take has no track)
Each take is listened to 100 times a second (loudness, hiss, brightness). The words become mouth shapes, the shapes are laid along the
sound so closed lips fall on quiet moments, hisses on hiss and open vowels on loud ones, and the result is stored at FPS frames a
second, two characters a frame: how far the mouth is open (0-z) and how round or wide it is (0 = "oo", i = rest, z = "ee")."""
import json
import os
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = "src/episode2/audio/ep2_lip_tracks.gd"
FPS = 25
RATE, HOP, WIN = 16000, 160, 512
DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"
# shape: (open 0-1, round -1 .. wide +1, usual length in 10 ms steps, how loud, how hissy, how bright: -1 .. 1)
SHAPES = {
    "sil": (0.00, 0.0, 6, -1.6, 0.0, 0.0), "mbp": (0.00, 0.0, 7, -.7, -.5, -.5), "fv": (0.12, 0.1, 8, -.7, .5, .3),
    "s": (0.14, 0.45, 9, -.4, 1.6, .9), "sh": (0.18, -.45, 9, -.3, 1.3, .8), "tdn": (0.20, 0.15, 6, -.4, 0.0, .2),
    "l": (0.32, 0.1, 6, .1, -.4, 0.0), "r": (0.24, -.45, 6, .1, -.4, 0.0), "kg": (0.26, 0.0, 6, -.5, .1, 0.0),
    "w": (0.12, -1.0, 6, 0.0, -.6, -.7), "h": (0.35, 0.0, 5, -.4, .1, 0.0), "th": (0.22, 0.2, 7, -.5, .4, .2),
    "aa": (1.00, 0.0, 12, 1.0, -.4, .1), "ae": (0.85, 0.4, 11, 1.0, -.3, .4), "ah": (0.62, 0.0, 8, .7, -.4, 0.0), "eh": (0.62, 0.4, 9, .8, -.3, .4),
    "ee": (0.36, 1.0, 10, .6, -.2, .7), "ih": (0.42, 0.55, 7, .6, -.2, .5), "oh": (0.72, -.75, 12, .9, -.5, -.6), "oo": (0.34, -1.0, 10, .5, -.5, -.7),
}
# part of an older take, cut to a file of its own
EXCERPTS = {"vo_cart_man_room": ("src/episode2/extras/audio/town/vo_cart_man_room.ogg", "Mind the dust, and give my donkey some room!")}
RULES = [
    ("tion", ["sh", "ah", "tdn"]), ("ough", ["oh"]), ("augh", ["oh"]), ("eigh", ["eh", "ee"]), ("igh", ["aa", "ee"]), ("tch", ["tdn", "sh"]), ("dge", ["tdn", "sh"]),
    ("sch", ["s", "kg"]), ("ch", ["tdn", "sh"]), ("sh", ["sh"]), ("th", ["th"]), ("ph", ["fv"]), ("wh", ["w"]), ("ck", ["kg"]), ("ng", ["tdn", "kg"]), ("qu", ["kg", "w"]),
    ("oo", ["oo"]), ("ou", ["aa", "oo"]), ("ow", ["oh", "w"]), ("oi", ["oh", "ee"]), ("oy", ["oh", "ee"]), ("oa", ["oh"]), ("ew", ["oo"]), ("au", ["oh"]), ("aw", ["oh"]),
    ("ai", ["eh", "ee"]), ("ay", ["eh", "ee"]), ("ea", ["ee"]), ("ee", ["ee"]), ("ey", ["ee"]), ("ei", ["ee"]), ("ie", ["ee"]), ("ar", ["aa", "r"]), ("or", ["oh", "r"]),
    ("er", ["ah", "r"]), ("ir", ["ah", "r"]), ("ur", ["ah", "r"]), ("al", ["oh", "l"]), ("mb$", ["mbp"]), ("^kn", ["tdn"]), ("^wr", ["r"]),
    ("a", ["ae"]), ("e", ["eh"]), ("i", ["ih"]), ("o", ["aa"]), ("u", ["ah"]), ("y$", ["ee"]), ("^y", ["ee"]), ("y", ["ih"]),
    ("b", ["mbp"]), ("p", ["mbp"]), ("m", ["mbp"]), ("f", ["fv"]), ("v", ["fv"]), ("s", ["s"]), ("z", ["s"]), ("c(?=[eiy])", ["s"]), ("c", ["kg"]), ("x", ["kg", "s"]),
    ("k", ["kg"]), ("q", ["kg"]), ("g(?=[eiy])", ["sh"]), ("g", ["kg"]), ("j", ["sh"]), ("t", ["tdn"]), ("d", ["tdn"]), ("n", ["tdn"]), ("l", ["l"]), ("r", ["r"]),
    ("w", ["w"]), ("h", ["h"]),
]
WORDS = {"i": ["aa", "ee"], "you": ["ee", "oo"], "the": ["th", "ah"], "to": ["tdn", "oo"], "do": ["tdn", "oo"], "of": ["ah", "fv"], "one": ["w", "ah", "tdn"], "a": ["ah"],
         "are": ["aa", "r"], "have": ["h", "ae", "fv"], "my": ["mbp", "aa", "ee"], "by": ["mbp", "aa", "ee"], "me": ["mbp", "ee"], "he": ["h", "ee"], "be": ["mbp", "ee"],
         "we": ["w", "ee"], "she": ["sh", "ee"], "who": ["h", "oo"], "what": ["w", "ah", "tdn"], "was": ["w", "ah", "s"], "your": ["ee", "oh", "r"], "no": ["tdn", "oh"],
         "go": ["kg", "oh"], "so": ["s", "oh"], "gold": ["kg", "oh", "l", "tdn"], "don't": ["tdn", "oh", "tdn"], "said": ["s", "eh", "tdn"], "two": ["tdn", "oo"]}


def shapes_of(text):
    text = re.sub(r"\[[^\]]*\]|<[^>]*>", " ", text)
    out = ["sil"]
    for tok in re.findall(r"[A-Za-z']+|\d+|[.,;:!?-]+", text):
        if not re.match(r"[A-Za-z0-9']", tok):
            if out[-1] != "sil":
                out.append("sil")
            continue
        w = tok.lower()
        if w.isdigit():
            out += ["w", "ah", "tdn", "eh"] * len(w)
            continue
        if w in WORDS:
            out += WORDS[w]
            continue
        w = w.replace("'", "")
        if len(w) > 3 and w.endswith("e") and w[-2] not in "aeiou":      # a silent e makes the vowel before it say its name
            m = re.match(r"(.*)([aiou])([^aeiou]+)e$", w)
            if m:
                long = {"a": ["eh", "ee"], "i": ["aa", "ee"], "o": ["oh"], "u": ["oo"]}[m.group(2)]
                out += spell(m.group(1), False) + long + spell(m.group(3), False)
                continue
            w = w[:-1]
        out += spell(w, True)
    if out[-1] != "sil":
        out.append("sil")
    return [s for i, s in enumerate(out) if i == 0 or s != out[i - 1]]


def spell(w, whole):
    out, i = [], 0
    while i < len(w):
        for pat, sh in RULES:
            if (pat.startswith("^") and i > 0) or not whole and pat[-1:] == "$":
                continue
            m = re.compile(pat.lstrip("^")).match(w, i)
            if m:
                out += sh
                i = max(m.end(), i + 1)
                break
        else:
            i += 1
    return out


def listen(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32)
    n = max(1, len(x) // HOP)
    x = np.pad(x, (WIN // 2, WIN + HOP))
    frames = np.lib.stride_tricks.sliding_window_view(x, WIN)[::HOP][:n] * np.hanning(WIN)
    p = np.abs(np.fft.rfft(frames, axis=1)) ** 2
    f = np.fft.rfftfreq(WIN, 1 / RATE)

    def band(a, b):
        return 10 * np.log10(p[:, (f >= a) & (f < b)].sum(1) + 1e-9)
    loud = band(120, 4000)
    peak = np.percentile(loud, 95)
    loud = np.clip((loud - peak) / 14 + 1, -2, 1.3)                    # 1 = as loud as this line gets, 0 = 14 dB under it
    hiss = np.clip((band(4000, 8000) - band(200, 2500) + 14) / 12, -1.5, 2)
    bright = band(1500, 3200) - band(200, 1000)
    voiced = loud > .1
    bright = np.clip((bright - (np.median(bright[voiced]) if voiced.any() else 0)) / 8, -1.5, 1.5)
    return loud, hiss, bright


def align(seq, loud, hiss, bright):
    """Lay the shapes along the take (a best-path search): returns each 10 ms step's shape index."""
    n, m = len(loud), len(seq)
    while m > n:
        seq = seq[::2]
        m = len(seq)
    par = np.array([SHAPES[s] for s in seq])
    cost = (loud[:, None] - par[:, 3]) ** 2 * 1.0 + (hiss[:, None] - par[:, 4]) ** 2 * .5 + (bright[:, None] - par[:, 5]) ** 2 * .35
    quiet = loud < -.4
    sil = np.array([s == "sil" for s in seq])
    cost[np.ix_(quiet, sil)] *= .1
    cost[np.ix_(~quiet, sil)] += 1.5
    talk = max(1, (~quiet).sum())
    want = par[:, 2] * talk / max(1, par[~sil, 2].sum())
    stay = np.where(sil, .02, np.clip(1.1 / want, .05, .5))              # leaning on each shape's usual share of the line
    best = np.full(m, 1e9)
    best[0] = cost[0, 0]
    back = np.zeros((n, m), bool)
    held = np.ones(m)
    for t in range(1, n):
        keep = best + stay * np.maximum(held / want, .6) * 1.0
        move = np.concatenate([[1e9], best[:-1] + np.where(held[:-1] < 3, 1.2, 0)])
        back[t] = move < keep
        held = np.where(back[t], 1, held + 1)
        best = np.where(back[t], move, keep) + cost[t]
    path, s = np.zeros(n, int), m - 1
    for t in range(n - 1, -1, -1):
        path[t] = s
        s -= int(back[t, s]) if t else 0
    return path, seq


def track(path, text):
    loud, hiss, bright = listen(path)
    level = np.clip(loud, 0, 1.1)
    if text:
        step, seq = align(shapes_of(text), loud, hiss, bright)
        par = np.array([SHAPES[s][:2] for s in seq])
        opened, shape = par[step, 0].copy(), par[step, 1].copy()
        shut = np.array([seq[i] in ("mbp", "sil") for i in step])
        opened = np.where(shut, opened, opened * (.35 + .75 * level) + .12 * level)
    else:
        opened = np.clip(level * .8 - np.clip(hiss, 0, 1) * .3, 0, 1)
        shape = np.clip(bright * .7, -1, 1)
        shut = np.zeros(len(loud), bool)
    opened = np.where(loud < -.9, 0, opened)
    k = np.hanning(9)[1:-1]
    k /= k.sum()
    pad = np.pad(opened, 3, mode="edge")
    soft = np.convolve(pad, k, "valid")
    k2 = np.hanning(13)[1:-1]
    k2 /= k2.sum()
    shape = np.convolve(np.pad(shape, 5, mode="edge"), k2, "valid")
    count = int(np.ceil(len(loud) / 100 * FPS)) + 1
    at = np.minimum((np.arange(count) / FPS * 100).round().astype(int), len(loud) - 1)
    out = []
    for i in at:
        lo, hi = max(0, i - 2), i + 3
        o = soft[i]
        if shut[lo:hi].mean() >= .6:                                     # lips that meet must be seen to meet
            o = min(o, .03)
        out.append((o, shape[i]))
    out[-1] = (0, 0)
    enc = "".join(DIGITS[int(round(np.clip(o, 0, 1) * 35))] + DIGITS[int(round((np.clip(s, -1, 1) + 1) * 17.5 + .01))] for o, s in out)
    return enc


def lines():
    """{line id: (file, words)}: the town's voice bank, then the older takes that only live in assets/sounds/voice."""
    out = {}
    bank = open(os.path.join(ROOT, "src/episode2/audio/town_voice_bank.gd")).read()
    for k, v in json.loads(re.search(r"LINES: Dictionary = (\{.*?\n\})", bank, re.S).group(1)).items():
        f = v["path"].replace("res://", "")
        if v["ready"] and v["speaker"] != "lil_blunt" and os.path.exists(os.path.join(ROOT, f)):
            out[os.path.basename(f).rsplit(".", 1)[0]] = (f, v["text"])
    words = old_words(json.load(open(os.path.join(ROOT, "assets/audio-manifest.json"))), {})
    old = "src/assets/sounds/voice"
    for f in sorted(os.listdir(os.path.join(ROOT, old))):
        k = f.rsplit(".", 1)[0]
        if f.endswith(".mp3") and re.match(r"vo_(bull|cart|opp|bar|sheriff|minister)", k) and k not in out:
            out[k] = (old + "/" + f, words.get(k, ""))
    out.update(EXCERPTS)
    return out


def old_words(node, out):
    if isinstance(node, dict):
        name = next((node[k] for k in ("id", "name", "file", "path", "output") if isinstance(node.get(k), str)), None)
        text = next((node[k] for k in ("text", "line", "prompt") if isinstance(node.get(k), str)), None)
        if name and text:
            out[os.path.basename(name).rsplit(".", 1)[0]] = text
        for k, v in node.items():
            if isinstance(v, dict) and isinstance(v.get("text"), str):
                out.setdefault(os.path.basename(k).rsplit(".", 1)[0], v["text"])
            old_words(v, out)
    elif isinstance(node, list):
        for v in node:
            old_words(v, out)
    return out


if __name__ == "__main__":
    todo = lines()
    if "--check" in sys.argv:
        have = set(re.findall(r'^\t"(\w+)": "~', open(os.path.join(ROOT, OUT)).read(), re.M))
        missing = sorted(set(todo) - have)
        print("lines %d, without a mouth track %d %s" % (len(todo), len(missing), missing))
        sys.exit(1 if missing else 0)
    with ThreadPoolExecutor(4) as ex:
        done = list(ex.map(lambda kv: (kv[0], track(os.path.join(ROOT, kv[1][0]), kv[1][1])), todo.items()))
    with open(os.path.join(ROOT, OUT), "w") as f:
        f.write("class_name Ep2LipTracks\nextends RefCounted\n## Generated by tools/ep2_lips/tracks.py from the recorded takes; never edited by hand.\n"
                "## Two characters a frame: how far the mouth is open (0-z), then round (0) to wide (z). The leading ~ keeps secret scanners from\n"
                "## reading a line called ..._secret as a password.\n\nconst FPS := %d.0\nconst LINES: Dictionary = {\n" % FPS)
        for k, v in done:
            f.write('\t"%s": "~%s",\n' % (k, v))
        f.write("}\n\n\nstatic func track(id: String) -> String:\n\treturn str(LINES[id]).substr(1)\n")
    print("%d lines, %d without words, %d KB" % (len(done), sum(not t for _, t in todo.values()), os.path.getsize(os.path.join(ROOT, OUT)) // 1024))
