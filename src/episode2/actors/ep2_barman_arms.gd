class_name Ep2BarmanArms
extends RefCounted
## THE BARTENDER'S ARMS (founder New Fixes B7, 2026-11-29: "I want the bartender to be able to move his arms").
##
## The barman's rig (tools/ep2_motion/add_protected_arms.py: Hips, Spine, Head, Left/Right Arm, ForeArm, Hand) shipped with one
## clip, a standing Idle, so he stood behind the bar with his arms at his sides while glasses appeared on it. His work clips are
## BUILT IN THE ENGINE from his own skeleton and the bar he stands at (the Ep2DrinkPose method: a spine lean, a two-bone reach of
## each arm to a measured point, the hand aimed and turned so the palm faces what it touches), so every hand target is a point ON
## the bar top or ON the glass, not a guess:
##   Wipe  - a rag in the right hand circles on the bar top, the left palm flat on the bar (loop)
##   Lean  - both palms on the bar, weight forward, breathing (loop)
##   Pour  - the left hand brings a glass up by its rim and sets it on the bar, then rests beside it; the right hand lifts the bottle
##           over it, tips it, rights it and puts it back down; the left hand takes the rim again
##   Slide - the left hand pushes the glass across the bar and lets go; the glass slides on to the customer and stops
## The glass moves only while his hand is on it (carried up, pushed) or after his push (the slide). Measured by
## tests/ep2_spatial_fit_test.gd (_bar_arms) on his CPU-skinned hand vertices: palms on the bar top, fingers on the glass.

const PALM := 0.06                 # m from the wrist to the palm's centre along the hand (fallback: calibrate_hands measures it)
const PALM_SKIN := 0.025           # m from the palm's centre to its skin (fallback: calibrate_hands measures it)
const GLASS_H := 0.11              # m: the whiskey glass's height (gold_town sizes the prop to 0.11 m); he holds it by the rim, palm down
const BOTTLE_R := 0.038
const BOTTLE_H := 0.3
const POUR_LEN := 3.1
const FETCH_T := 0.3               # s into Pour: his hands are under the bar (the clip has blended in) and come up with glass and bottle
const SET_T := 0.8                 # ...the glass stands on the bar
const POUR_FLOW := [1.55, 2.1]     # ...the bottle is tipped over it and the whiskey runs
const SLIDE_LEN := 1.1
const SLIDE_RELEASE := 0.45        # s into Slide: the hand lets go
const SLIDE_PUSH := 0.1            # m the hand pushes the glass before letting go
const GLIDE_S := 0.7               # s the glass slides on after the push
const WIPE_S := 7.0                # the idle round: wipe the bar this long, then lean on it this long
const LEAN_S := 6.0
const CLIPS := ["Wipe", "Lean", "Pour", "Slide"]

var folk: Ep2TownFolk = null
var bar_near: float = 0.3          # m from his feet to the bar's back edge, straight ahead
var bar_top: float = 1.2           # m: the bar top over his floor
var rag: Node3D = null
var bottle: Node3D = null
var _skel: Skeleton3D = null
var _rel: Transform3D = Transform3D()        # skeleton -> actor-local
var _unit: float = 1.0                       # metres per skeleton unit
var _idx: Dictionary = {}
var _n_local: Dictionary = {}                # "L"/"R" -> palm normal in the hand bone's frame
var _thumb_local: Dictionary = {}            # "L"/"R" -> thumb direction in the hand bone's frame
var _home: Vector3 = Vector3.ZERO
var palm_along: Dictionary = {"L": PALM, "R": PALM}      # m: wrist -> the palm's centre along the hand, measured on his skin
var palm_skin: Dictionary = {"L": PALM_SKIN, "R": PALM_SKIN}   # m: the palm's centre (on the bone axis) -> the palm's skin
var hand_low: Dictionary = {"L": PALM_SKIN, "R": PALM_SKIN}    # m: ...-> the furthest skin of the whole hand that way (curled fingers)
var _hand_pts: Dictionary = {}                               # "L"/"R" -> his hand's vertices in the hand bone's frame (bind pose)
var _hand_recs: Dictionary = {}                              # "L"/"R" -> Ep2SpatialFit.skin_records of that hand (for contact)
## How close (m) a solved hand's real skin must come to what it touches; the solver re-aims until it does.
const CONTACT_TOL := 0.004
var _cycle_t: float = 0.0
var _queue: Array = []                       # [[glass, target]] waiting to be served
var _job: Array = []                         # the glass being served: [glass, target]
var _phase: String = ""                      # "", "pour", "slide", "glide"
var _t: float = 0.0
var _carry: Transform3D = Transform3D()      # the glass in his left hand's frame while his hand is on it
var _glide_from: Vector3 = Vector3.ZERO
var _rim_carry: Transform3D = Transform3D(Basis(), Vector3(0, -0.17, 0))  # the glass in his hand's frame, held by the rim (solved)
var _last_hand: Dictionary = {}                # "L"/"R" -> the hand's frame (actor frame, unscaled) of the last solved pose
var _shown: bool = false                       # the served glass has come up from under the bar
var stream: MeshInstance3D = null              # the whiskey running from the bottle's mouth into the glass while he pours
var webs_cut: int = 0                          # triangles that fused his hands to his thighs, taken out of his drawn mesh (_cut_webs)


## Build the clips for `who` standing `near` metres short of the bar's back edge, the bar top `top` metres over his floor.
## Call after he is placed and turned to face the bar. False when the rig lacks an arm bone (he keeps his Idle).
func install(who: Ep2TownFolk, near: float, top: float) -> bool:
	folk = who
	bar_near = near
	bar_top = top
	_home = who.position
	var player: AnimationPlayer = who.anim_player()
	_skel = Ep2SpatialFit.skeleton_of(who)
	if player == null or _skel == null:
		return false
	for n in ["Spine", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]:
		var i: int = _skel.find_bone(n)
		if i < 0:
			return false
		_idx[n] = i
	# skeleton -> the actor's own frame (no scene tree needed: the transforms up to the actor)
	_rel = Ep2SpatialFit.to_actor(_skel, who)
	_unit = _rel.basis.get_scale().x
	webs_cut = _cut_webs()
	_rest_frames()
	_calibrate_hands()
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(player)
	var root: Node = player.get_node(player.root_node)
	var path: String = str(root.get_path_to(_skel))
	for clip in CLIPS:
		var anim: Animation = _bake(clip, path)
		if lib.has_animation(clip):
			lib.remove_animation(clip)
		lib.add_animation(clip, anim)
	# where the glass hangs under his palm when he holds it by the rim: from the solved set-down pose, not a guess
	_solve({"tilt": 7.0, "L": _rim_hold(_spot_local())})
	if _last_hand.has("L"):
		_rim_carry = (_last_hand["L"] as Transform3D).affine_inverse() * Transform3D(Basis(), _spot_local())
	who.clip_blend = 0.3
	# his clips advance in step() BEFORE the glass is put in his hand, so it rides this frame's pose, not the last one's
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_make_props()
	who.hold_clip("Wipe")
	return true


