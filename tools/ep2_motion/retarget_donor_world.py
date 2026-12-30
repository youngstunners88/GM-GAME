"""Replay a donor's clips on a freshly rigged character so every bone points where the donor's bone points in the world.
rig_onto_town_skeleton.py copies the donor's local rotations onto a different rest pose (T-pose arms, other leg spread), which bows
trousers, wings the shoulders and tips gowns over. This bakes each clip again from world directions, keeping the donor's twist.
  blender -b --factory-startup -P retarget_donor_world.py -- <donor.glb> <rigged.glb> <out.glb> <debug_dir>
HIPS_DAMP=<0..1>  share of the donor's hip tilt and travel to keep (gowns: 0.25, so a skirt does not swing like a bell)."""
import bpy, sys, os, math
from mathutils import Vector, Matrix, Quaternion
DONOR, SRC, OUT, DBG = sys.argv[sys.argv.index('--') + 1:][:4]
DAMP = float(os.environ.get('HIPS_DAMP', '1'))
SPINE = float(os.environ.get('SPINE_DAMP', '1'))
# Every clip but these keeps hips and legs at rest: feet stay planted and trousers hang straight.
MOVING = ('walk',)
PLANTED = ('Hips', 'UpLeg', 'Leg', 'Foot', 'ToeBase')
os.makedirs(DBG, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = 30

def load(path):
    before = set(bpy.data.objects); acts = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=path)
    objs = [o for o in bpy.data.objects if o not in before]
    return next(o for o in objs if o.type == 'ARMATURE'), objs, [a for a in bpy.data.actions if a not in acts]

def use(arm, act):
    ad = arm.animation_data or arm.animation_data_create()
    ad.action = act
    if act is not None and hasattr(ad, 'action_slot') and act.slots:
        ad.action_slot = act.slots[0]

tgt, tobjs, tacts = load(SRC)
names = [a.name for a in tacts]
for a in tacts:
    a.name = 'old_' + a.name
don, dobjs, dacts = load(DONOR)
by_name = {a.name.split('.')[0].lower(): a for a in dacts}
order = []
def walk(b):
    order.append(b.name)
    for c in b.children:
        walk(c)
for b in tgt.data.bones:
    if b.parent is None:
        walk(b)
order = [n for n in order if n in don.data.bones]

def rest_q(arm, n):
    return (arm.matrix_world @ arm.data.bones[n].matrix_local).to_quaternion()
def rest_dir(arm, n):
    b = arm.data.bones[n]
    return (arm.matrix_world.to_3x3() @ (b.tail_local - b.head_local)).normalized()

TRD = {n: rest_q(tgt, n) for n in order}
parent_of = {n: (tgt.data.bones[n].parent.name if tgt.data.bones[n].parent else None) for n in order}
DRD = {n: rest_q(don, n) for n in order}
# Target rest turned so its bone points where the donor's rest bone points.
ALIGN = {n: rest_dir(tgt, n).rotation_difference(rest_dir(don, n)) @ TRD[n] for n in order}
hip_k = tgt.data.bones['Hips'].head_local.z / don.data.bones['Hips'].head_local.z
def head_at(n):
    return tgt.matrix_world @ tgt.data.bones[n].head_local

def chest_front(z):
    """The most forward point (they face -Y) of the body's middle at height z, arms excluded."""
    ys = [w.y for o in tobjs if o.type == 'MESH' for v in o.data.vertices
          for w in (o.matrix_world @ v.co,) if abs(w.z - z) < 0.04 and abs(w.x) < 0.12]
    return min(ys)

def place(posed, at, n):
    """Where bone n's head is once its parents are posed."""
    p = parent_of[n]
    if p is None:
        return head_at(n)
    if p not in at:
        at[p] = place(posed, at, p)
    return at[p] + posed[p] @ (TRD[p].inverted() @ (head_at(n) - head_at(p)))

