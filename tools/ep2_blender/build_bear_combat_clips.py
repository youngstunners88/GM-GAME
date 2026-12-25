"""Author bear-specific combat + locomotion clips on the shipping bear rig (headless Blender).

blender -b --python tools/ep2_blender/build_bear_combat_clips.py -- <bear_rigged.glb> <out_clips.glb> [stills_dir] [--river]

Clips (30 fps, armature-only GLB, same bone names + rest as bear_rigged.glb so Ep2Actor.add_all_clips merges them):
  Bear_Walk   loop 1.2 s  lumbering shuffle: hips sway, heavy stride, counter-swinging arms, head roll
  Bear_Run    loop 0.7 s  charge: two long strides, legs alternate, planted foot sweeps back at the played speed, head low
  Bear_Swipe  one-shot    rear up, cock the striking paw high, then a fast diagonal claw slash with a body twist
  Bear_Bite   one-shot    draw back, lunge head-first with paws grabbing, shake the head side to side, release

With --river the file holds the river set instead (src/episode2/extras/bears/bear_river_clips.glb):
  Bear_Swim   loop 1.1 s  prone paddle: forelimbs pull in turn, head held out of the water, hind legs kick
  Bear_Dive   one-shot    crouch, spring off the bank stretched out, over into the water head and paws first
  Bear_Haul   loop 1.3 s  chest-deep, both forelimbs hooked over an edge ahead, throwing his weight back on it

Authoring frame (world axes of the armature, character faces -Y, up +Z, character left = +X, T-pose rest):
every bone gets an extra world-axes rotation `d` (Euler ZYX degrees: Z first, then Y, then X) on top of its parent's
accumulated rotation, converted to the bone's local frame: L = R^-1 (Wp^-1 d Wp) R  (R = bone rest rotation).
"""
import math
import os
import sys

import bpy
from mathutils import Euler, Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
RIVER = "--river" in args
args = [a for a in args if a != "--river"]
SRC, OUT = args[0], args[1]
STILLS = args[2] if len(args) > 2 else ""
FPS = 30

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = FPS            # glTF timestamps = frame / scene fps; Godot plays them in seconds
bpy.context.scene.render.fps_base = 1.0
bpy.ops.import_scene.gltf(filepath=SRC)
arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
for o in [o for o in bpy.data.objects if o.type == "MESH" and o.name != "char1"]:
    bpy.data.objects.remove(o, do_unlink=True)          # the stray Icosphere
body = bpy.data.objects.get("char1")
for a in list(bpy.data.actions):
    bpy.data.actions.remove(a)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="POSE")
PB = arm.pose.bones
REST = {b.name: b.matrix_local.to_3x3() for b in arm.data.bones}
PARENT = {b.name: (b.parent.name if b.parent else None) for b in arm.data.bones}
ORDER = []                                  # parents before children
for b in arm.data.bones:
    if b.parent is None:
        ORDER.append(b.name)
i = 0
while i < len(ORDER):
    for c in arm.data.bones[ORDER[i]].children:
        ORDER.append(c.name)
    i += 1


def d_mat(v):
    return Euler((math.radians(v[0]), math.radians(v[1]), math.radians(v[2])), "ZYX").to_matrix()


def apply_pose(pose, hips_cm=(0.0, 0.0, 0.0)):
    """pose: bone -> (rx, ry, rz) world-axes degrees. Children inherit the parent's accumulated rotation."""
    W = {}
    for n in ORDER:
        p = PARENT[n]
        Wp = W[p] if p else Matrix.Identity(3)
        d = d_mat(pose.get(n, (0, 0, 0)))
        W[n] = d @ Wp
        local = REST[n].inverted() @ (Wp.inverted() @ d @ Wp) @ REST[n]
        pb = PB[n]
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = local.to_quaternion()
        if n == "Hips":
            pb.location = REST[n].inverted() @ Vector(hips_cm)


def key(frame):
    for n in ORDER:
        PB[n].keyframe_insert("rotation_quaternion", frame=frame)
    PB["Hips"].keyframe_insert("location", frame=frame)


