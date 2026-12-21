#!/usr/bin/env python3
"""The auction hall's five standing guests (bidder, lady, youth, matron, elder) as Meshy people, replacing the MPFB stand-ins.
Same steps as townfolk_batch.py (rig -> clips -> rename/flatten -> PBR graft -> shrink) starting from text-to-3D T-pose models,
each with its own idle, talk, bid and cheer clips from the Meshy library, so no clip is retargeted onto a foreign rest pose.

  python3 tools/meshy/auction_crowd_batch.py seed   # write the model + rig task ids below into the manifest (spends nothing)
  python3 tools/meshy/auction_crowd_batch.py run    # resumable: clips (3 credits each) then the game files
  python3 tools/meshy/auction_crowd_batch.py finish # rebuild the game files from saved tasks

Manifest: design/ep2/auction/crowd-meshy-20261221/manifest.json. Key: MESHY_API_KEY from the environment, never printed.
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import townfolk_batch as tb  # noqa: E402

tb.REFS = tb.ROOT / "design/ep2/auction/crowd-meshy-20261221"
tb.WORK = tb.REFS
tb.OUT = tb.ROOT / "src/episode2/extras/people"

# id -> (textured text-to-3D task, rig task)
TASKS = {
    "bidder": ("01a296f9-c93f-703a-95e9-1615caa41493", "01a296fb-6b5c-73da-aae9-3c572f481a63"),
    "lady": ("01a296f9-d232-73d7-bff5-2413ff1303ce", "01a296fb-7c7b-76ef-86af-9608d0c76f3c"),
    "youth": ("01a296f9-e03f-77de-b96d-4ce00cdccca7", "01a296fb-90c2-74d5-98e9-ac7b5774f27f"),
    "matron": ("01a296f9-ea67-7591-bac2-dd7694816631", "01a296fb-a436-733b-a09d-f320652fe0ad"),
    "elder": ("01a296f9-f220-74ca-87da-b9be6d1da625", "01a296fb-c021-7153-bfda-e5074189118c"),
}
tb.CAST = [
    {"id": "bidder", "ref": "", "file": "auction_guest_bidder.glb", "h": 1.76, "clips": {"Idle": 251, "Talk": 56, "Bid": 306, "Cheer": 298}},
    {"id": "lady", "ref": "", "file": "auction_guest_lady.glb", "h": 1.64, "clips": {"Idle": 252, "Talk": 309, "Bid": 306, "Cheer": 303}},
    {"id": "youth", "ref": "", "file": "auction_guest_youth.glb", "h": 1.80, "clips": {"Idle": 253, "Talk": 313, "Bid": 306, "Cheer": 59}},
    {"id": "matron", "ref": "", "file": "auction_guest_matron.glb", "h": 1.60, "clips": {"Idle": 251, "Talk": 310, "Bid": 306, "Cheer": 301}},
    {"id": "elder", "ref": "", "file": "auction_guest_elder.glb", "h": 1.66, "clips": {"Idle": 599, "Talk": 314, "Bid": 306, "Cheer": 298}},
]

_req = tb._req


def _text_req(method: str, path: str, *a, **k):
    # the models are text-to-3D tasks (API v2): the shared pipeline asks the v1 image-to-3D endpoint for them
    if not path.startswith("/image-to-3d/"):
        return _req(method, path, *a, **k)
    base = tb.API
    tb.API = base.replace("/v1", "/v2")
    try:
        return _req(method, path.replace("/image-to-3d/", "/text-to-3d/"), *a, **k)
    finally:
        tb.API = base


tb._req = _text_req


def seed() -> int:
    m = tb._load()
    for c in tb.CAST:
        model, rig = TASKS[c["id"]]
        row = m["people"].setdefault(c["id"], {"file": c["file"], "ref": "", "h": c["h"]})
        row.update({"model_task": model, "model_ok": True, "rig_task": rig})
    tb._save(m)
    print("seeded", list(TASKS))
    return 0


if __name__ == "__main__":
    if sys.argv[1:2] == ["seed"]:
        sys.exit(seed())
    sys.exit(tb.main())