def reach_to(posed, s, sh, wrist, side, pole, hand):
    """Two-bone solve in world space: point the upper arm and forearm so the wrist lands on `wrist`."""
    a = (head_at(s + 'ForeArm') - head_at(s + 'Arm')).length
    b = (head_at(s + 'Hand') - head_at(s + 'ForeArm')).length
    reach = wrist - sh
    d = max(abs(a - b) + 1e-4, min(a + b - 1e-4, reach.length))
    u = reach.normalized()
    pole = (pole - u * pole.dot(u)).normalized()
    along = (a * a - b * b + d * d) / (2.0 * d)
    elbow = sh + u * along + pole * math.sqrt(max(a * a - along * along, 0.0))
    for n, way in ((s + 'Arm', elbow - sh), (s + 'ForeArm', wrist - elbow), (s + 'Hand', hand)):
        if n in posed:
            posed[n] = rest_dir(tgt, n).rotation_difference(way.normalized()) @ TRD[n]

def raise_hand(posed, t, length):
    """Greet is the hall's bid: the right hand goes up beside the head, holds, and comes down. The men's donor bowed instead."""
    w = max(0.0, min(1.0, t / 0.45, (length - t) / 0.45))
    w = w * w * (3.0 - 2.0 * w)
    if w <= 0.0:
        return
    at = {}
    sh = place(posed, at, 'RightArm')
    now = place(posed, at, 'RightHand')
    side = 1.0 if sh.x > place(posed, {}, 'LeftArm').x else -1.0
    other = place(posed, at, 'LeftArm')          # the free arm hangs by the side; the donor's swung out behind the bow
    length_l = (head_at('LeftForeArm') - head_at('LeftArm')).length + (head_at('LeftHand') - head_at('LeftForeArm')).length
    hang = other + Vector((-side * length_l * 0.2, -length_l * 0.08, -length_l * 0.95))
    reach_to(posed, 'Left', other, place(posed, at, 'LeftHand').lerp(hang, w), -side, Vector((-side, 0.4, 0.0)), Vector((0.0, -0.1, -1.0)))
    arm = (head_at('RightForeArm') - head_at('RightArm')).length
    top = sh + Vector((side * arm * 0.75, -arm * 0.65, arm * 1.25))
    reach_to(posed, 'Right', sh, now.lerp(top, w), side, Vector((side, 0.0, -0.4)), Vector((side * 0.1, -0.15, 1.0)))

def clap(posed, t):
    """A clap authored for this body: both wrists solved to a point clear in front of the chest, so no arm can pass through it.
    Copying the donor's arm directions put the gowned women's hands behind their backs and tore the bodice open."""
    at = {}
    shoulders = {s: place(posed, at, s + 'Arm') for s in ('Left', 'Right')}
    chest = (shoulders['Left'] + shoulders['Right']) * 0.5
    z = chest.z - 0.17
    y = chest_front(z) - 0.11
    gap = 0.035 + 0.075 * abs(math.sin(math.pi * 2.6 * t))
    for s in ('Left', 'Right'):
        sh = shoulders[s]
        side = 1.0 if sh.x > chest.x else -1.0
        reach_to(posed, s, sh, Vector((chest.x + side * gap, y, z)), side, Vector((side, -0.15, -0.55)), Vector((-side * 0.35, -0.55, 0.75)))