## Pour a whiskey into `glass` and slide it along the bar to `target` (the glass's base, in the same space as glass.position).
## A glass already standing on the bar is only put in its place (he does not snatch it back under the bar). A second call queues
## behind the first; a queued glass waits under the bar.
func serve(glass: Node3D, target: Vector3) -> void:
	if glass == null:
		return
	if glass.visible and not _is_job(glass):
		glass.position = target
		return
	if _is_job(glass):
		return
	glass.visible = false
	_queue.append([glass, target])


func _is_job(glass: Node3D) -> bool:
	if not _job.is_empty() and _job[0] == glass:
		return true
	for j in _queue:
		if j[0] == glass:
			return true
	return false


func is_serving() -> bool:
	return _phase != "" or not _queue.is_empty()


## Where the pour happens (the glass's base, the parent's space): in front of him on the bar, on his left.
func pour_spot() -> Vector3:
	return folk.transform * _spot_local()


func _spot_local() -> Vector3:
	return Vector3(0.2, bar_top, bar_near + 0.12)


func step(delta: float) -> void:
	if folk == null or _skel == null:
		return
	var ap: AnimationPlayer = folk.anim_player()
	if ap != null:
		ap.advance(delta)
	if folk.dead or folk.is_walking() or folk.position.distance_to(_home) > 0.3:
		if folk.current_clip() in ["wipe", "lean", "pour", "slide"]:
			folk.hold_clip("Idle")
		_hide_props()
		_finish_job()
		return
	if _phase == "" and not _queue.is_empty():
		_job = _queue.pop_front()
		_phase = "pour"
		_t = 0.0
		_start("Pour")
		_shown = false
		bottle.visible = false
		rag.visible = false
	if _phase == "":
		_idle_round(delta)
		return
	_t += delta
	var glass: Node3D = _job[0]
	if not is_instance_valid(glass) or (_shown and not glass.visible):      # taken (Lil Blunt drinks it) mid-serve
		_job = []
		_phase = ""
		bottle.visible = false
		stream.visible = false
		return
	match _phase:
		"pour":
			if _t < FETCH_T:
				pass                                            # reaching under the bar for them
			elif _t < SET_T:
				if not _shown:
					_shown = true
					glass.visible = true
					bottle.visible = true
				glass.transform = _seat_on_skin(_hand_frame("L") * _rim_carry)
			else:
				glass.transform = Transform3D(Basis(), pour_spot())
			_tick_stream(glass, _t >= POUR_FLOW[0] and _t < POUR_FLOW[1])
			if _t >= POUR_LEN:
				bottle.visible = false
				stream.visible = false
				_phase = "slide"
				_t = 0.0
				_start("Slide")
				_carry = _hand_frame("L").affine_inverse() * glass.transform
		"slide":
			if _t < SLIDE_RELEASE:
				glass.transform = _seat_on_skin(_hand_frame("L") * _carry)
			else:
				_phase = "glide"
				glass.basis = Basis()                      # let go: it stands on its foot
				_glide_from = glass.position
				_t = 0.0
		"glide":
			var k: float = clampf(_t / GLIDE_S, 0.0, 1.0)
			glass.position = _glide_from.lerp(_job[1], 1.0 - (1.0 - k) * (1.0 - k))       # eases out to a stop
			if k >= 1.0 and _t >= SLIDE_LEN - SLIDE_RELEASE:
				_phase = ""
				_job = []
				_cycle_t = 0.0
				folk.hold_clip("Lean")


## Play `clip` from its start (AnimationPlayer.play on the clip already current would carry on from where it was).
func _start(clip: String) -> void:
	var ap: AnimationPlayer = folk.anim_player()
	var again: bool = ap != null and str(ap.current_animation).ends_with(clip)
	folk.hold_clip(clip)
	if again:
		ap.seek(0.0, true)


## A glass held by the rim, set so its rim meets the skin over its mouth on the pose drawn NOW: the skin round his wrist blends
## with the forearm, so the hand bone alone carries it a centimetre or three off his fingers as the wrist bends.
func _seat_on_skin(xf: Transform3D) -> Transform3D:
	if not _hand_recs.has("L"):
		return xf
	var poses: Dictionary = {}
	var low: float = INF
	var inv: Transform3D = xf.affine_inverse()
	for rec in (_hand_recs["L"] as Array):
		var w := Vector3.ZERO
		var ws: float = 0.0
		for e in rec:
			var b: int = e[0]
			if not poses.has(b):
				poses[b] = folk.transform * _rel * _skel.get_bone_global_pose(b)
			w += ((poses[b] as Transform3D) * (e[2] as Vector3)) * float(e[1])
			ws += float(e[1])
		if ws <= 0.0:
			continue
		var lq: Vector3 = inv * (w / ws)
		if Vector2(lq.x, lq.z).length() <= 0.05:
			low = minf(low, lq.y)
	if low == INF:
		return xf
	return xf * Transform3D(Basis(), Vector3(0, low - GLASS_H, 0))


## His hand's frame (unscaled), in the parent's space: what a glass held by the rim rides on (his mitt of a hand is wider than the
## tumbler is tall, so a side grip would put his knuckles through the bar top).
func _hand_frame(side: String) -> Transform3D:
	var h: int = _idx[("Left" if side == "L" else "Right") + "Hand"]
	var xf: Transform3D = _rel * _skel.get_bone_global_pose(h)
	return folk.transform * Transform3D(xf.basis.orthonormalized(), xf.origin)