def make_action(name, frames, fn, loop):
    act = bpy.data.actions.new(name)
    arm.animation_data_create().action = act
    for f in frames:
        pose, hips = fn(f)
        apply_pose(pose, hips)
        key(f)
    act.use_fake_user = True
    act["loop"] = loop
    return act


def lerp(a, b, t):
    return a + (b - a) * t


def blend(p, q, t):
    out = {}
    for n in set(p) | set(q):
        a, b = p.get(n, (0, 0, 0)), q.get(n, (0, 0, 0))
        out[n] = tuple(lerp(a[i], b[i], t) for i in range(3))
    return out


def smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


# ---- stand pose: hunched, arms hanging forward a little, elbows soft -------------------------------------------
def stand():
    return {
        "Spine02": (5, 0, 0), "Spine01": (5, 0, 0), "Spine": (4, 0, 0),
        "neck": (-7, 0, 0), "Head": (-3, 0, 0),
        "LeftArm": (-12, 68, 0), "RightArm": (-12, -68, 0),
        "LeftForeArm": (-26, 0, 0), "RightForeArm": (-26, 0, 0),
    }


def add(p, n, v):
    a = p.get(n, (0, 0, 0))
    p[n] = (a[0] + v[0], a[1] + v[1], a[2] + v[2])


# ---- Bear_Walk ---------------------------------------------------------------------------------------------------
def walk(f):
    t = f / 36.0
    s, c = math.sin(2 * math.pi * t), math.cos(2 * math.pi * t)
    p = stand()
    for side, sg, arm_sg in (("Left", 1.0, 1.0), ("Right", -1.0, -1.0)):
        ss, cc = s * sg, c * sg                         # right leg runs half a cycle behind
        hip = 30.0 * ss                                 # forward swing (deg)
        knee = 10.0 + 44.0 * max(0.0, cc) ** 2
        p[side + "UpLeg"] = (-hip, 0, 0)
        p[side + "Leg"] = (knee, 0, 0)
        p[side + "Foot"] = (hip - knee + 6.0 * max(0.0, -ss), 0, 0)
        # arms counter-swing: the arm opposite the forward leg comes forward
        add(p, side + "Arm", (16.0 * ss, 0, 0))
        add(p, side + "ForeArm", (-6.0 * max(0.0, -ss), 0, 0))
    add(p, "Spine02", (0, 0, -9 * s))
    add(p, "Spine01", (0, 0, -3 * s))
    add(p, "Hips", (0, 3.0 * s, 5.0 * s))
    add(p, "neck", (0, 0, 4 * s))
    add(p, "Head", (2.0 * math.cos(4 * math.pi * t), 0, 0))
    hips = (-2.2 * s, 0.0, -1.0 - 2.0 * math.cos(4 * math.pi * t))
    return p, hips


# ---- Bear_Run (the charge) -----------------------------------------------------------------------------------------
# G9 round 2 (founder 2026-12-09: "their movements are trash"). The first Bear_Run (0.6 s, hind legs nearly in phase, +-30 deg with the
# knees bent through the stance) swept the planted foot back at 1.36 m/s while Ep2Actor plays it for natural_mps * 2.2 (3.9 m/s): every
# charging bear ice-skated 2.4-4.7 m/s on its planted feet (tools/ep2_shots/bear_charge_frames). Now a real charge stride: the hind legs
# alternate, each plants with a near-straight knee and sweeps +-RUN_SWING deg under the body, so the planted foot moves back at the speed
# the actor plays it for; the hips ride low over the planted leg (no bob that lifts the foot), the forelimbs pump against the legs and
# the head stays low and steady. One cycle = RUN_FRAMES frames = two strides.
RUN_FRAMES = 15
RUN_SWING = 45.0
## Measured on the rig in Godot (tools/ep2_shots/bear_charge_frames + a stance sweep): with the pitched body the hind leg hangs plumb at
## RUN_PLUMB deg of forward swing, and it is RUN_LEG_M long (hip to ankle, the 2.3 m bear); one hips unit is RUN_UNIT_M in the game.
RUN_PLUMB = 39.5
RUN_LEG_M = 0.58
RUN_UNIT_M = 0.0121


