#!/usr/bin/env python3
"""Write Dude's standing idle into his GLB: weight on his feet, knees nearly straight, arms hanging, boots planted, breathing and a slow
shift of weight from one leg to the other. Only the `idle` clip is replaced; the skin, face, rig and other clips keep their bytes.

  python3 tools/ep2_forge/dude_idle.py src/episode2/assets/town/dude_stable_owner.glb

Run it after `tools/ep2_forge/dude_face_rebuild.py`, which starts from a GLB with the model's stock idle. Running it twice changes nothing.
The hands and fingers hang as they do on average through his own walk clip. Needs numpy.
"""
import json
import struct
import sys

import numpy as np

SECONDS, BREATHS, KEYS = 12.0, 3, 121       # one weight shift there and back per loop
STANCE = 0.076                              # half the distance between his ankles (skeleton units: he is 1.0 tall)
STAGGER = 0.012                             # left boot ahead of the right
TOES_OUT, KNEES_OUT = np.radians(1.0), np.radians(9.0)   # on top of the way his boots already point
SHIFT, PELVIS_ROLL = 0.019, np.radians(2.6)
FIRM_KNEE = np.radians(5.0)                 # bend of the leg that carries him
ARM_OUT, ARM_FORWARD, ELBOW = np.radians(13.0), np.radians(-2.0), np.radians(17.0)
X, Y, Z = np.eye(3)                         # his left, up, the way he faces
COMP = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def q_mat(q):
    x, y, z, w = np.asarray(q, float) / np.linalg.norm(q)
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def mat_q(m):
    k = np.array([[m[0, 0] - m[1, 1] - m[2, 2], 0, 0, 0], [m[0, 1] + m[1, 0], m[1, 1] - m[0, 0] - m[2, 2], 0, 0],
                  [m[0, 2] + m[2, 0], m[1, 2] + m[2, 1], m[2, 2] - m[0, 0] - m[1, 1], 0],
                  [m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], m[0, 0] + m[1, 1] + m[2, 2]]]) / 3.0
    return np.linalg.eigh(k, UPLO="L")[1][:, -1]


def spin(axis, angle):
    return q_mat(np.append(axis / np.linalg.norm(axis) * np.sin(angle / 2), np.cos(angle / 2)))


