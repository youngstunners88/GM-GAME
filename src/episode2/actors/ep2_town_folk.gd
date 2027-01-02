class_name Ep2TownFolk
extends Node3D
signal arrived

var height_m: float = 1.8
var facing: float = 0.0
var turn_rate: float = -1.0                  # > 0 overrides the standing turn rate (7/s) for a slow, readable turn (the armory hand-over)
var model: Node3D = null
var pose_name: String = "idle"
var dead: bool = false
var _goal: Vector3 = Vector3.ZERO
var arrival_radius: float = 0.06
var _walking: bool = false
var _speed: float = 1.4
var _phase: float = 0.0
var _t: float = 0.0
var _fall: float = 0.0
var _kick: float = 0.0
var _startle_wait: float = -1.0                    # seconds until a startle's flinch begins (-1 = none pending)
var _startle: float = 0.0                          # 0..1 through the flinch (P3-E: gunfire / breaking glass close by)
var _path: Array = []
var _anim: AnimationPlayer = null
var _rigged: bool = false
var _clip: String = ""                               # the clip actually playing (lowercased)
var _base_clip: String = "Idle"                      # what he holds when standing still
var _gesture_left: float = 0.0                       # a one-shot gesture() still playing: the stand-still clip waits for it
## Armory autonomy (ep2-armory-npc-autonomy): the clip played while moving ("Walk", "StairsUp", "Carry"), a cross-fade between
## clips so nothing snaps, and optional height travel (stairs, the gallery) - all off by default so other folk are unchanged.
var walk_clip: String = "Walk"
var clip_blend: float = 0.0
## Explicit opt-in for ambient cyclic motion; story/prop performance keeps authored one-shots.
var looping_clips: Array[String] = []
var use_height: bool = false
var walk_clip_speed: float = 0.0
## Clips (lowercase) whose boots are already placed on the floor or the treads: the sole-on-floor fix leaves them alone.
var floor_true_clips: Array[String] = []
## > 0: he gathers pace over this many metres from a stand, and slows over the same before `settle_at_goal` stops him.
var ease_m: float = 0.0
var settle_at_goal: bool = true
var _gathered: float = 0.0
## The procedural stride lift on top of rigged clips; mocap walks carry their own bob, so the Meshy cast turns it off.
var procedural_bob: bool = true
var _floor_y: float = 0.0
## What the boots stand on where this person is (Ep2GoldTown.ground_y in the town). With `use_height` it is the lowest the boots
## may go: an authored route can lift him (stairs, a gallery, a seat) but never carry him through porch boards or steps.
var ground_fn: Callable = Callable()
## Everybody he may not walk through: () -> Array of [world position, radius]. He goes round them; where `way_fn` refuses the ground
## beside them he waits. A goal somebody stands on is reached at the edge of that body.
var bodies_fn: Callable = Callable()
## Whether he may be turned onto a point to get round somebody (Vector3) -> bool; unset = open ground.
var way_fn: Callable = Callable()
var held_s: float = 0.0                              # seconds he has been waiting for somebody to clear his way
var held_by: Vector3 = Vector3.INF
var _round_side: float = 0.0
const BODY_R := 0.28
const ROUND_TURNS := [0.45, 0.9, 1.35, 1.75]
var _follow_ground: bool = false                     # this authored leg runs floor to floor: the boots take the boards and steps between
const SMALL_RISE := 0.1                             # m: above this a rise is a step
const SMALL_RISE_RATE := 0.25                       # m/s: how fast a smaller gap closes
const GROUND_FOLLOW := 3.0                           # m/s: boards and steps are taken as a step up, never a snap
const SOLE_SNAP_RATE := 1.5                          # m/s (<= 2.5 cm a frame at 60 fps): keeps up with a walk starting, never visibly pops
var _sole_fix: float = 0.0
var _feet: PackedInt32Array = PackedInt32Array()
var _sole_off: float = -1.0
var _skel: Skeleton3D = null
var _rest_box: AABB = AABB()
var _rest_scale: float = 1.0
const WALK_TURN_RATE := 14.0
var max_turn_deg_s: float = -1.0
## A gesture turning him part-way to what he points at (Ep2NpcGesture); NAN = he stands to `facing`.
var gesture_yaw: float = NAN


const SIDEWAYS_EXPORTS := ["auction_band_lead.glb", "auction_band_fiddle.glb", "auction_band_guitar.glb", "auction_band_bass.glb",
	"auction_band_harmonica.glb", "auction_checker_a.glb", "auction_checker_b.glb"]