def RUN_DROP(th):
    # the hips come down as the planted leg leans off plumb, so the foot stays on the ground for the whole stance
    return RUN_LEG_M * (1.0 - math.cos(math.radians(th))) / RUN_UNIT_M


def run(f):
    t = f / float(RUN_FRAMES)
    p = {
        "Hips": (16, 0, 0),
        "Spine02": (12, 0, 0), "Spine01": (11, 0, 0), "Spine": (9, 0, 0),
        "neck": (-28, 0, 0), "Head": (-8, 0, 0),
    }
    stance_drop = 0.0
    for side, ph in (("Left", 0.0), ("Right", 0.5)):
        u = (t + ph) % 1.0                                 # 0..0.5 stance (foot planted, leg sweeps back), 0.5..1 swing
        if u < 0.5:
            k = u / 0.5
            th = RUN_SWING * (1.0 - 2.0 * k)               # linear sweep: the foot moves back at one speed while it is down
            knee = 6.0                                     # a near-straight leg while it carries him
            stance_drop = RUN_DROP(th)
        else:
            k = (u - 0.5) / 0.5
            # swing forward, leaving and meeting the ground at the stance's own sweep rate (Hermite ends): a smoothstep stopped the
            # foot dead at each end, so it touched down still sliding forward at the bear's whole ground speed for a frame
            th = RUN_SWING * (-8.0 * k ** 3 + 12.0 * k ** 2 - 2.0 * k - 1.0)
            knee = 6.0 + 95.0 * math.sin(math.pi * k)      # the foot tucks up high as it comes through
        p[side + "UpLeg"] = (-(th + RUN_PLUMB) + 14, 0, 0)  # swung about plumb under the pitched body
        p[side + "Leg"] = (knee, 0, 0)
        p[side + "Foot"] = (th + RUN_PLUMB - 14 - knee, 0, 0)  # the sole stays level
        # forelimbs pump opposite their own side's leg: reach forward as that leg sweeps back
        reach = 0.5 - 0.5 * math.cos(2 * math.pi * (u + 0.0))
        sg = 1.0 if side == "Left" else -1.0
        p[side + "Arm"] = (lerp(86, 50, reach), 0, -sg * lerp(52, 80, reach))
        p[side + "ForeArm"] = (lerp(-8, -28, reach), 0, 0)
    add(p, "Spine02", (0, 0, 5 * math.sin(2 * math.pi * t)))      # shoulders roll with the stride
    add(p, "Hips", (0, 0, -3 * math.sin(2 * math.pi * t)))
    hips = (0.0, 0.0, -14.0 - stance_drop)
    return p, hips


# ---- Bear_Swipe ----------------------------------------------------------------------------------------------------
def swipe_keys():
    base = stand()
    rear = stand()                                       # rear up, cock the right paw high and back
    for n, v in (("Spine02", (-9, 0, -4)), ("Spine01", (-10, 0, -5)), ("Spine", (-8, 0, -4)),
                 ("neck", (9, 0, 4)), ("Head", (8, 0, 0)), ("Hips", (-4, 0, -3)),
                 ("RightArm", (-35, 100, 0)), ("RightForeArm", (-30, 0, 0)),
                 ("LeftArm", (22, 0, -62)), ("LeftForeArm", (-20, 0, 0)),
                 ("RightUpLeg", (0, 0, 0)), ("LeftUpLeg", (0, 0, 0))):
        rear[n] = v
    hit = stand()                                        # the slash lands: forward and down across the front
    for n, v in (("Spine02", (13, 0, 7)), ("Spine01", (14, 0, 8)), ("Spine", (12, 0, 7)),
                 ("neck", (14, 0, -4)), ("Head", (12, 0, -2)), ("Hips", (8, 0, 4)),
                 ("RightArm", (58, 0, 96)), ("RightForeArm", (-12, 0, 0)),
                 ("LeftArm", (-18, 52, 0)), ("LeftForeArm", (-30, 0, 0)),
                 ("LeftUpLeg", (-14, 0, 0)), ("LeftLeg", (18, 0, 0)), ("LeftFoot", (-4, 0, 0)),
                 ("RightUpLeg", (10, 0, 0)), ("RightLeg", (10, 0, 0)), ("RightFoot", (-20, 0, 0))):
        hit[n] = v
    return base, rear, hit


