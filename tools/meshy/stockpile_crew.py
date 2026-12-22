#!/usr/bin/env python3
"""The Stockpile's labour crew: T-pose still -> Meshy 7 model, rig and one work clip, bought through Muapi.

  python3 tools/meshy/stockpile_crew.py stills [id ...]     GPT Image 2 stills into design/ep2/stockpile/crew-20261222/refs
  python3 tools/meshy/stockpile_crew.py models [id ...]     Meshy 7 (T-pose, rig, clip) into .farm/3d/crew_<id>, all at once
  python3 tools/meshy/stockpile_crew.py finish [id ...]     metre-scaled, clip-less, 1024 px bodies -> src/episode2/extras/stockpile/crew

Key: MUAPI_API_KEY from the environment. An existing output is never bought again.
"""
import json
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WORK = ROOT / "design/ep2/stockpile/crew-20261222"
sys.path[:0] = [str(ROOT / "tools/ep2_film"), str(ROOT / "tools/meshy")]
import muapi_film  # noqa: E402


def still(c, common):
    out = WORK / "refs" / f"{c['id']}.png"
    if out.with_suffix(".jpg").exists():
        out = out.with_suffix(".jpg")
    if not out.exists():
        muapi_film.run("gpt-image-2-text-to-image", {"prompt": common + c["prompt"], "aspect_ratio": "1:1",
                                                    "resolution": "2K", "quality": "high"}, str(out))
    return out


def model(c):
    out = ROOT / ".farm/3d" / f"crew_{c['id']}"
    if (out / "receipt.json").exists():
        return 0
    sets = {"pose_mode": "t-pose", "topology": "triangle", "target_polycount": 16000, "should_remesh": True, "should_texture": True,
            "enable_pbr": True, "enable_rigging": True, "rigging_height_meters": c["h"], "enable_animation": True, "animation_action_id": c["action"]}
    cmd = [sys.executable, str(ROOT / "tools/ep2_forge/muapi_3d.py"), "run", "meshy-v7-image-to-3d", "--images",
           str(WORK / "refs" / f"{c['id']}.jpg"), "--out", str(out)]
    for k, v in sets.items():
        cmd += ["--set", f"{k}={json.dumps(v)}"]
    return subprocess.run(cmd, check=False).returncode


def finish(c):
    """The rigged GLB without its animation (the crew shares one clip set), armature scale baked, textures at the pack's size."""
    import townfolk_batch as tb
    src = ROOT / ".farm/3d" / f"crew_{c['id']}" / "out_2.glb"
    js, binc = tb._read_glb(src)
    tmp = src.with_name("body.glb")
    js.pop("animations", None)
    tb._write_glb(tmp, js, binc)
    tb.normalize_armature(tmp)
    dst = ROOT / "src/episode2/extras/stockpile/crew" / f"crew_{c['id']}.glb"
    dst.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run([sys.executable, str(ROOT / "tools/meshy/shrink_glb.py"), str(tmp), str(dst), "--max", "1024", "--aux-max", "256"], check=True)
    return dst.stat().st_size


def main():
    spec = json.loads((WORK / "cast.json").read_text())
    want = set(sys.argv[2:])
    crew = [c for c in spec["crew"] if not want or c["id"] in want]
    with ThreadPoolExecutor(4) as ex:
        if sys.argv[1] == "stills":
            print(list(ex.map(lambda c: str(still(c, spec["common"])), crew)))
        elif sys.argv[1] == "models":
            print(list(ex.map(model, crew)))
        else:
            print([finish(c) for c in crew])


if __name__ == "__main__":
    main()