const STEADY_HEAD := preload("res://src/episode2/actors/ep2_steady_head.gd")
## These rigs' clips roll and throw the head about; a steadier sits after them.
const LOOSE_HEADS := ["rich_armory2.glb", "utah_armory2.glb"]
## Load `path` (a GLB), scale it to `height`, put its feet on the origin. Falls back to a plain figure so a build without the art still plays.
func setup(path: String, height: float, fallback_tint: Color = Color(0.4, 0.3, 0.2), center_xz: bool = true) -> bool:
	height_m = height
	if ResourceLoader.exists(path):
		model = (load(path) as PackedScene).instantiate() as Node3D
	if model == null:
		model = _fallback(fallback_tint)
		add_child(model)
		return false
	add_child(model)
	Ep2Mouth.install(model, path)
	if path.get_file() in SIDEWAYS_EXPORTS:
		for c in model.get_children():     # turned under the model, so clips, facing and centring all agree
			if c is Node3D: (c as Node3D).transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO) * (c as Node3D).transform
	var bb: AABB = _aabb(model)
	var s: float = height / maxf(bb.size.y, 0.01)
	_rest_box = bb
	_rest_scale = s
	model.scale = Vector3.ONE * s
	# a model baked with two arm poses is already centred (the union box would shift it when the gun arm is out): only stand it on its feet
	model.position = Vector3(-(bb.position.x + bb.size.x * 0.5) * s if center_xz else 0.0, -bb.position.y * s, -(bb.position.z + bb.size.z * 0.5) * s if center_xz else 0.0)
	_bind_clips()
	set_pose("idle")
	if path.get_file() in LOOSE_HEADS:
		for sk in model.find_children("*", "Skeleton3D", true, false):
			var steady: SkeletonModifier3D = STEADY_HEAD.new()
			steady.name = "SteadyHead"
			sk.add_child(steady)
	return true


## A rigged GLB (the Armory's Rich and Utah, tools/ep2_blender/build_armory_folk.py) arrives with an
## AnimationPlayer and authored clips; a static Tripo body does not. Rigged folk are driven by real
## clips instead of the statue bob, everything else about them is unchanged.
func _bind_clips() -> void:
	_anim = null
	_rigged = false
	if model == null:
		return
	for c in model.find_children("*", "AnimationPlayer", true, false):
		_anim = c
		break
	_rigged = _anim != null and not _anim.get_animation_list().is_empty()
	if _rigged:
		for name in _anim.get_animation_list():
			for clip in looping_clips:
				var key: String = str(name).to_lower()
				if key == clip.to_lower() or key.ends_with("/" + clip.to_lower()) or key.ends_with("|" + clip.to_lower()):
					_anim.get_animation(name).loop_mode = Animation.LOOP_LINEAR
		play_clip(_base_clip)


## Play an authored clip by name ("Idle", "Counter", "Walk", "Greet", "Point", "Carry"), tolerant of
## the importer's prefixes and of a name-cased request. Returns false when there is no such clip.
func play_clip(name: String, speed: float = 1.0) -> bool:
	if not _rigged:
		return false
	var requested: String = name.to_lower()
	var want: String = requested
	if held_prop("Sharps") != null and has_meta("sharps_clip_map"):
		want = str((get_meta("sharps_clip_map") as Dictionary).get(requested, requested)).to_lower()
	elif has_meta("clip_map"):
		want = str((get_meta("clip_map") as Dictionary).get(requested, requested)).to_lower()
	for a in _anim.get_animation_list():
		var an: String = str(a).to_lower()
		if an == want or an.ends_with("/" + want) or an.ends_with("|" + want) or an.begins_with(want):
			if _clip == requested and _anim.is_playing() and _anim.current_animation == str(a):
				_anim.speed_scale = speed
				return true
			_clip = requested
			_anim.speed_scale = speed
			_anim.play(str(a), clip_blend if clip_blend > 0.0 else -1.0)
			return true
	return false


func gesture(name: String, speed: float = 1.0, blend_in: float = 0.18) -> bool:
	if not _rigged:
		return false
	var was: float = clip_blend
	clip_blend = blend_in
	var ok: bool = play_clip(name, speed)
	clip_blend = was
	if ok:
		_gesture_left = maxf(0.1, (_anim.current_animation_length - 0.2) / maxf(speed, 0.05))
	return ok


func has_clips() -> bool:
	return _rigged