made = []
for name in names:
    # The donor's Rest is a full back-bend stretch, wrong for an auction floor; these rest the way they idle.
    src = by_name.get('idle' if name.lower() == 'rest' else name.lower())
    if src is None:
        print('@@ donor has no clip', name)
        continue
    use(don, src)
    use(tgt, None)
    out = bpy.data.actions.new(name)
    f0, f1 = (int(round(v)) for v in src.frame_range)
    still = name.lower() not in MOVING
    frames = []
    for f in range(f0, f1 + 1):
        bpy.context.scene.frame_set(f)
        world = {n: (don.matrix_world @ don.pose.bones[n].matrix).to_quaternion() for n in order}
        hips = don.matrix_world @ don.pose.bones['Hips'].head
        frames.append((f, world, hips.copy()))
    use(tgt, out)
    hips_rest = don.matrix_world @ don.data.bones['Hips'].head_local
    for f, world, hips in frames:
        posed = {}
        for n in order:
            q = world[n] @ DRD[n].inverted() @ ALIGN[n]
            # Neck and head take the donor's motion on top of their own rest: aiming them like a limb lifts the chin and
            # stretches the neck on a sculpted person.
            if n in ('neck', 'Head'):
                q = world[n] @ DRD[n].inverted() @ TRD[n]
            if n == 'Hips':
                q = TRD[n].slerp(q, DAMP)
            if n.startswith('Spine') or n == 'neck':
                q = TRD[n].slerp(q, SPINE)
            if name.lower() == 'greet' and (n.startswith('Spine') or n in ('neck', 'Head')):
                q = TRD[n].slerp(q, 0.2)        # stand up to bid: no bow
            if still and (n == 'Hips' or n.replace('Left', '').replace('Right', '') in PLANTED):
                q = TRD[n]
                # A skeleton fitted inside a gown can have a bent rest knee; a standing shin stays within 25 deg of its thigh.
                if n in ('LeftLeg', 'RightLeg'):
                    shin, thigh = rest_dir(tgt, n), rest_dir(tgt, parent_of[n])
                    bend = shin.angle(thigh)
                    if bend > math.radians(25):
                        fix = Quaternion().slerp(shin.rotation_difference(thigh), 1.0 - math.radians(25) / bend)
                        q = fix @ TRD[n]
            # Collar bones stay at rest: the donor's clavicle angle on these rigs reads as a hard shrug.
            if n.endswith('Shoulder'):
                q = posed[parent_of[n]] @ TRD[parent_of[n]].inverted() @ TRD[n]
            posed[n] = q
        if name.lower() == 'clap':
            clap(posed, (f - f0) / 30.0)
        if name.lower() == 'greet':
            raise_hand(posed, (f - f0) / 30.0, (f1 - f0) / 30.0)
        for n in order:
            pb = tgt.pose.bones[n]
            q = posed[n]
            parent = pb.parent.name if pb.parent else None
            if parent in posed:
                basis = (TRD[parent].inverted() @ TRD[n]).inverted() @ (posed[parent].inverted() @ q)
            else:
                basis = TRD[n].inverted() @ q
            pb.rotation_mode = 'QUATERNION'
            pb.rotation_quaternion = basis
            pb.keyframe_insert('rotation_quaternion', frame=f)
            if n == 'Hips':
                move = (hips - hips_rest) * hip_k * (0.0 if still else DAMP)
                rm = (tgt.matrix_world @ tgt.data.bones[n].matrix_local).to_3x3()
                pb.location = rm.inverted() @ move
                pb.keyframe_insert('location', frame=f)
    made.append(out)
for o in dobjs:
    bpy.data.objects.remove(o)
for a in list(bpy.data.actions):
    if a not in made:
        bpy.data.actions.remove(a)
for a in made:
    a.name = a.name.split('.')[0]
for pb in tgt.pose.bones:
    pb.matrix_basis.identity()
use(tgt, None)
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_animation_mode='ACTIONS', export_image_format='JPEG', export_jpeg_quality=90)
print('@@ clips', sorted(a.name for a in made))
sc = bpy.context.scene
H = max((o.matrix_world @ Vector(c)).z for o in tobjs if o.type == 'MESH' for c in o.bound_box)
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam)
cam.location = (0, -4.2, H * 0.55); cam.rotation_euler = (math.radians(90), 0, 0); cam.data.lens = 55; sc.camera = cam
sc.render.engine = 'BLENDER_WORKBENCH'; sc.display.shading.light = 'STUDIO'; sc.display.shading.color_type = 'TEXTURE'
sc.render.resolution_x, sc.render.resolution_y = 480, 640
for a in made:
    use(tgt, a)
    for i, part in enumerate((0.25, 0.7)):
        sc.frame_set(int(a.frame_range[0] + (a.frame_range[1] - a.frame_range[0]) * part))
        sc.render.filepath = os.path.join(DBG, '%s_%d.png' % (a.name, i))
        bpy.ops.render.render(write_still=True)
