"""Short, often repeated effects are WAV (IMA ADPCM), never OGG or MP3.

In a browser Godot 4.3 keeps every sound it has played: an OGG play costs about 127 KB of the 2 GB heap for good, an MP3 play 85 KB, an
ADPCM WAV play under 1 KB. Loops, songs and spoken lines start rarely and stay compressed.

  python3 tools/ep2_audio/oneshots_to_wav.py --check    # fails on a short OGG/MP3 effect in the folders below
  python3 tools/ep2_audio/oneshots_to_wav.py --apply    # converts them and points literal file names in src, tests and tools at the .wav
After --apply run Godot's --import, then `git add -f` the new .wav.import files (*.import is ignored)."""
import json
import pathlib
import re
import struct
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
E = "src/episode2/"
FOLDERS = [E + "extras/audio/" + d for d in ("stride", "horse", "horse/falls", "town", "town/celebration", "wolves", "trail", "trail/vulture", "river")] \
    + [E + "assets/audio", E + "assets/ufo"]
SHORT_S = 6.05
# played as a loop, or spoken
KEEP = re.compile(r"_loop$|^(ufo_hum|ufo_beam|vulture_wings|stampede_rumble|stampede_hooves|town_wind|town_saloon)$")
GUNS = re.compile(r"^ep2_(gun_fire_\d|revolver_(blast_\d|shot|hammer|empty)|mp18_shot_\d|tommy_shot_\d|shotgun_blast_\d|winchester_(shot_\d|lever|dry)"
                  r"|arrow_thunk|bow_loose|bear_hit)$")
IMPORT = """[remap]

importer="wav"
type="AudioStreamWAV"

[deps]

source_file="res://%s"

[params]

force/8_bit=false
force/mono=false
force/max_rate=false
force/max_rate_hz=44100
edit/trim=false
edit/normalize=false
edit/loop_mode=0
edit/loop_begin=0
edit/loop_end=-1
compress/mode=1
"""


def seconds(path):
    """Length of an OGG Vorbis file, from its own headers: the last page's sample count over the rate."""
    data = path.read_bytes()
    rate = struct.unpack_from("<I", data, data.index(b"\x01vorbis") + 12)[0]
    return struct.unpack_from("<q", data, data.rindex(b"OggS") + 6)[0] / rate


def spoken():
    bank = (ROOT / E / "audio/town_voice_bank.gd").read_text()
    return set(re.findall(r"/([A-Za-z0-9_]+)\.ogg", bank))


def wanted():
    lines = spoken()
    found = []
    for folder in FOLDERS:
        for f in sorted((ROOT / folder).glob("*.ogg")):
            if f.stem not in lines and not f.stem.startswith("vo_") and not KEEP.search(f.stem) and seconds(f) <= SHORT_S:
                found.append(f)
    found += [f for f in sorted((ROOT / "src/assets/sounds").glob("*.mp3")) if GUNS.match(f.stem)]
    return found


def unsettled():
    """WAVs in those folders whose ADPCM setting is not tracked: a clean import would store them raw, eight times the size."""
    tracked = set(subprocess.run(["git", "ls-files", "src"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split("\n"))
    out = []
    for folder in FOLDERS:
        for f in sorted((ROOT / folder).glob("*.wav")):
            settings = f.with_name(f.name + ".import")
            if settings.relative_to(ROOT).as_posix() not in tracked or "compress/mode=1" not in settings.read_text():
                out.append(f)
    return out


def convert(f):
    wav = f.with_suffix(".wav")
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", str(f), "-vn", "-ar", "44100", "-c:a", "pcm_s16le", "-map_metadata", "-1", str(wav)], check=True)
    wav.with_name(wav.name + ".import").write_text(IMPORT % wav.relative_to(ROOT).as_posix())
    f.unlink()
    f.with_name(f.name + ".import").unlink(missing_ok=True)


def point_at(names):
    """Literal `name.ogg` / `name.mp3` becomes `name.wav` in code, tests and tools."""
    rule = re.compile(r"(?<![A-Za-z0-9_])(%s)\.(ogg|mp3)" % "|".join(sorted(map(re.escape, names), key=len, reverse=True)))
    listed = subprocess.run(["git", "ls-files", "src", "tests", "tools"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split("\n")
    changed = []
    for name in listed:
        path = ROOT / name
        if path.suffix not in (".gd", ".tscn", ".tres") or not path.exists():
            continue
        text = path.read_text()
        new = rule.sub(r"\1.wav", text)
        if new != text:
            path.write_text(new)
            changed.append(name)
    return changed


if __name__ == "__main__":
    files = wanted()
    if "--apply" in sys.argv:
        for f in files:
            convert(f)
        print(json.dumps({"converted": len(files), "code": point_at([f.stem for f in files])}, indent=1))
    else:
        for f in files:
            print("leaks when repeated in a browser:", f.relative_to(ROOT))
        raw = unsettled()
        for f in raw:
            print("no tracked ADPCM setting (git add -f the .import):", f.relative_to(ROOT))
        print("one-shots: %d to convert, %d without their setting" % (len(files), len(raw)))
        sys.exit(1 if files or raw else 0)