## Hold a prop (the Sharps, a crate) in a hand: a BoneAttachment3D on the rig's bone whose name matches `bone` ("Hand.R" or "hand_r"), carrying `prop` at
## `pos` / `rot_deg` in the bone's frame. A prop of the same name is replaced. The model's own scale is undone so the prop keeps its real size.
## False when there is no rig / no such bone (the caller keeps the prop elsewhere).
func attach_prop(prop_node: Node3D, bone: String, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO) -> bool:
	drop_prop(str(prop_node.name))
	if model == null:
		return false
	var want: String = _bone_key(bone)
	for sk in model.find_children("*", "Skeleton3D", true, false):
		var skel: Skeleton3D = sk
		for i in skel.get_bone_count():
			var have: String = _bone_key(skel.get_bone_name(i))
			if have == want or have.ends_with("_" + want):
				var att := BoneAttachment3D.new()
				att.name = "Hold_" + str(prop_node.name)
				skel.add_child(att)
				att.bone_name = skel.get_bone_name(i)
				var shown: bool = prop_node.visible
				prop_node.visible = false
				skel.skeleton_updated.connect(func() -> void:
					if is_instance_valid(prop_node): prop_node.visible = shown, CONNECT_ONE_SHOT)
				att.add_child(prop_node)
				prop_node.position = pos
				prop_node.rotation_degrees = rot_deg
				var s: float = absf(model.scale.x) if absf(model.scale.x) > 1e-4 else 1.0
				prop_node.scale = Vector3.ONE / s
				return true
	return false


## A bone name compared loosely: "Hand.R", "hand_r" and "mixamorig:RightHand" / "mixamorig_RightHand" (a rig prefix) all read the same way.
static func _bone_key(n: String) -> String:
	return n.to_lower().replace(".", "_").replace(":", "_").replace("/", "_")


## Take a held prop out of the hand (it is freed). No-op when nothing by that name is held.
func drop_prop(prop_name: String) -> void:
	if model == null:
		return
	for a in model.find_children("Hold_" + prop_name, "BoneAttachment3D", true, false):
		a.get_parent().remove_child(a)
		a.queue_free()


func held_prop(prop_name: String) -> Node3D:
	if model == null:
		return null
	for a in model.find_children("Hold_" + prop_name, "BoneAttachment3D", true, false):
		return (a as Node).get_child(0) as Node3D if a.get_child_count() > 0 else null
	return null


func anim_player() -> AnimationPlayer:
	return _anim


static func own_default_library(player: AnimationPlayer) -> AnimationLibrary:
	if player.has_meta(&"own_default_library") and player.has_animation_library(""):
		return player.get_animation_library("")
	var shared: AnimationLibrary = player.get_animation_library("") if player.has_animation_library("") else null
	var mine := AnimationLibrary.new()
	if shared != null:
		for clip_name in shared.get_animation_list():
			mine.add_animation(clip_name, shared.get_animation(clip_name))
	var playing: StringName = player.current_animation if player.is_playing() else &""
	var at: float = player.current_animation_position if playing != &"" else 0.0
	var speed: float = player.speed_scale
	if shared != null:
		player.stop()                   # nothing may point into the animation set while its library is swapped
		player.remove_animation_library("")
	player.add_animation_library("", mine)
	if playing != &"" and player.has_animation(playing):
		player.play(playing)
		player.seek(at, true)
	player.speed_scale = speed
	player.set_meta(&"own_default_library", true)
	return mine


## Put clips (name -> Animation) into a library, in place of any there by those names. The engine never clears a player's pointer to a
## clip that leaves its library, and reads freed memory on the next frame: every player lets go first, then plays on from the same moment.
## Replace clips through here, or stop() the player first.
static func put_clips(lib: AnimationLibrary, clips: Dictionary) -> void:
	var resume: Array = []
	if clips.keys().any(lib.has_animation):
		for link in lib.animation_removed.get_connections():
			var player := (link["callable"] as Callable).get_object() as AnimationPlayer
			if player == null:
				continue
			if player.is_playing():
				var pace: float = player.get_playing_speed() / player.speed_scale if player.speed_scale != 0.0 else 1.0
				resume.append([player, player.current_animation, player.current_animation_position, pace])
			player.stop(true)
	for clip in clips:
		if lib.has_animation(clip):
			lib.remove_animation(clip)
		lib.add_animation(clip, clips[clip])
	for was in resume:
		var player: AnimationPlayer = was[0]
		player.play(was[1], -1.0, was[3])
		player.seek(was[2], true)


static func put_clip(lib: AnimationLibrary, clip: StringName, anim: Animation) -> void:
	put_clips(lib, {clip: anim})


func current_clip() -> String:
	return _clip


## The clip he returns to when he stops walking (the Armory's two stand at the counter, not at parade rest).
func hold_clip(name: String) -> void:
	_base_clip = name
	if _rigged and _clip != name.to_lower():
		play_clip(name)