def swipe(f):
    base, rear, hit = swipe_keys()
    # 0-9 rise + cock, 9-11 hold, 11-15 strike, 15-19 impact hold, 19-36 recover
    if f <= 9:
        p, h = blend(base, rear, smooth(f / 9.0)), (0, lerp(0, 4, smooth(f / 9.0)), lerp(0, -3, smooth(f / 9.0)))
    elif f <= 11:
        p, h = rear, (0, 4, -3)
    elif f <= 15:
        t = (f - 11) / 4.0
        p, h = blend(rear, hit, t ** 1.6), (0, lerp(4, -14, t), lerp(-3, -6, t))
    elif f <= 19:
        p, h = hit, (0, -14 - (f - 15) * 0.6, -6)
    else:
        t = smooth((f - 19) / 17.0)
        p, h = blend(hit, base, t), (0, lerp(-16, 0, t), lerp(-6, 0, t))
    return p, h


# ---- Bear_Bite -------------------------------------------------------------------------------------------------------
def bite(f):
    base = stand()
    draw = stand()
    for n, v in (("Spine02", (-7, 0, 0)), ("Spine01", (-8, 0, 0)), ("Spine", (-6, 0, 0)),
                 ("neck", (20, 0, 0)), ("Head", (12, 0, 0)), ("Hips", (-3, 0, 0)),
                 ("LeftArm", (-6, -52, -8)), ("RightArm", (-6, 52, 8)),          # paws raised, elbows folded: a bear rearing to bite
                 ("LeftForeArm", (-35, 0, -45)), ("RightForeArm", (-35, 0, 45))):
        draw[n] = v
    lunge = stand()
    for n, v in (("Spine02", (8, 0, 0)), ("Spine01", (9, 0, 0)), ("Spine", (7, 0, 0)),
                 ("neck", (20, 0, 0)), ("Head", (14, 0, 0)), ("Hips", (4, 0, 0)),
                 ("LeftArm", (18, 0, -52)), ("RightArm", (18, 0, 52)),
                 ("LeftForeArm", (-14, 0, 0)), ("RightForeArm", (-14, 0, 0)),
                 ("LeftUpLeg", (-16, 0, 0)), ("LeftLeg", (20, 0, 0)), ("LeftFoot", (-2, 0, 0)),
                 ("RightUpLeg", (8, 0, 0)), ("RightLeg", (12, 0, 0)), ("RightFoot", (-18, 0, 0))):
        lunge[n] = v
    if f <= 9:
        t = smooth(f / 9.0)
        return blend(base, draw, t), (0, lerp(0, 6, t), lerp(0, -2, t))
    if f <= 13:
        t = (f - 9) / 4.0
        return blend(draw, lunge, t ** 1.5), (0, lerp(6, -17, t), lerp(-2, -7, t))
    if f <= 27:
        k = f - 13                                       # worry the bite: fast head shake, torso shudder
        yaw = 24.0 * math.sin(k * math.pi * 0.62) * (1.0 - k / 22.0)
        p = dict(lunge)
        p["Head"] = (14 + 4 * math.sin(k * 1.9), 0, yaw)
        p["neck"] = (20, 0, yaw * 0.55)
        p["Spine"] = (7, 0, yaw * -0.18)
        p["Spine01"] = (9, 0, yaw * -0.12)
        return p, (0.8 * math.sin(k * 1.9), -17, -7)
    t = smooth((f - 27) / 9.0)
    return blend(lunge, base, t), (0, lerp(-17, 0, t), lerp(-7, 0, t))



# ---- the river set ---------------------------------------------------------------------------------------------------
SWIM_FRAMES = 33


