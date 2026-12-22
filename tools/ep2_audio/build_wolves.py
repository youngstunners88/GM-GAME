#!/usr/bin/env python3
"""The wolf pack's voices and the cliff-fall yell -> src/episode2/extras/audio/wolves/*.ogg (played by ep2_wolf_pack.gd / woods_quad.gd).

  python3 tools/ep2_audio/build_wolves.py <raw_dir>            generate missing raw takes, then trim / master all
  python3 tools/ep2_audio/build_wolves.py <raw_dir> --slice    master from the raw takes only

ElevenLabs key from env ELEVENLABS_API, never printed. Needs numpy + ffmpeg."""
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import build_stride as bs

bs.OUT = bs.ROOT / "src/episode2/extras/audio/wolves"
CLEAN = ", isolated field recording, no music, no human voice, no other animals"
# name: (prompt, seconds, peak, most seconds kept)
SFX = {
    "howl_1": ("A single lone grey wolf howling far away across a misty pine valley, long rising then slowly falling howl, natural outdoor echo" + CLEAN, 7, 0.75, 6.5),
    "howl_2": ("Two or three grey wolves answering each other with overlapping eerie howls in a forest, natural outdoor echo" + CLEAN, 8, 0.8, 7.0),
    "bark_1": ("A large wild wolf giving three deep aggressive warning barks, close, sharp and guttural" + CLEAN, 3, 0.9, 2.2),
    "bark_2": ("A large wild wolf bark-growling, two hoarse barks running into a snarl, close" + CLEAN, 3, 0.9, 2.4),
    "bark_3": ("A big wolf barking rapidly and furiously, close, threatening" + CLEAN, 3, 0.9, 2.4),
    "growl_1": ("A big wolf's very low continuous throat growl, close up, menacing, rumbling, lips curled" + CLEAN, 4, 0.8, 3.4),
    "growl_2": ("A wolf snarling through bared teeth, wet, vicious, close up" + CLEAN, 3, 0.85, 2.6),
    "bite_1": ("A wolf attack: one explosive vicious snarl with jaws snapping shut on cloth, very close" + CLEAN, 2, 0.95, 1.4),
    "bite_2": ("A wolf lunging and biting: savage short roar-snarl and teeth snap, very close" + CLEAN, 2, 0.95, 1.4),
    "yelp_1": ("A wolf struck and hurt, one sharp high yelp then a short whimper" + CLEAN, 2, 0.85, 1.4),
    "death_1": ("A wolf's dying yelp falling into a last fading whimper and breath" + CLEAN, 3, 0.8, 2.2),
    "pant_run": ("A wolf running hard past very close, fast paws on leaves and heavy rhythmic panting" + CLEAN, 4, 0.7, 3.4),
}
FALL = "[screaming, falling off a cliff] Whoa-oa-oa-oaaaaaah!"


def main():
    raw = Path(sys.argv[1])
    raw.mkdir(parents=True, exist_ok=True)
    bs.OUT.mkdir(parents=True, exist_ok=True)
    if "--slice" not in sys.argv:
        jobs = [(f"{bs.API}/sound-generation?output_format=mp3_44100_128", {"text": t, "duration_seconds": s, "prompt_influence": 0.55}, raw / f"{n}.mp3")
                for n, (t, s, _p, _k) in SFX.items()]
        jobs.append((f"{bs.API}/text-to-speech/{bs.VOICE}?output_format=mp3_44100_128",
                     {"text": FALL, "model_id": "eleven_v3", "voice_settings": {"stability": 0.0}}, raw / "fall_yell.mp3"))
        with ThreadPoolExecutor(3) as ex:
            list(ex.map(lambda j: None if j[2].exists() else bs.post(*j), jobs))
    for n, peak, keep in [(n, v[2], v[3]) for n, v in SFX.items()] + [("fall_yell", 0.9, 3.0)]:
        x = bs.highpass(bs.load(raw / f"{n}.mp3"), 60)
        e = bs.env(x, 30)
        on = np.nonzero(e > 0.06 * e.max())[0]
        y = bs.cut(x, on[0] - int(0.02 * bs.SR), min(on[-1] + int(0.15 * bs.SR), on[0] + int(keep * bs.SR)), 0.004, 0.18)
        bs.save(n, y * (peak / np.abs(y).max()))
        print("%-10s %.2f s" % (n, len(y) / bs.SR))


main()