func _fallback(c: Color) -> Node3D:
	var n := Node3D.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	var body := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.24
	cm.height = height_m * 0.78
	body.mesh = cm
	body.material_override = m
	body.position = Vector3(0.0, height_m * 0.45, 0.0)
	n.add_child(body)
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.15
	sm.height = 0.3
	head.mesh = sm
	head.material_override = m
	head.position = Vector3(0.0, height_m - 0.16, 0.0)
	n.add_child(head)
	return n


static func _aabb(root: Node3D) -> AABB:
	var out := AABB()
	var first: bool = true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null or not m.visible:
			continue
		var xf := Transform3D.IDENTITY
		var c: Node = m
		while c != null and c != root:
			if c is Node3D:
				xf = (c as Node3D).transform * xf
			c = c.get_parent()
		var bx: AABB = xf * m.mesh.get_aabb()
		out = bx if first else out.merge(bx)
		first = false
	return out


## Show the baked arm pose `p` ("idle", "draw", ...): the GLB's child mesh named like it (case-insensitive); a model with a single mesh ignores this.
func set_pose(p: String) -> void:
	pose_name = p
	if _rigged and play_clip(p):
		return
	if model == null:
		return
	var metas: Array = []
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if mi.name != "MouthInside" and not _under_mesh(mi):
			metas.append(mi)
	if metas.size() < 2:
		return
	var found: bool = false
	for mi in metas:
		if str((mi as Node).name).to_lower().begins_with(p.to_lower()):
			found = true
	for mi in metas:
		(mi as MeshInstance3D).visible = (not found) or str((mi as Node).name).to_lower().begins_with(p.to_lower())


## Something held in a pose (a mesh parented under a pose mesh, e.g. a ridge Sharps man's Sharps) follows its pose's visibility; it is
## never itself a pose to switch.
func _under_mesh(node: Node) -> bool:
	var up: Node = node.get_parent()
	while up != null and up != model:
		if up is MeshInstance3D:
			return true
		up = up.get_parent()
	return false


func walk_to(p: Vector3, speed: float = 1.4) -> void:
	_goal = Vector3(p.x, _not_under_floor(p) if use_height else 0.0, p.z)
	_follow_ground = use_height and ground_fn.is_valid() and _on_floor(_goal) \
		and _on_floor(Vector3(position.x, _floor_y, position.z))
	_speed = speed
	held_s = 0.0
	_walking = true


## A list of points walked in order (one after another).
func walk_path(points: Array, speed: float = 1.4) -> void:
	_path = points.duplicate()
	if not _path.is_empty():
		walk_to(_path.pop_front(), speed)


func stop() -> void:
	_walking = false
	_gathered = 0.0
	held_s = 0.0
	_path = []


## Put him at `p` at once (with its exact height when `use_height` is on, so a restore lands where it was saved; his next step
## lifts him onto the floor if `p` is under it).
func place(p: Vector3) -> void:
	_floor_y = p.y if use_height else (float(ground_fn.call(p)) if ground_fn.is_valid() else 0.0)
	position = Vector3(p.x, _floor_y, p.z)
	_walking = false
	_path = []


## True when `p` stands on the walkable floor (not a stair, gallery or seat above it).
func _on_floor(p: Vector3) -> bool:
	var g: float = float(ground_fn.call(p))
	return not is_nan(g) and absf(p.y - g) < 0.02


## For a man standing still: a tread-high rise is taken at once, a smaller gap under the boards closes smoothly so nothing he holds jumps.
func _rise_to(g: float, delta: float) -> float:
	return g if g - _floor_y > SMALL_RISE else move_toward(_floor_y, g, SMALL_RISE_RATE * delta)


## An authored height at `p`, raised to the walkable floor there when `ground_fn` knows it.
func _not_under_floor(p: Vector3) -> float:
	if not ground_fn.is_valid():
		return p.y
	var g: float = float(ground_fn.call(p))
	return p.y if is_nan(g) else maxf(p.y, g)


## The sole-on-floor offset he carries (B5): a hand-off to a twin room keeps it, so he does not step up or down by it at the swap.
func sole_fix() -> float:
	return _sole_fix


func carry_sole_fix(v: float) -> void:
	_sole_fix = v
	position.y = _floor_y + v


## The floor height he stands on (0 in the street; the gallery's 3.8 in the Armory).
func floor_y() -> float:
	return _floor_y