def swim(f):
    t = f / float(SWIM_FRAMES)
    s2 = math.sin(4 * math.pi * t)
    roll = 9.0 * math.sin(2 * math.pi * t)
    p = {"Hips": (64, 0, 0), "Spine02": (-7, 0, 0), "Spine01": (-8, 0, 0), "Spine": (-8, 0, 0),
         "neck": (-20, 0, 0), "Head": (-24, 0, 0)}
    add(p, "Spine01", (0, roll * 0.5, 0))
    add(p, "Spine", (0, roll * 0.5, 0))
    add(p, "Head", (2.0 * s2, -roll * 0.8, 0))
    for side, ph, sg in (("Left", 0.0, 1.0), ("Right", 0.5, -1.0)):
        u = (t + ph) % 1.0
        if u < 0.58:                                       # the pull: from full reach down and back under the chest
            k = smooth(u / 0.58)
            rx, rz, el = lerp(4, 112, k), lerp(84, 70, k), lerp(-4, 26, math.sin(math.pi * k))
        else:                                              # the recovery: paw comes forward high and wide
            k = smooth((u - 0.58) / 0.42)
            rx, rz, el = lerp(112, 4, k) - 34 * math.sin(math.pi * k), lerp(70, 84, k) - 34 * math.sin(math.pi * k), 0
        p[side + "Arm"] = (rx, 0, -sg * rz)
        p[side + "ForeArm"] = (el, 0, 0)
        kick = 20.0 * math.sin(4 * math.pi * t + (0 if sg > 0 else math.pi))
        p[side + "UpLeg"] = (kick, 0, sg * 5)
        p[side + "Leg"] = (16 + 12 * math.sin(4 * math.pi * t + (0 if sg > 0 else math.pi) - 1.1), 0, 0)
        p[side + "Foot"] = (34, 0, 0)
    return p, (0.0, 2.0 * s2, 2.0 * s2)


def dive(f):
    base = stand()
    crouch = {"Hips": (22, 0, 0), "Spine02": (12, 0, 0), "Spine01": (12, 0, 0), "Spine": (10, 0, 0), "neck": (-26, 0, 0), "Head": (-16, 0, 0),
              "LeftArm": (118, 0, -62), "RightArm": (118, 0, 62), "LeftForeArm": (14, 0, 0), "RightForeArm": (14, 0, 0),
              "LeftUpLeg": (-86, 0, 0), "RightUpLeg": (-78, 0, 0), "LeftLeg": (92, 0, 0), "RightLeg": (86, 0, 0),
              "LeftFoot": (-28, 0, 0), "RightFoot": (-30, 0, 0)}
    spring = {"Hips": (34, 0, 0), "Spine02": (2, 0, 0), "Spine01": (0, 0, 0), "Spine": (-2, 0, 0), "neck": (-14, 0, 0), "Head": (-12, 0, 0),
              "LeftArm": (-22, 0, -78), "RightArm": (-14, 0, 78), "LeftForeArm": (-6, 0, 0), "RightForeArm": (-10, 0, 0),
              "LeftUpLeg": (10, 0, 4), "RightUpLeg": (-26, 0, -4), "LeftLeg": (12, 0, 0), "RightLeg": (52, 0, 0),
              "LeftFoot": (30, 0, 0), "RightFoot": (20, 0, 0)}
    over = {"Hips": (84, 0, 0), "Spine02": (6, 0, 0), "Spine01": (6, 0, 0), "Spine": (4, 0, 0), "neck": (-16, 0, 0), "Head": (-10, 0, 0),
            "LeftArm": (30, 0, -84), "RightArm": (34, 0, 84), "LeftForeArm": (4, 0, 0), "RightForeArm": (4, 0, 0),
            "LeftUpLeg": (10, 0, 7), "RightUpLeg": (-6, 0, -7), "LeftLeg": (14, 0, 0), "RightLeg": (26, 0, 0),
            "LeftFoot": (36, 0, 0), "RightFoot": (32, 0, 0)}
    if f <= 6:
        k = smooth(f / 6.0)
        return blend(base, crouch, k), (0, 0, -34 * k)
    if f <= 12:
        k = smooth((f - 6) / 6.0)
        return blend(crouch, spring, k), (0, 0, lerp(-34, 0, k))
    k = smooth((f - 12) / 14.0)
    return blend(spring, over, k), (0, 0, 0)


HAUL_FRAMES = 39