def between(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    c = np.cross(a, b)
    return np.eye(3) if np.linalg.norm(c) < 1e-9 else spin(c, np.arctan2(np.linalg.norm(c), a @ b))


class Glb:
    def __init__(self, path):
        raw = open(path, "rb").read()
        n = struct.unpack_from("<I", raw, 12)[0]
        self.path, self.doc, self.blob = path, json.loads(raw[20:20 + n]), raw[28 + n:]
        self.nodes = self.doc["nodes"]
        self.idx = {x.get("name", "").split(":")[-1]: i for i, x in enumerate(self.nodes)}
        self.parent = {c: i for i, x in enumerate(self.nodes) for c in x.get("children", [])}

    def read(self, i):
        a = self.doc["accessors"][i]
        v = self.doc["bufferViews"][a["bufferView"]]
        out = np.frombuffer(self.blob, COMP[a["componentType"]], a["count"] * WIDTH[a["type"]], v.get("byteOffset", 0) + a.get("byteOffset", 0))
        out = out.reshape(a["count"], -1).astype(float)
        return out / 32767.0 if a.get("normalized") and a["componentType"] == 5122 else out

    def clip(self, name):
        return next(a for a in self.doc["animations"] if a["name"].lower().startswith(name))

    def write(self, extra):
        """Save with `extra` (bytes, one per new bufferView already in the doc) and without the arrays nothing points at any more."""
        doc = self.doc
        slots = [(p, "indices") for m in doc["meshes"] for p in m["primitives"]]
        slots += [(p["attributes"], k) for m in doc["meshes"] for p in m["primitives"] for k in p["attributes"]]
        slots += [(s, "inverseBindMatrices") for s in doc["skins"]] + [(s, k) for a in doc["animations"] for s in a["samplers"] for k in ("input", "output")]
        used = sorted({o[k] for o, k in slots})
        for o, k in slots: o[k] = used.index(o[k])
        doc["accessors"] = [doc["accessors"][i] for i in used]
        holders = doc["accessors"] + [i for i in doc["images"] if "bufferView" in i]
        keep, old, out, views = sorted({h["bufferView"] for h in holders}), doc["bufferViews"], bytearray(), []
        first_new = len(old) - len(extra)
        for i in keep:
            v = dict(old[i])
            data = extra[i - first_new] if i >= first_new else self.blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
            out += b"\0" * (-len(out) % 4)
            v["byteOffset"] = len(out)
            out += data
            views.append(v)
        for h in holders: h["bufferView"] = keep.index(h["bufferView"])
        out += b"\0" * (-len(out) % 4)
        doc["bufferViews"], doc["buffers"] = views, [{"byteLength": len(out)}]
        text = json.dumps(doc, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        with open(self.path, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(out)) + struct.pack("<I4s", len(text), b"JSON") + text
                    + struct.pack("<I4s", len(out), b"BIN\0") + out)


class Body:
    """The rig as local rotations, with world-space edits."""
    def __init__(self, g):
        self.g = g
        self.bones = [i for i in g.doc["skins"][0]["joints"]]
        self.rot = {i: q_mat(g.nodes[i].get("rotation", [0, 0, 0, 1])) for i in self.bones}
        self.pos = {i: np.array(g.nodes[i].get("translation", [0, 0, 0]), float) for i in self.bones}

    def copy(self):
        b = Body.__new__(Body)
        b.g, b.bones, b.rot, b.pos = self.g, self.bones, dict(self.rot), dict(self.pos)
        return b

    def world(self, i):
        if i not in self.rot: return np.eye(3), np.zeros(3)
        r, p = self.world(self.g.parent.get(i, -1))
        return r @ self.rot[i], p + r @ self.pos[i]

    def at(self, name): return self.world(self.g.idx[name])[1]
    def basis(self, name): return self.world(self.g.idx[name])[0]

    def set_basis(self, name, basis):
        i = self.g.idx[name]
        self.rot[i] = self.world(self.g.parent.get(i, -1))[0].T @ basis

    def turn(self, name, axis, angle): self.set_basis(name, spin(axis, angle) @ self.basis(name))
    def aim(self, name, child, way): self.set_basis(name, between(self.at(child) - self.at(name), way) @ self.basis(name))


def hang(g, body):
    """Arms, hands and fingers from the average of the walk, then the arms set to hang evenly on both sides."""
    clip = g.clip("walk")
    for c in clip["channels"]:
        name = g.nodes[c["target"]["node"]]["name"].split(":")[-1]
        if c["target"]["path"] != "rotation" or not any(k in name for k in ("Shoulder", "Arm", "Hand")): continue
        q = g.read(clip["samplers"][c["sampler"]]["output"])
        q = q * np.where(q @ q[0] < 0, -1, 1)[:, None]
        body.rot[c["target"]["node"]] = q_mat(q.mean(0))


def arms(body, breath, swing):
    for side, s in (("Left", 1.0), ("Right", -1.0)):
        out = ARM_OUT + np.radians(0.7) * breath
        fore = ARM_FORWARD + swing
        body.aim(side + "Arm", side + "ForeArm", np.array([s * np.sin(out), -np.cos(out), np.sin(fore)]))
        bend = ELBOW + fore + np.radians(0.8) * breath
        body.aim(side + "ForeArm", side + "Hand", np.array([s * np.sin(out * 0.35), -np.cos(bend), np.sin(bend)]))


def leg(body, side, s, boot, toe_basis):
    """Ankle on `boot`, the knee over the toes, the sole flat."""
    hip = body.at(side + "UpLeg")
    a = np.linalg.norm(body.at(side + "Leg") - hip)
    b = np.linalg.norm(body.at(side + "Foot") - body.at(side + "Leg"))
    line = boot - hip
    d = min(np.linalg.norm(line), (a + b) * 0.99999)
    line /= np.linalg.norm(line)
    pole = spin(Y, s * KNEES_OUT) @ Z
    pole -= line * (pole @ line)
    ca = (a * a + d * d - b * b) / (2 * a * d)
    knee = hip + a * (line * ca + pole / np.linalg.norm(pole) * np.sqrt(max(0.0, 1 - ca * ca)))
    body.aim(side + "UpLeg", side + "Leg", knee - hip)
    body.aim(side + "Leg", side + "Foot", boot - knee)
    body.set_basis(side + "Foot", toe_basis)


def pose(base, rest, t):
    """The body at `t` (0..1 of the loop)."""
    body = base.copy()
    wave = 2 * np.pi * t
    side = np.tanh(1.7 * np.sin(wave)) / np.tanh(1.7)                  # +1 on his left leg, -1 on his right, resting at each
    lag = np.tanh(1.7 * np.sin(wave - 0.35)) / np.tanh(1.7)
    breath = np.sin(BREATHS * wave) + 0.18 * np.sin(2 * BREATHS * wave)
    hips = body.g.idx["Hips"]
    body.turn("Hips", Z, PELVIS_ROLL * side)                           # the hip of the leg he rests drops
    body.turn("Hips", Y, np.radians(1.6) * side)
    boots = {"Left": np.array([STANCE, rest.at("LeftFoot")[1], rest.at("LeftFoot")[2] + STAGGER]),
             "Right": np.array([-STANCE, rest.at("RightFoot")[1], rest.at("RightFoot")[2] - STAGGER])}
    body.pos[hips] = np.array([SHIFT * side, rest.pos[hips][1], rest.pos[hips][2] - 0.006 + 0.0025 * np.sin(2 * wave + 0.6)])
    drop = []
    for k in ("Left", "Right"):                                        # how far down brings each leg to its firm bend
        hip, a = body.at(k + "UpLeg"), np.linalg.norm(rest.at(k + "Leg") - rest.at(k + "UpLeg"))
        b = np.linalg.norm(rest.at(k + "Foot") - rest.at(k + "Leg"))
        reach = np.sqrt(a * a + b * b + 2 * a * b * np.cos(FIRM_KNEE))
        flat = np.hypot(hip[0] - boots[k][0], hip[2] - boots[k][2])
        drop.append(hip[1] - boots[k][1] - np.sqrt(reach * reach - flat * flat))
    soft = 0.0006
    body.pos[hips][1] -= soft * np.log(np.exp(np.array(drop) / soft).sum())
    for k, s in (("Left", 1.0), ("Right", -1.0)):
        leg(body, k, s, boots[k], spin(Y, s * TOES_OUT) @ rest.basis(k + "Foot"))
    body.turn("Spine", Z, -PELVIS_ROLL * 0.75 * side)
    body.turn("Spine1", Z, -PELVIS_ROLL * 0.55 * lag)
    body.turn("Spine1", X, np.radians(-0.7) * breath)
    body.turn("Spine2", X, np.radians(-0.9) * breath)
    body.turn("Spine2", Y, np.radians(-1.2) * lag)
    for k, s in (("Left", 1.0), ("Right", -1.0)):
        body.turn(k + "Shoulder", Z, s * np.radians(1.3) * breath)
    arms(body, breath, np.radians(1.4) * np.sin(wave - 0.8))
    body.turn("Neck", X, np.radians(0.9) * breath + np.radians(1.0))
    body.turn("Head", X, np.radians(0.7) * breath + np.radians(0.8) * np.sin(2 * wave + 1.0))
    body.turn("Head", Y, np.radians(3.2) * np.sin(wave + 0.5) + np.radians(1.4) * np.sin(2 * wave))
    return body


def main(path):
    g = Glb(path)
    rest = Body(g)
    base = rest.copy()
    hang(g, base)
    frames = [pose(base, rest, k / (KEYS - 1)) for k in range(KEYS)]
    doc, extra = g.doc, []

    def add(array, kind, comp, **more):
        doc["bufferViews"].append({"buffer": 0, "byteLength": array.nbytes})
        extra.append(array.tobytes())
        doc["accessors"].append(dict({"bufferView": len(doc["bufferViews"]) - 1, "componentType": comp, "count": len(array), "type": kind}, **more))
        return len(doc["accessors"]) - 1

    times = np.linspace(0, SECONDS, KEYS, dtype="<f4")
    every = add(times, "SCALAR", 5126, min=[0.0], max=[float(times[-1])])
    ends = add(times[[0, -1]], "SCALAR", 5126, min=[0.0], max=[float(times[-1])])
    clip = g.clip("idle")
    clip["samplers"], clip["channels"] = [], []

    def track(bone, what, array, kind, comp, **more):
        still = np.ptp(array.astype(float), axis=0).max() == 0
        clip["samplers"].append({"input": ends if still else every, "output": add(array[[0, -1]] if still else array, kind, comp, **more), "interpolation": "LINEAR"})
        clip["channels"].append({"sampler": len(clip["samplers"]) - 1, "target": {"node": bone, "path": what}})

    hips = g.idx["Hips"]
    track(hips, "translation", np.array([f.pos[hips] for f in frames], "<f4"), "VEC3", 5126)
    for i in rest.bones:
        if g.nodes[i]["name"].endswith(("4", "_End")): continue
        q = np.array([mat_q(f.rot[i]) for f in frames])
        for k in range(1, KEYS):
            if q[k] @ q[k - 1] < 0: q[k] = -q[k]
        track(i, "rotation", np.round(q * 32767).astype("<i2"), "VEC4", 5122, normalized=True)
    g.write(extra)
    print("%s: idle %.0f s, %d tracks" % (path, SECONDS, len(clip["channels"])))


if __name__ == "__main__":
    main(sys.argv[1])