## This step bent round whoever is in the way, or nothing at all when there is no way round.
func _past_bodies(stepv: Vector3) -> Vector3:
	var here := Vector2(position.x, position.z)
	var want := Vector2(stepv.x, stepv.z)
	if want.length() < 0.00001:
		return stepv
	var near: Array = []
	for b in bodies_fn.call():
		var at: Vector3 = b[0]
		var c := Vector2(at.x, at.z)
		if absf(at.y - _floor_y) < 1.2 and c.distance_to(here) < 1.6 + float(b[1]):
			near.append([c, float(b[1]) + BODY_R, at])
	var hit: Array = _in_the_way(here, here + want, near)
	if hit.is_empty():
		_round_side = 0.0
		return stepv
	held_by = hit[2]
	if _round_side == 0.0:
		var rel: Vector2 = (hit[0] as Vector2) - here
		_round_side = -1.0 if want.cross(rel) > 0.0 else 1.0
	for side in [_round_side, -_round_side]:
		for turn in ROUND_TURNS:
			var to: Vector2 = here + want.rotated(float(turn) * float(side))
			if _in_the_way(here, to, near).is_empty() and (not way_fn.is_valid() or bool(way_fn.call(Vector3(to.x, _floor_y, to.y)))):
				_round_side = side
				return Vector3(to.x - here.x, stepv.y, to.y - here.y)
	return Vector3.ZERO


## The first of `near` that a step from `here` to `to` goes into. Out of a body is always allowed.
static func _in_the_way(here: Vector2, to: Vector2, near: Array) -> Array:
	for b in near:
		var d: float = to.distance_to(b[0])
		if d < float(b[1]) and d < here.distance_to(b[0]):
			return b
	return []


## Somebody stands on his goal and he is at that body's edge: as near as he gets.
func _goal_taken() -> bool:
	var here := Vector2(position.x, position.z)
	var g := Vector2(_goal.x, _goal.z)
	for b in bodies_fn.call():
		var at: Vector3 = b[0]
		var c := Vector2(at.x, at.z)
		var r: float = float(b[1]) + BODY_R
		if absf(at.y - _floor_y) < 1.2 and g.distance_to(c) < r and here.distance_to(c) < r + 0.06:
			return true
	return false


func is_walking() -> bool:
	return _walking or not _path.is_empty()


func face_point(p: Vector3) -> void:
	facing = atan2(p.x - position.x, p.z - position.z)


func face_yaw(y: float) -> void:
	facing = y


## He hits the ground (the stranger shot in the draw): tips over backwards and lies there.
func fall_dead() -> void:
	dead = true
	_walking = false
	_path = []


## Shot while he lay on his belly: he slumps where he is in `clip`, face down, instead of falling over backwards.
func fall_prone(clip: String) -> void:
	fall_dead()
	_slumped = true
	hold_clip(clip)


var _slumped: bool = false


func _settle_slumped(delta: float) -> void:
	if _lie.is_empty():
		_lay_out()
		facing = rotation.y
		if model != null: model.rotation = Vector3.ZERO
	_fall = minf(1.0, _fall + delta * 2.6)
	var ground_y: float = float(_lie.get("y", NAN))
	if not is_nan(ground_y):
		_floor_y = move_toward(_floor_y, ground_y, delta * 4.0)
	position.y = _floor_y
	if _fall >= 1.0 and not _bled:
		_bled = true
		var chest := Vector3(0.0, 0.0, height_m * 0.22)
		if corpse_pool:
			Ep2BloodFx.pool(self, (global_transform if is_inside_tree() else transform) * chest, 0.55 * clampf(height_m / 1.8, 0.6, 1.4), 2.0)
		Ep2BloodFx.stain(model, (model.global_transform if model.is_inside_tree() else transform * model.transform) \
			* (model.transform.affine_inverse() * (chest + Vector3(0.0, 0.30, 0.0))), Vector3.UP, 1.1)


var corpse_ground_fn: Callable = Callable()
## A pool spreads under him once he is down (off where the room already pours its own: the draw, the town law).
var corpse_pool: bool = true
var _lie: Dictionary = {}
var _lie_lift: float = NAN
var _lie_chest := Vector3.ZERO
var _lie_mesh: MeshInstance3D = null
var _drop_v: float = 0.0
var _stand_xf := Transform3D.IDENTITY
var _bled: bool = false
var _prone: bool = false                       # he fell on his face


## Stands a fallen man back up where he is (patched up after being shot).
func revive() -> void:
	dead = false
	_slumped = false
	if model != null and _fall > 0.0:
		model.transform = _stand_xf
	_lie = {}
	_lie_lift = NAN
	_drop_v = 0.0
	_fall = 0.0
	_bled = false
	_prone = false
	_was_struck = false
	_blow = Vector3(0.0, 0.0, -1.0)