## The left hand on the rim of a glass standing at `base` (actor frame): palm down over its mouth, the skin over it on the rim.
func _rim_hold(base: Vector3) -> Array:
	return [base + UP * (GLASS_H + float(palm_skin["L"])), FWD, -UP, {"y": base.y + GLASS_H, "at": base, "r": 0.05}]


func _idle_round(delta: float) -> void:
	_cycle_t += delta
	var wiping: bool = fmod(_cycle_t, WIPE_S + LEAN_S) < WIPE_S
	folk.hold_clip("Wipe" if wiping else "Lean")
	rag.visible = wiping
	bottle.visible = false


## The stream from the bottle's mouth straight down to the glass's mouth (in the actor's frame, so no scene tree is needed).
func _tick_stream(glass: Node3D, on: bool) -> void:
	if stream == null:
		return
	stream.visible = on
	if not on:
		return
	var hand: Transform3D = _rel * _skel.get_bone_global_pose(_idx["RightHand"])
	var mouth: Vector3 = hand * bottle.transform * Vector3(0, BOTTLE_H * 0.44, 0)
	var rim: Vector3 = folk.transform.affine_inverse() * (glass.position + Vector3.UP * (GLASS_H * 0.6))
	var len: float = maxf(0.01, mouth.y - rim.y)
	stream.transform = Transform3D(Basis().scaled(Vector3(1, len, 1)), Vector3(mouth.x, mouth.y - len * 0.5, mouth.z))


func _finish_job() -> void:
	if not _job.is_empty() and is_instance_valid(_job[0]):
		(_job[0] as Node3D).transform = Transform3D(Basis(), _job[1])
		(_job[0] as Node3D).visible = true
	_job = []
	_phase = ""
	for j in _queue:
		if is_instance_valid(j[0]):
			(j[0] as Node3D).position = j[1]
			(j[0] as Node3D).visible = true
	_queue.clear()


func _hide_props() -> void:
	if stream != null:
		stream.visible = false
	if rag != null:
		rag.visible = false
	if bottle != null:
		bottle.visible = false


## His palm's centre, in the parent's space (where the glass's position lives), from the drawn pose.
func _palm(side: String) -> Vector3:
	var h: int = _idx[("Left" if side == "L" else "Right") + "Hand"]
	var xf: Transform3D = _rel * _skel.get_bone_global_pose(h)
	var p: Vector3 = xf * (Vector3.UP * (float(palm_along[side]) / _unit))
	return folk.transform * p


# --- props ------------------------------------------------------------------------------------------------------------

func _make_props() -> void:
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.86, 0.83, 0.74)
	cloth.roughness = 0.95
	rag = _hold_node("Rag", "R")
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.13, 0.014, 0.1)
	bm.material = cloth
	box.mesh = bm
	rag.add_child(box)
	# under the palm (the palm faces the bar while he wipes)
	_place_in_hand(rag, "R", float(hand_low["R"]) - 0.006, Vector3.ZERO)       # between his fingers and the bar top
	# a whiskey bottle that reads as one at a few metres: dark glass body, a pale label, sloped shoulder, long neck, cork. Origin at its
	# middle, +Y to the cork, BOTTLE_H tall.
	bottle = _hold_node("Bottle", "R")
	var glass_m := StandardMaterial3D.new()
	glass_m.albedo_color = Color(0.16, 0.1, 0.035)
	glass_m.roughness = 0.12
	glass_m.metallic_specular = 0.9
	glass_m.rim_enabled = true
	glass_m.rim = 0.5
	var label_m := StandardMaterial3D.new()
	label_m.albedo_color = Color(0.86, 0.78, 0.58)
	label_m.roughness = 0.9
	var cork_m := StandardMaterial3D.new()
	cork_m.albedo_color = Color(0.55, 0.38, 0.2)
	cork_m.roughness = 0.95
	var h: float = BOTTLE_H
	for part in [[BOTTLE_R, BOTTLE_R, 0.6 * h, -0.2 * h, glass_m], [BOTTLE_R + 0.0015, BOTTLE_R + 0.0015, 0.24 * h, -0.22 * h, label_m],
			[0.014, BOTTLE_R, 0.12 * h, 0.16 * h, glass_m], [0.013, 0.014, 0.22 * h, 0.33 * h, glass_m], [0.011, 0.011, 0.06 * h, 0.47 * h, cork_m]]:
		var mi := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = part[0]
		cyl.bottom_radius = part[1]
		cyl.height = part[2]
		cyl.radial_segments = 20
		cyl.material = part[4]
		mi.mesh = cyl
		mi.position = Vector3(0, part[3], 0)
		bottle.add_child(mi)
	# the pour: a thin amber stream from the mouth while the bottle is tipped (placed each frame in _tick_stream)
	stream = MeshInstance3D.new()
	stream.name = "WhiskeyStream"
	var sm := CylinderMesh.new()
	sm.top_radius = 0.0035
	sm.bottom_radius = 0.0045
	sm.height = 1.0
	sm.radial_segments = 8
	var amber := StandardMaterial3D.new()
	amber.albedo_color = Color(0.78, 0.45, 0.12, 0.8)
	amber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amber.roughness = 0.1
	sm.material = amber
	stream.mesh = sm
	stream.visible = false
	folk.add_child(stream)
	# held round its body, its axis along his thumb (upright when the thumb is up)
	_place_in_hand(bottle, "R", float(palm_skin["R"]) + BOTTLE_R, Vector3.UP)
	rag.visible = true
	bottle.visible = false


## A node carried by a hand bone (BoneAttachment3D on the skeleton), at metres scale whatever the model's scale.
func _hold_node(n: String, side: String) -> Node3D:
	var att := BoneAttachment3D.new()
	att.name = "Hold_" + n
	_skel.add_child(att)
	att.bone_name = ("Left" if side == "L" else "Right") + "Hand"
	var node := Node3D.new()
	node.name = n
	att.add_child(node)
	return node