def haul(f):
    t = f / float(HAUL_FRAMES)
    # the heave: gather slowly, then throw the weight back fast
    pull = smooth(t / 0.55) if t < 0.55 else 1.0 - smooth((t - 0.55) / 0.45)
    yaw = 9.0 * math.sin(2 * math.pi * t)
    p = {"Hips": (24 - 16 * pull, 0, 0), "Spine02": (12 - 15 * pull, 0, yaw * 0.4), "Spine01": (12 - 15 * pull, 0, yaw * 0.4),
         "Spine": (10 - 12 * pull, 0, 0), "neck": (-10 + 16 * pull, 0, yaw), "Head": (-14 + 20 * pull, 0, yaw * 1.2),
         "LeftArm": (14 + 16 * pull, 0, -78), "RightArm": (18 + 16 * pull, 0, 78),
         "LeftForeArm": (24 - 30 * pull, 0, 14), "RightForeArm": (24 - 30 * pull, 0, -14),
         "LeftHand": (34, 0, 0), "RightHand": (34, 0, 0)}
    for side, sg in (("Left", 1.0), ("Right", -1.0)):
        k = 16.0 * math.sin(4 * math.pi * t + (0 if sg > 0 else math.pi))
        p[side + "UpLeg"] = (-24 + k, 0, 5 * sg)
        p[side + "Leg"] = (44 - k, 0, 0)
        p[side + "Foot"] = (18, 0, 0)
    return p, (0.0, 9.0 * pull, 5.0 * pull)


CLIPS = [("Bear_Walk", range(0, 37), walk, True), ("Bear_Run", range(0, RUN_FRAMES + 1), run, True),
         ("Bear_Swipe", range(0, 37), swipe, False), ("Bear_Bite", range(0, 37), bite, False)]
if RIVER:
    CLIPS = [("Bear_Swim", range(0, SWIM_FRAMES + 1), swim, True), ("Bear_Dive", range(0, 27), dive, False),
             ("Bear_Haul", range(0, HAUL_FRAMES + 1), haul, True)]
for name, frames, fn, loop in CLIPS:
    make_action(name, frames, fn, loop)
    print("clip", name, len(frames))

# ---- stills for visual review -----------------------------------------------------------------------------------------
if STILLS:
    os.makedirs(STILLS, exist_ok=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x, sc.render.resolution_y = 480, 480
    sc.world = bpy.data.worlds.new("w")
    sc.world.color = (0.18, 0.2, 0.25)
    cam_d = bpy.data.cameras.new("c")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = 2.9
    cam = bpy.data.objects.new("c", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    shots = [("Bear_Swipe", [0, 9, 13, 17, 28]), ("Bear_Bite", [0, 9, 13, 18, 22]),
             ("Bear_Walk", [0, 9, 18, 27]), ("Bear_Run", [0, 5, 10, 15])]
    if RIVER:
        shots = [("Bear_Swim", [0, 6, 12, 18, 24, 30]), ("Bear_Dive", [0, 4, 9, 14, 20, 26]), ("Bear_Haul", [0, 8, 16, 24, 32])]
    for clip, fr in shots:
        arm.animation_data.action = bpy.data.actions[clip]
        for f in fr:
            sc.frame_set(f)
            for view, loc, rot in (("side", (-6.0, 0, 1.1), (math.pi / 2, 0, -math.pi / 2)),
                                   ("front", (0, -6.0, 1.1), (math.pi / 2, 0, 0))):
                cam.location = Vector(loc)
                cam.rotation_euler = rot
                sc.render.filepath = os.path.join(STILLS, "%s_%02d_%s.png" % (clip, f, view))
                bpy.ops.render.render(write_still=True)
    print("stills done")

# ---- export armature-only animation GLB ------------------------------------------------------------------------------
if body is not None:
    bpy.data.objects.remove(body, do_unlink=True)
for a in bpy.data.actions:
    a.use_fake_user = True
bpy.ops.object.mode_set(mode="OBJECT")
arm.animation_data.action = list(bpy.data.actions)[0]
os.makedirs(os.path.dirname(os.path.abspath(OUT)), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_animations=True,
                          export_animation_mode="ACTIONS", export_skins=True, export_apply=False,
                          export_force_sampling=True, export_optimize_animation_size=False,
                          export_anim_single_armature=True)
print("export done", OUT, os.path.getsize(OUT))