func _settle_dead(delta: float) -> void:
	if _slumped:
		_settle_slumped(delta)
		return
	if _lie.is_empty():
		if model != null:
			_stand_xf = model.transform
		_lay_out()
	_fall = minf(1.0, _fall + delta * 2.6)
	var k: float = _fall * _fall * (3.0 - 2.0 * _fall)
	var tip := Basis(Vector3.RIGHT, (PI * 0.5 - float(_lie.get("pitch", 0.0)) if _prone else -PI * 0.5 + float(_lie.get("pitch", 0.0))) * k)
	var roll := Basis((tip * Vector3.UP).normalized(), float(_lie.get("roll", 0.0)) * k)      # about his own length: shoulders on a cross slope
	model.quaternion = (roll * tip).get_rotation_quaternion()
	model.position.y = lerpf(-_rest_box.position.y * _rest_scale if _rest_box.size.y > 0.0 else 0.0, _lie_lift, k)
	var ground_y: float = float(_lie.get("y", NAN))
	if not is_nan(ground_y):
		if _floor_y > ground_y + 0.001:                 # he died above the ground (a raised floor, a saddle): he drops to it
			_drop_v += 9.8 * delta
			_floor_y = maxf(ground_y, _floor_y - _drop_v * delta)
		else:
			_floor_y = ground_y
	position.y = _floor_y
	if _fall >= 1.0 and not _bled and absf(_floor_y - (ground_y if not is_nan(ground_y) else _floor_y)) < 0.01:
		_bleed()


## Where he lies: his fall line (backwards), turned only as far as the ground needs; the depth of a static body pressed flat.
func _lay_out() -> void:
	var yaw: float = rotation.y
	_prone = false
	if _was_struck:
		_prone = _rigged and _blow.z > FACE_DOWN_FROM
		# he goes down along the blow: his back (or his face) turns toward the way it drove him
		yaw += clampf(atan2(_blow.x, _blow.z) if _prone else atan2(-_blow.x, -_blow.z), -SPUN_MOST, SPUN_MOST)
	var head: float = 0.0 if _prone else PI     # his head lies this far round from the way he faces
	var length: float = (_rest_box.size.y * _rest_scale) if _rest_box.size.y > 0.0 else height_m
	var ground: Callable = corpse_ground_fn
	if not ground.is_valid() and ground_fn.is_valid() and not use_height:
		ground = ground_fn
	if ground.is_valid():
		_lie = Ep2CorpseSettle.lie(Vector3(position.x, _floor_y, position.z), yaw + head, length * 0.92, ground)
	if _lie.is_empty() or is_nan(float(_lie.get("y", NAN))):
		_lie = {"yaw": yaw + head, "pitch": 0.0, "roll": 0.0, "y": NAN, "even": true}
	facing = wrapf(float(_lie["yaw"]) - head, -PI, PI)
	var back_z: float = _rest_box.position.z
	var front_z: float = _rest_box.end.z
	if not _rigged and model != null:
		for node in model.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = node
			if mi.mesh == null or mi.skin != null or not mi.transform.is_equal_approx(Transform3D.IDENTITY):
				continue
			if not (mi.get_parent() == model or mi.get_parent().get_parent() == model):
				continue
			var flat: Mesh = Ep2CorpseSettle.flat_mesh(mi.mesh)
			mi.mesh = flat
			if mi.visible:
				var box: AABB = flat.get_aabb()
				back_z = box.position.z
				front_z = box.end.z
				_lie_mesh = mi
	_lie_lift = (front_z if _prone else -back_z) * _rest_scale if _rest_box.size.y > 0.0 else 0.16
	var bb: AABB = _rest_box
	_lie_chest = Vector3(bb.position.x + bb.size.x * 0.5, bb.position.y + bb.size.y * 0.68, lerpf(back_z, front_z, 0.15 if _prone else 0.85))


func _bleed() -> void:
	_bled = true
	if model == null:
		return
	var length: float = (_rest_box.size.y * _rest_scale) if _rest_box.size.y > 0.0 else height_m
	var pitch: float = float(_lie.get("pitch", 0.0))
	var mid_local := Vector3(0.0, sin(pitch) * length * 0.42, (1.0 if _prone else -1.0) * cos(pitch) * length * 0.42)   # under his chest
	var on: Node3D = _lie_mesh if _lie_mesh != null else model
	if find_child("BloodStain", true, false) == null and not _was_struck:
		var chest: Vector3 = (on.global_transform if on.is_inside_tree() else transform * model.transform) * _lie_chest
		var up: Vector3 = (on.global_basis if on.is_inside_tree() else (transform.basis * model.transform.basis)) * Vector3.BACK
		Ep2BloodFx.stain(on, chest, up.normalized(), 1.1)
	if corpse_pool:
		var at: Vector3 = (global_transform if is_inside_tree() else transform) * mid_local
		Ep2BloodFx.pool(self, at, 0.55 * clampf(length / 1.8, 0.6, 1.4), 2.0)