## Put `node` against the palm of `side`: `out` metres off the palm's centre along its normal; `axis_up` (Vector3.UP) turns the
## node's +Y onto the thumb; ZERO lays its +Y along the palm normal (a rag flat under the palm).
func _place_in_hand(node: Node3D, side: String, out: float, axis_up: Vector3) -> void:
	var n: Vector3 = _n_local[side]
	var th: Vector3 = _thumb_local[side]
	var along: Vector3 = Vector3.UP                       # the hand bone's own axis
	var y_axis: Vector3 = th if axis_up != Vector3.ZERO else -n
	var x_axis: Vector3 = along.cross(y_axis).normalized() if absf(along.dot(y_axis)) < 0.99 else n.cross(y_axis).normalized()
	var z_axis: Vector3 = x_axis.cross(y_axis).normalized()
	var b := Basis(x_axis, y_axis, z_axis).orthonormalized()
	node.transform = Transform3D(b.scaled(Vector3.ONE / _unit), (along * float(palm_along[side]) + n * out) / _unit)


# --- solving ----------------------------------------------------------------------------------------------------------

## His Tripo body was generated with the arms pressed to his flanks and the hands on his thighs, and the mesh joins them: triangles
## run from arm, forearm and hand vertices to body vertices. While his arms hung at his sides (the one Idle) they never stretched; lifted to the bar they pull into
## webbed fans 60-80 cm long (Ep2SpatialFit.skin_stretch). This drops exactly those bridges from the mesh he is DRAWN with: a
## triangle with one corner carried mostly by an arm bone and another mostly by the torso, below mid upper-arm (vertices there are
## made wholly arm or wholly body first). The thigh side they open is behind the bar (its body stands to 1.2 m, his hips are at
## 0.9 m); the flank is under his arm. The GLB on disk is untouched.
func _cut_webs() -> int:
	var arm_bones := {}
	var body_bones := {}
	for n in ["LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]:
		arm_bones[_skel.find_bone(n)] = true
	for n in ["Hips", "Spine", "Head"]:
		var b: int = _skel.find_bone(n)
		if b >= 0:
			body_bones[b] = true
	# below mid upper-arm the arm lay fused to his flank and his thighs; above it is the real shoulder, blended as rigged
	var elbow_y: float = minf(_skel.get_bone_global_rest(_idx["LeftForeArm"]).origin.y, _skel.get_bone_global_rest(_idx["RightForeArm"]).origin.y)
	var shoulder_y: float = minf(_skel.get_bone_global_rest(_idx["LeftArm"]).origin.y, _skel.get_bone_global_rest(_idx["RightArm"]).origin.y)
	elbow_y = lerpf(elbow_y, shoulder_y, 0.5)
	var cut: int = 0
	for mi in _skel.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null or m.skin == null:
			continue
		var bind_bone := PackedInt32Array()
		var binds: Array[Transform3D] = []
		for bi in m.skin.get_bind_count():
			var bb: int = m.skin.get_bind_bone(bi)
			if bb < 0:
				bb = _skel.find_bone(m.skin.get_bind_name(bi))
			bind_bone.append(bb)
			binds.append(m.skin.get_bind_pose(bi))
		var out := ArrayMesh.new()
		var any: bool = false
		for si in m.mesh.get_surface_count():
			var arr: Array = m.mesh.surface_get_arrays(si)
			var mat: Material = m.mesh.surface_get_material(si)
			if arr[Mesh.ARRAY_BONES] == null or arr[Mesh.ARRAY_INDEX] == null:
				out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
				out.surface_set_material(out.get_surface_count() - 1, mat)
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per: int = bones.size() / maxi(v.size(), 1)
			any = true
			var kind := PackedInt32Array()          # 1 = arm, 2 = torso, 0 = neither mostly
			var low := PackedByteArray()            # 1 = below his elbows at rest
			kind.resize(v.size())
			low.resize(v.size())
			for i in v.size():
				var wa: float = 0.0
				var wb: float = 0.0
				var p := Vector3.ZERO
				var ws: float = 0.0
				for k in per:
					var wk: float = w[i * per + k]
					var bi2: int = bones[i * per + k]
					if wk <= 0.0 or bi2 >= bind_bone.size() or bind_bone[bi2] < 0:
						continue
					if arm_bones.has(bind_bone[bi2]):
						wa += wk
					elif body_bones.has(bind_bone[bi2]):
						wb += wk
					p += (_skel.get_bone_global_rest(bind_bone[bi2]) * binds[bi2] * v[i]) * wk
					ws += wk
				kind[i] = 1 if wa >= 0.5 else (2 if wb >= 0.5 else 0)
				low[i] = 1 if ws > 0.0 and (p / ws).y < elbow_y else 0
				# below the elbows a vertex is wholly hand/forearm or wholly body: a thigh vertex keeping 20 % of the hand's weight is
				# pulled 20 % of the way up to the bar with it
				if low[i] == 1 and kind[i] != 0:
					var keep_arm: bool = kind[i] == 1
					var tot: float = 0.0
					for k in per:
						var bi3: int = bones[i * per + k]
						var is_arm: bool = bi3 < bind_bone.size() and bind_bone[bi3] >= 0 and arm_bones.has(bind_bone[bi3])
						if is_arm != keep_arm:
							w[i * per + k] = 0.0
						tot += w[i * per + k]
					if tot > 0.0:
						for k in per:
							w[i * per + k] /= tot
			_smooth_arm_weights(v, bones, w, per, bind_bone, binds, arr[Mesh.ARRAY_INDEX], elbow_y)
			arr[Mesh.ARRAY_BONES] = bones
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var keep := PackedInt32Array()
			var t: int = 0
			while t + 2 < idx.size():
				var a: int = idx[t]
				var b2: int = idx[t + 1]
				var c: int = idx[t + 2]
				var kinds: int = (1 << kind[a]) | (1 << kind[b2]) | (1 << kind[c])
				if (kinds & 2) != 0 and (kinds & 4) != 0 and (low[a] == 1 or low[b2] == 1 or low[c] == 1):
					cut += 1
					any = true
				else:
					keep.append(a)
					keep.append(b2)
					keep.append(c)
				t += 3
			arr[Mesh.ARRAY_INDEX] = keep
			arr[Mesh.ARRAY_WEIGHTS] = w
			# the importer's LODs index the old triangle list: rebuilt without them (one body, seen from a few metres)
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
			out.surface_set_material(out.get_surface_count() - 1, mat)
		if any:
			m.mesh = out
	return cut


## His rig's arm weights are noisy and hard: neighbouring skin on the outer upper arm carries 0.07 and 0.73 of the arm, and the elbow is
## split between upper arm and forearm by nearest bone, so bent to pour the back of his elbow stretched 20+ cm
## (Ep2SpatialFit.skin_stretch_cm). Two repairs, both on the arrays in place, above `fixed_below` (below it _cut_webs has already made
## each vertex wholly arm or wholly body):
##   1. each vertex's ARM SHARE (per side) is smoothed over the mesh's own neighbours (welded across UV seams) - the standard cure
##      for noisy weights; the body keeps the rest, in its original proportions
##   2. that share is spread along the arm (shoulder -> elbow -> wrist -> fingertips), blending over a band round elbow and wrist
const ELBOW_BAND := 0.045          # skeleton units each side of the elbow (~8 cm on him)
const WRIST_BAND := 0.02
const SMOOTH_PASSES := 12
func _smooth_arm_weights(v: PackedVector3Array, bones: PackedInt32Array, w: PackedFloat32Array, per: int, bind_bone: PackedInt32Array,
		binds: Array[Transform3D], idx: PackedInt32Array, fixed_below: float) -> void:
	var bind_of := {}
	for bi in bind_bone.size():
		bind_of[bind_bone[bi]] = bi
	var sides: Array = []
	for side in ["Left", "Right"]:
		var ids: Array = [_skel.find_bone(side + "Arm"), _skel.find_bone(side + "ForeArm"), _skel.find_bone(side + "Hand")]
		var ok: bool = true
		for b in ids:
			ok = ok and b >= 0 and bind_of.has(b)
		if ok:
			sides.append(ids)
	if sides.is_empty():
		return
	var spine: int = _skel.find_bone("Spine")
	var n: int = v.size()
	# rest positions, arm shares, body weights
	var pos := PackedVector3Array()
	pos.resize(n)
	var share: Array = []                         # per side: PackedFloat32Array
	for sd in sides:
		var f := PackedFloat32Array()
		f.resize(n)
		share.append(f)
	var body: Array = []                          # per vertex: {bone: weight}
	body.resize(n)
	for i in n:
		var p := Vector3.ZERO
		var ws: float = 0.0
		var bw := {}
		for k in per:
			var wk: float = w[i * per + k]
			var bi2: int = bones[i * per + k]
			if wk <= 0.0 or bi2 >= bind_bone.size() or bind_bone[bi2] < 0:
				continue
			var bb: int = bind_bone[bi2]
			p += (_skel.get_bone_global_rest(bb) * binds[bi2] * v[i]) * wk
			ws += wk
			var armed: bool = false
			for si in sides.size():
				if bb in sides[si]:
					share[si][i] += wk
					armed = true
			if not armed:
				bw[bb] = float(bw.get(bb, 0.0)) + wk
		pos[i] = p / ws if ws > 0.0 else v[i]
		body[i] = bw
	# neighbours, welded across seams (same rest position = one vertex)
	var weld := {}
	var gid := PackedInt32Array()
	gid.resize(n)
	for i in n:
		var key: Vector3i = Vector3i((pos[i] * 2000.0).round())
		if not weld.has(key):
			weld[key] = weld.size()
		gid[i] = weld[key]
	var groups: int = weld.size()
	var nb: Array = []
	nb.resize(groups)
	for g in groups:
		nb[g] = {}
	var t: int = 0
	while t + 2 < idx.size():
		for e in 3:
			var ga: int = gid[idx[t + e]]
			var gb: int = gid[idx[t + (e + 1) % 3]]
			if ga != gb:
				nb[ga][gb] = true
				nb[gb][ga] = true
		t += 3
	var free := PackedByteArray()
	free.resize(groups)
	var gy := PackedFloat32Array()
	gy.resize(groups)
	for i in n:
		gy[gid[i]] = pos[i].y
	for g in groups:
		free[g] = 1 if gy[g] >= fixed_below else 0
	for si in sides.size():
		var gs := PackedFloat32Array()
		gs.resize(groups)
		var cnt := PackedInt32Array()
		cnt.resize(groups)
		for i in n:
			gs[gid[i]] += share[si][i]
			cnt[gid[i]] += 1
		for g in groups:
			gs[g] /= maxf(1.0, float(cnt[g]))
		for it in SMOOTH_PASSES:
			var nxt: PackedFloat32Array = gs.duplicate()
			for g in groups:
				if free[g] == 0 or (nb[g] as Dictionary).is_empty():
					continue
				var m: float = 0.0
				for o in nb[g]:
					m += gs[o]
				nxt[g] = 0.5 * gs[g] + 0.5 * m / float((nb[g] as Dictionary).size())
			gs = nxt
		for i in n:
			share[si][i] = gs[gid[i]]
	# rebuild each touched vertex: arm share along its chain, the body keeps the rest
	for i in n:
		var si_best: int = -1
		var wa: float = 0.0
		for si in sides.size():
			if share[si][i] > wa:
				wa = share[si][i]
				si_best = si
		if si_best < 0 or wa <= 1e-4:
			continue
		var ids: Array = sides[si_best]
		var S: Vector3 = _skel.get_bone_global_rest(ids[0]).origin
		var E: Vector3 = _skel.get_bone_global_rest(ids[1]).origin
		var W: Vector3 = _skel.get_bone_global_rest(ids[2]).origin
		var T: Vector3 = W + (W - E).normalized() * 0.08
		var segs: Array = [[S, E], [E, W], [W, T]]
		var lens: Array = [S.distance_to(E), E.distance_to(W), W.distance_to(T)]
		var best: float = INF
		var along: float = 0.0
		var acc: float = 0.0
		for j in 3:
			var a: Vector3 = segs[j][0]
			var d: Vector3 = (segs[j][1] as Vector3) - a
			var tt: float = clampf((pos[i] - a).dot(d) / d.length_squared(), 0.0, 1.0)
			var dist: float = pos[i].distance_to(a + d * tt)
			if dist < best:
				best = dist
				along = acc + tt * float(lens[j])
			acc += float(lens[j])
		var k_e: float = smoothstep(-ELBOW_BAND, ELBOW_BAND, along - float(lens[0]))
		var k_w: float = smoothstep(-WRIST_BAND, WRIST_BAND, along - float(lens[0]) - float(lens[1]))
		var out := {}
		out[ids[0]] = wa * (1.0 - k_e)
		out[ids[1]] = float(out.get(ids[1], 0.0)) + wa * k_e * (1.0 - k_w)
		out[ids[2]] = float(out.get(ids[2], 0.0)) + wa * k_e * k_w
		var bw: Dictionary = body[i]
		var btot: float = 0.0
		for b in bw:
			btot += float(bw[b])
		if 1.0 - wa > 1e-4:
			if btot <= 0.0:
				out[spine] = float(out.get(spine, 0.0)) + (1.0 - wa)
			else:
				for b in bw:
					out[b] = float(out.get(b, 0.0)) + (1.0 - wa) * float(bw[b]) / btot
		# the `per` largest, renormalised
		var items: Array = []
		for b in out:
			if float(out[b]) > 1e-4:
				items.append([float(out[b]), b])
		items.sort()
		items.reverse()
		items = items.slice(0, per)
		var tot: float = 0.0
		for it2 in items:
			tot += float(it2[0])
		for k in per:
			if k < items.size():
				bones[i * per + k] = bind_of[items[k][1]]
				w[i * per + k] = float(items[k][0]) / tot
			else:
				w[i * per + k] = 0.0


func _other_arm(side: String) -> Array:
	var o: String = "Right" if side == "Left" else "Left"
	return [_skel.find_bone(o + "Arm"), _skel.find_bone(o + "ForeArm"), _skel.find_bone(o + "Hand")]


static func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var d: Vector3 = b - a
	return p.distance_to(a + d * clampf((p - a).dot(d) / d.length_squared(), 0.0, 1.0))


## Where each palm really is: his hand vertices in the hand bone's own frame (bind pose). The palm's centre is their mean along the
## hand; the palm's skin is the furthest of them along the palm normal (the Tripo hands are mitts ~8 cm thick at his scale, so a
## guessed 2.5 cm put them half into the bar).
func _calibrate_hands() -> void:
	for side in ["L", "R"]:
		var pts: PackedVector3Array = Ep2SpatialFit.bone_local_points(folk, ("Left" if side == "L" else "Right") + "Hand", 0.5)
		if pts.size() < 8:
			continue
		_hand_pts[side] = pts
		_hand_recs[side] = Ep2SpatialFit.skin_records(folk, ("Left" if side == "L" else "Right") + "Hand", 0.5)
		var n: Vector3 = _n_local[side]
		var along: float = 0.0
		var out: float = -INF
		var low: float = -INF
		for p in pts:
			along += p.y
		along /= float(pts.size())
		for p in pts:
			low = maxf(low, p.dot(n))
			if absf(p.y - along) < 0.6 * absf(along):        # the palm's band, not the fingertips or the wrist
				out = maxf(out, p.dot(n))
		if out > -INF:
			palm_along[side] = along * _unit
			palm_skin[side] = out * _unit
			hand_low[side] = low * _unit                     # a hand laid on the bar rests on this (his fingers curl under the palm)


## The palm normal and thumb of each hand at rest, in the hand bone's frame: arms hang, palms face the thighs, thumbs point forward.
func _rest_frames() -> void:
	var to_s: Transform3D = _rel.affine_inverse()
	var fwd: Vector3 = (to_s.basis * Vector3(0, 0, 1)).normalized()
	for side in ["L", "R"]:
		var h: int = _idx[("Left" if side == "L" else "Right") + "Hand"]
		var g: Transform3D = _skel.get_bone_global_rest(h)
		var dir: Vector3 = (g.basis * Vector3.UP).normalized()
		var spine: Vector3 = _skel.get_bone_global_rest(_idx["Spine"]).origin
		var inward: Vector3 = spine - g.origin
		inward = (inward - dir * inward.dot(dir))
		inward = (inward - fwd * inward.dot(fwd)).normalized()
		var thumb: Vector3 = (fwd - dir * fwd.dot(dir)).normalized()
		_n_local[side] = (g.basis.inverse() * inward).normalized()
		_thumb_local[side] = (g.basis.inverse() * thumb).normalized()


## Actor-local frame: he faces +Z, up +Y, his right is -X.
const FWD := Vector3(0, 0, 1)
const UP := Vector3(0, 1, 0)
const RIGHT := Vector3(-1, 0, 0)


## Keys of each clip: [seconds, {"tilt": degrees of forward lean, "L"/"R": [palm point, hand direction, palm normal] (actor-local)}].
## An arm with no target hangs as at rest.
func _keys(clip: String) -> Array:
	var near: float = bar_near
	var top: float = bar_top
	var on_l: float = top + float(hand_low["L"])               # the palm's centre when that hand lies on the bar
	var on_bar: float = top + float(hand_low["R"])
	var bar := {"y": top}                                       # the hand's lowest skin rests on the bar top
	var flat_l := [Vector3(0.21, on_l, near + 0.09), FWD, -UP, bar]
	match clip:
		"Wipe":
			var out: Array = []
			var n: int = 12
			var loop: float = 3.2
			for i in n + 1:
				var a: float = TAU * float(i) / float(n)
				var c := Vector3(-0.12 + 0.07 * cos(a), on_bar, near + 0.13 + 0.05 * sin(a))
				out.append([loop * float(i) / float(n), {"tilt": 10.0 + 1.5 * sin(a), "R": [c, (FWD - RIGHT * 0.25).normalized(), -UP, bar], "L": flat_l}])
			return out
		"Lean":
			var out2: Array = []
			for i in 5:
				var k: float = sin(TAU * float(i) / 4.0)
				out2.append([float(i), {"tilt": 13.0 + 1.5 * k, "R": [Vector3(-0.21, on_bar, near + 0.09), FWD, -UP, bar], "L": flat_l}])
			return out2
		"Pour":
			var s: Vector3 = _spot_local()
			var hold_l: Array = _rim_hold(s)                                                       # left palm on the glass's rim
			var grip: Vector3 = hold_l[0]
			var low: Vector3 = Vector3(0.24, top - 0.06, near - 0.16)                              # under the bar top, behind its back edge
			var rising: Vector3 = Vector3(0.23, grip.y - 0.04, near - 0.16)                        # ...straight up behind the edge
			var lifted: Vector3 = Vector3(grip.x + 0.02, grip.y + 0.09, near - 0.1)                # ...clear of it, then over
			var bottle_low := [Vector3(-0.2, top - 0.1, near - 0.21), (FWD - UP * 0.6).normalized(), -RIGHT]   # under the bar top, behind its edge
			var bottle_up := [Vector3(-0.15, top + 0.2, near - 0.12), FWD, -RIGHT]               # lifted straight up, clear before it crosses the edge
			var bottle_mid := [Vector3(-0.18, top + 0.1, near - 0.2), (FWD - UP * 0.6).normalized(), -RIGHT]  # ...rising, fingers still down
			var over: Vector3 = s + RIGHT * 0.13 + UP * 0.2                                    # the bottle's hand, up and to the right
			var upright := [over, FWD, -RIGHT]
			var tipped := [over + UP * 0.02, FWD, (-RIGHT * 0.25 - UP).normalized()]             # palm turned down: the neck tips over the glass
			# the left hand lets go of the rim while he pours (the bottle needs the glass's mouth) and rests on the bar beside it
			var aside := [Vector3(s.x + 0.16, top + float(hand_low["L"]), s.z - 0.02), FWD, -UP, bar]
			# from the bar (Lean / Wipe blend into this): hands up off it, back over its edge, then down behind it - never through it
			var off_l := [Vector3(0.21, top + float(hand_low["L"]) + 0.08, near + 0.09), FWD, -UP]
			var off_r := [Vector3(-0.21, top + float(hand_low["R"]) + 0.08, near + 0.09), FWD, -UP]
			var back_l := [Vector3(0.24, top + 0.12, near - 0.16), FWD, -UP]
			var back_r := [Vector3(-0.2, top + 0.12, near - 0.21), (FWD - UP * 0.6).normalized(), -RIGHT]
			return [[0.0, {"tilt": 10.0, "L": off_l, "R": off_r}],
				[0.14, {"tilt": 6.0, "L": back_l, "R": back_r}],
				[FETCH_T, {"tilt": 4.0, "L": [low, FWD, -UP], "R": bottle_low}],
				[0.45, {"tilt": 5.0, "L": [rising, FWD, -UP], "R": bottle_low}],
				[0.6, {"tilt": 6.0, "L": [lifted, FWD, -UP], "R": bottle_low}],
				[SET_T, {"tilt": 7.0, "L": hold_l, "R": bottle_low}],
				[0.93, {"tilt": 7.5, "L": aside, "R": bottle_mid}],
				[1.05, {"tilt": 8.0, "L": aside, "R": bottle_up}],
				[1.25, {"tilt": 8.0, "L": aside, "R": upright}],
				[1.5, {"tilt": 8.0, "L": aside, "R": tipped}],
				[2.1, {"tilt": 8.0, "L": aside, "R": tipped}],
				[2.35, {"tilt": 8.0, "L": aside, "R": upright}],
				[2.6, {"tilt": 7.0, "L": aside, "R": bottle_up}],
				[2.72, {"tilt": 6.5, "L": aside, "R": bottle_mid}],
				[2.85, {"tilt": 6.0, "L": hold_l, "R": bottle_low}],
				[POUR_LEN, {"tilt": 6.0, "L": hold_l, "R": bottle_low}]]
		"Slide":
			var s2: Vector3 = _spot_local()
			var h0: Array = _rim_hold(s2)
			var h1: Array = _rim_hold(s2 + FWD * SLIDE_PUSH)
			var g1: Vector3 = h1[0]
			var low_r: Array = [Vector3(-0.2, top - 0.1, near - 0.21), (FWD - UP * 0.6).normalized(), -RIGHT]   # waits behind the bar, fingers down
			return [[0.0, {"tilt": 6.0, "L": h0, "R": low_r}],
				[SLIDE_RELEASE, {"tilt": 12.0, "L": h1, "R": low_r}],
				[0.6, {"tilt": 11.0, "L": [g1 + UP * 0.06 - FWD * 0.04, FWD, -UP], "R": low_r}],
				[0.7, {"tilt": 11.5, "R": [Vector3(-0.2, top + 0.16, near - 0.19), (FWD - UP * 0.6).normalized(), -UP]}],  # the free hand straight up behind the edge
				[0.85, {"tilt": 12.0, "L": [(flat_l[0] as Vector3) + UP * 0.06, FWD, -UP], "R": [Vector3(-0.21, top + 0.2, near - 0.04), FWD, -UP]}],  # up over the edge
				[0.98, {"tilt": 12.5, "L": [(flat_l[0] as Vector3) + UP * 0.03, FWD, -UP], "R": [Vector3(-0.21, top + 0.12, near + 0.09), FWD, -UP]}],  # ...and down onto the bar
				[SLIDE_LEN, {"tilt": 13.0, "L": flat_l, "R": [Vector3(-0.21, on_bar, near + 0.09), FWD, -UP, bar]}]]
	return []


func _bake(clip: String, path: String) -> Animation:
	var keys: Array = _keys(clip)
	# an arm a key does not name holds where the key before put it (left out, it would drop to its hanging rest mid-move)
	var held: Dictionary = {}
	for k in keys:
		for side in ["L", "R"]:
			if (k[1] as Dictionary).has(side):
				held[side] = k[1][side]
			elif held.has(side):
				k[1][side] = held[side]
	var anim := Animation.new()
	anim.length = float(keys[-1][0])
	anim.loop_mode = Animation.LOOP_LINEAR if clip in ["Wipe", "Lean"] else Animation.LOOP_NONE
	var poses: Array = []
	for k in keys:
		poses.append(_solve(k[1]))
	for b in poses[0].keys():
		var t: int = anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(t, NodePath("%s:%s" % [path, _skel.get_bone_name(int(b))]))
		for i in keys.size():
			anim.rotation_track_insert_key(t, float(keys[i][0]), poses[i][b])
	return anim


## One pose: {bone: local rotation} for the spine and both arms.
func _solve(spec: Dictionary) -> Dictionary:
	var to_s: Transform3D = _rel.affine_inverse()
	var local_rot: Dictionary = {}
	for i in _skel.get_bone_count():
		local_rot[i] = _skel.get_bone_rest(i).basis.get_rotation_quaternion()
	var G: Callable = func(i: int) -> Transform3D: return _global(i, local_rot)
	var right_s: Vector3 = (to_s.basis * RIGHT).normalized()
	_turn(_idx["Spine"], local_rot, G, Basis(right_s, -deg_to_rad(float(spec.get("tilt", 0.0)))))
	for side in ["L", "R"]:
		if not spec.has(side):
			continue
		var tgt: Array = (spec[side] as Array).duplicate()
		var contact: Dictionary = tgt[3] if tgt.size() > 3 else {}
		for it in 4:
			_solve_arm(side, tgt, local_rot, G)
			if contact.is_empty() or not _hand_recs.has(side):
				break
			var gap: float = _contact_gap(side, contact, local_rot)
			if is_nan(gap) or absf(gap) < CONTACT_TOL:
				break
			tgt[0] = (tgt[0] as Vector3) - UP * gap
		var hx: Transform3D = _rel * _global(_idx[("Left" if side == "L" else "Right") + "Hand"], local_rot)
		_last_hand[side] = Transform3D(hx.basis.orthonormalized(), hx.origin)
	var rot: Dictionary = {}
	for n in ["Spine", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]:
		rot[_idx[n]] = local_rot[_idx[n]]
	return rot


## The height (m, actor-local) of the lowest skin of `side`'s hand above what it should rest on: over the whole hand for the bar,
## over the skin within `r` of the glass's axis for a rim. 0 = touching, + = above it, - = through it.
func _contact_gap(side: String, contact: Dictionary, local_rot: Dictionary) -> float:
	var poses: Dictionary = {}
	var low: float = INF
	var near_at: bool = contact.has("at")
	var at: Vector3 = contact.get("at", Vector3.ZERO)
	var r: float = float(contact.get("r", 0.0))
	for rec in (_hand_recs[side] as Array):
		var w := Vector3.ZERO
		var ws: float = 0.0
		for e in rec:
			var b: int = e[0]
			if not poses.has(b):
				poses[b] = _rel * _global(b, local_rot)
			w += ((poses[b] as Transform3D) * (e[2] as Vector3)) * float(e[1])
			ws += float(e[1])
		if ws <= 0.0:
			continue
		w /= ws
		if near_at and Vector2(w.x - at.x, w.z - at.z).length() > r:
			continue
		low = minf(low, w.y)
	return NAN if low == INF else low - float(contact["y"])


## One arm onto its target: [palm centre, hand direction, palm normal] (actor-local).
func _solve_arm(side: String, tgt: Array, local_rot: Dictionary, G: Callable) -> void:
	var to_s: Transform3D = _rel.affine_inverse()
	var nm: String = "Left" if side == "L" else "Right"
	var hand_dir: Vector3 = (to_s.basis * (tgt[1] as Vector3)).normalized()
	var palm: Vector3 = to_s * (tgt[0] as Vector3)
	var wrist: Vector3 = palm - hand_dir * (float(palm_along[side]) / _unit)
	var arm: int = _idx[nm + "Arm"]
	var fore: int = _idx[nm + "ForeArm"]
	var hand: int = _idx[nm + "Hand"]
	var sh: Vector3 = (G.call(arm) as Transform3D).origin
	var a: float = _skel.get_bone_rest(fore).origin.length()
	var b: float = _skel.get_bone_rest(hand).origin.length()
	var out: Vector3 = (to_s.basis * (RIGHT if side == "R" else -RIGHT)).normalized()
	var pole: Vector3 = sh + out * (0.35 / _unit) - (to_s.basis * UP).normalized() * (0.4 / _unit) - (to_s.basis * FWD).normalized() * (0.15 / _unit)
	var elbow: Vector3 = Ep2DrinkPose._two_bone(sh, wrist, a, b, pole)
	_aim(arm, local_rot, G, (elbow - sh).normalized())
	_aim(fore, local_rot, G, (wrist - elbow).normalized())
	_aim(hand, local_rot, G, hand_dir)
	# turn the hand about its own axis until the palm faces the wanted way
	var g: Transform3D = G.call(hand)
	var want_n: Vector3 = (to_s.basis * (tgt[2] as Vector3)).normalized()
	var axis: Vector3 = (g.basis * Vector3.UP).normalized()
	var now_n: Vector3 = (g.basis * (_n_local[side] as Vector3)).normalized()
	now_n = (now_n - axis * now_n.dot(axis)).normalized()
	want_n = (want_n - axis * want_n.dot(axis)).normalized()
	if now_n.length() > 0.5 and want_n.length() > 0.5:
		var ang: float = now_n.signed_angle_to(want_n, axis)
		_turn(hand, local_rot, G, Basis(axis, ang))


func _global(i: int, local_rot: Dictionary) -> Transform3D:
	var chain: Array = []
	var b: int = i
	while b >= 0:
		chain.push_front(b)
		b = _skel.get_bone_parent(b)
	var t := Transform3D()
	for c in chain:
		var r: Transform3D = _skel.get_bone_rest(c)
		t = t * Transform3D(Basis(local_rot[c] as Quaternion).scaled(r.basis.get_scale()), r.origin)
	return t


## Aim bone `i`'s own axis (+Y: rest offset of its child, or +Y for a hand) along `dir` (skeleton space), shortest arc.
func _aim(i: int, local_rot: Dictionary, G: Callable, dir: Vector3) -> void:
	var g: Transform3D = G.call(i)
	var now: Vector3 = (g.basis * Vector3.UP).normalized()
	var q := Quaternion(now, dir.normalized()) if now.dot(dir) > -0.999 else Quaternion(g.basis.x.normalized(), PI)
	_turn(i, local_rot, G, Basis(q))


## Turn bone `i` by `by` (a skeleton-space rotation) about its head.
func _turn(i: int, local_rot: Dictionary, G: Callable, by: Basis) -> void:
	var g: Transform3D = G.call(i)
	var new_global: Basis = by * g.basis.orthonormalized()
	var parent: int = _skel.get_bone_parent(i)
	var pg: Basis = (G.call(parent) as Transform3D).basis.orthonormalized() if parent >= 0 else Basis()
	local_rot[i] = (pg.inverse() * new_global).orthonormalized().get_rotation_quaternion()