## Height of the lowest sole above this node's origin (metres, last drawn pose), NAN when the rig has no feet.
func _sole_height() -> float:
	if _skel == null:
		var sks: Array = model.find_children("*", "Skeleton3D", true, false) if model else []
		if sks.is_empty():
			return NAN
		_skel = sks[0]
		_feet = Ep2SpatialFit.foot_bones(_skel)
	if _feet.is_empty() or not _skel.is_inside_tree():
		return NAN
	if _sole_off < 0.0:
		_sole_off = Ep2SpatialFit.sole_offset(_skel)
	var g: Transform3D = _skel.global_transform
	var low: float = INF
	for b in _feet:
		low = minf(low, (g * _skel.get_bone_global_pose(b)).origin.y)
	return low - _sole_off - global_position.y


## A little kick back when he fires.
func kick() -> void:
	_kick = 1.0


## Startled by a bang at `source` (New Shit 1122 P3-E): after `delay` s he turns to it and flinches - a quick recoil back and a dip
## at the knees over ~0.45 s. Ep2TownPeople holds him in place through it, then lets him run.
func startle(source: Vector3, delay: float, turn: bool = true) -> void:
	if turn:
		face_point(source)
	_startle_wait = maxf(0.0, delay)
	_startle = 0.0


## Struck hard at close quarters: he is thrown back off his balance, his shoulders twisting away and his knees giving, then rights himself.
const REEL_S := 1.0
var _reel: float = 0.0
## The way the last blow drove him, in his own frame (x to his left, +z ahead); backwards until one lands.
var _blow := Vector3(0.0, 0.0, -1.0)
var _was_struck: bool = false
const FACE_DOWN_FROM := 0.45                  # a blow this much from behind throws him on his face
const SPUN_MOST := 1.05                       # radians a blow from the side turns him as he goes down


## A blow along `dir` (world): how he reels and which way he falls follow it. Call it before or right after `fall_dead`.
func struck(dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() < 1e-6:
		return
	var frame: Basis = global_basis if is_inside_tree() else basis
	_blow = (frame.orthonormalized().inverse() * flat).normalized()
	_blow.y = 0.0
	_was_struck = true


## Model rotation at the height of a reel: over the way the blow went, twisted from it.
func _reel_turn() -> Vector3:
	return Vector3(0.40 * _blow.z, 0.55 * (1.0 if _blow.x >= 0.0 else -1.0), -0.30 * _blow.x if _was_struck else -0.20)

func reel() -> void:
	_reel = 0.0001


## 0..1: off balance in the first fifth, then slowly upright again.
func reel_amount() -> float:
	if _reel <= 0.0:
		return 0.0
	return smoothstep(0.0, 0.2, _reel) * (1.0 - smoothstep(0.35, 1.0, _reel))


func startle_amount() -> float:
	return sin(clampf(_startle, 0.0, 1.0) * PI)


func step(delta: float) -> void:
	_t += delta
	var moving: bool = false
	var pace: float = _speed
	if _walking and not dead and _startle_wait < 0.0 and _startle <= 0.0:      # a startled man is rooted for the flinch, then runs
		var d: Vector3 = _goal - Vector3(position.x, _floor_y, position.z)
		if not use_height:
			d.y = 0.0
		var flat := Vector3(d.x, 0.0, d.z)
		if d.length() < arrival_radius or (bodies_fn.is_valid() and _goal_taken()):
			_walking = false
			if not _path.is_empty():
				walk_to(_path.pop_front(), _speed)
				moving = true                          # through a corner without breaking step
			else:
				arrived.emit()
		else:
			moving = true
			if flat.length() > 0.0005:
				facing = atan2(d.x, d.z)
			# speed is ground speed: on a stair the rise rides along with the run
			if max_turn_deg_s > 0.0 and flat.length() > 0.0005:
				# a capped turn: walk on slower while the body still faces away from the way he goes (never a sideways glide)
				pace *= clampf(cos(wrapf(atan2(d.x, d.z) - rotation.y, -PI, PI)), 0.15, 1.0)
			if ease_m > 0.0:
				var left: float = flat.length() if settle_at_goal and _path.is_empty() else ease_m
				pace *= lerpf(0.45, 1.0, smoothstep(0.0, 1.0, minf(_gathered, left) / ease_m))
				_gathered += pace * delta
			var stepv: Vector3 = d * minf(1.0, (pace * delta) / maxf(flat.length() if flat.length() > 0.02 else d.length(), 0.001))
			if bodies_fn.is_valid():
				var past: Vector3 = _past_bodies(stepv)
				if past == Vector3.ZERO and stepv != Vector3.ZERO:
					moving = false
					held_s += delta
				else:
					held_s = maxf(0.0, held_s - delta)
					if not past.is_equal_approx(stepv):
						facing = atan2(past.x, past.z)
				stepv = past
			position.x += stepv.x
			position.z += stepv.z
			if not _follow_ground:
				_floor_y += stepv.y
			if moving:
				_phase += delta * _speed * 4.6
	# walking: a quick turn into the travel heading (time constant ~0.07 s, a pivot rather than a moonwalk); standing: the gentle settle
	var turned: float = lerp_angle(rotation.y, facing if moving or is_nan(gesture_yaw) else gesture_yaw, clampf((WALK_TURN_RATE if moving else (turn_rate if turn_rate > 0.0 else 7.0)) * delta, 0.0, 1.0))
	if max_turn_deg_s > 0.0:
		var cap: float = deg_to_rad(max_turn_deg_s) * delta
		turned = rotation.y + clampf(wrapf(turned - rotation.y, -PI, PI), -cap, cap)
	rotation.y = turned
	if ground_fn.is_valid() and not use_height:
		_floor_y = move_toward(_floor_y, float(ground_fn.call(position)), GROUND_FOLLOW * delta)
	elif ground_fn.is_valid() and not dead:
		var under: float = _not_under_floor(Vector3(position.x, _floor_y, position.z))
		if _follow_ground and _walking:
			var g: float = float(ground_fn.call(position))
			if not is_nan(g):
				_floor_y = g if g > _floor_y else move_toward(_floor_y, g, GROUND_FOLLOW * delta)
		elif under > _floor_y and not ("sit" in _clip or "ride" in _clip or "play" in _clip):
			_floor_y = under if _walking else _rise_to(under, delta)   # a seated pose rests on its seat, not the floor
	if model == null:
		position.y = _floor_y
		return
	_kick = maxf(0.0, _kick - delta * 6.0)
	if _startle_wait >= 0.0:
		_startle_wait -= delta
		if _startle_wait < 0.0:
			_startle = 0.0001
	elif _startle > 0.0:
		_startle = _startle + delta / 0.45
		if _startle >= 1.0:
			_startle = 0.0
	var flinch: float = startle_amount() if _startle > 0.0 else 0.0
	if _reel > 0.0:
		_reel = 0.0 if _reel + delta / REEL_S >= 1.0 else _reel + delta / REEL_S
	var reel: Vector3 = _reel_turn() * reel_amount()
	if dead:
		_settle_dead(delta)
		return
	if _rigged:
		# the clips carry the body: only the stride lift and a shot's recoil ride on top
		var want: String = walk_clip if moving else _base_clip
		if _gesture_left > 0.0:
			_gesture_left = 0.0 if moving else _gesture_left - delta
			if _gesture_left <= 0.0 and not moving:
				var was: float = clip_blend
				clip_blend = maxf(clip_blend, 0.3)          # ease back into the stand, not a snap
				play_clip(want)
				clip_blend = was
		elif _clip != want.to_lower():
			play_clip(want)
		if walk_clip_speed > 0.0:
			_anim.speed_scale = clampf(pace / walk_clip_speed, 0.45, 1.8) if moving else 1.0
		model.rotation = Vector3(-0.08 * _kick - 0.13 * flinch + reel.x, reel.y, 0.04 * flinch + reel.z)
		var bob: float = (absf(sin(_phase)) * 0.035) if moving and not use_height and procedural_bob else 0.0
		var seated: bool = "sit" in _clip or "ride" in _clip or "play" in _clip
		var rel: float = _sole_height()
		var want_fix: float = 0.0 if ((seated and not _clip.begins_with("onbench")) or is_nan(rel) or _clip in floor_true_clips) else -rel     # rel is measured from this node's origin: the fix is its negative
		_sole_fix = move_toward(_sole_fix, want_fix, SOLE_SNAP_RATE * delta)
		position.y = _floor_y + bob + _sole_fix - 0.05 * flinch
		return
	model.rotation = Vector3(-0.08 * _kick - 0.13 * flinch + reel.x, reel.y, (0.035 * sin(_phase) if moving else 0.0) + 0.04 * flinch + reel.z)
	position.y = _floor_y + ((absf(sin(_phase)) * 0.035) if moving else 0.0) - 0.05 * flinch
	var breath: float = 1.0 + 0.004 * sin(_t * 2.0)
	model.scale = Vector3(model.scale.x, absf(model.scale.x) * breath, model.scale.z)
