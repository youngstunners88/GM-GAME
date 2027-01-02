class_name Ep2DockGunner
extends RefCounted
## One of the two gunsmiths with his own long gun: slung on his back on a leather strap, drawn into both hands, and slung again. There is
## one gun node, and it always hangs on either his back or his right hand. Clips are solved on his own rig: stand, kneel, duck to load,
## stand ready, walk and turn with the gun across his chest.
const STANCE := preload("res://src/episode2/actors/ep2_rifle_stance.gd")
const GUNMAN := preload("res://src/episode2/actors/ep2_gunman_pose.gd")
const POSE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const TOMMY_MODEL := Ep2Extras.SHOWCASE_DIR + "golden_tommy.glb"
const TOMMY_SCALE := 0.86                    # its model is one unit long, muzzle toward -x
const TOMMY_BORE_Y := 0.245
const TOMMY_GRIP_X := 0.15
const TOMMY_MUZZLE_X := -0.499
const STAND := "FightStand"
const KNEEL := "FightKneel"
const DUCK := "FightDuck"
const READY := "FightReady"
const WALK := "FightWalk"
const TURN := "FightTurn"
const EASE := "FightEase"
const ARM_BONES := ["Shoulder", "Arm", "ForeArm", "Hand"]
const REACH_MAX_S := 1.7                     # his hand is on the gun by then
const SWING_S := 0.55                        # from his back round to the front, and back
const SETTLE_S := 0.45                       # the gun comes to rest in his hands, or on the strap
const BY_HIS_SIDE := Vector3(-0.56, 1.12, 0.12)      # his frame: where the hand passes, clear of his hip
const FLASH_S := 0.05

enum Gun { SLUNG, REACH, ROUND, HELD, AWAY, HANG }

var room = null
var who: String = ""                         # "rich" | "utah", the chamber's own keys
var folk: Ep2TownFolk = null
var gun: Node3D = null
var aim: Ep2TorsoAim = null
var state: int = Gun.SLUNG
var muzzle_z: float = 0.8
var bore_y: float = STANCE.UNDER_BORE
var shots: int = 0
var _sk: Skeleton3D = null
var rest: Ep2GunRest = null
var _sling: Transform3D                      # the gun on his back, in the back bone's frame
var _sling_right: Vector3 = Vector3.RIGHT    # his own right, in that frame
var _held: Transform3D                       # ...and in the hand bone's
var _from: Transform3D
var _t: float = 0.0
var _jolt_v: float = 0.0
var _flash: Node3D = null
var _flash_t: float = 0.0
var _smoke: CPUParticles3D = null
var _sound: AudioStreamPlayer3D = null
var _sounds: Array = []


## Arms `man` with `gun_id` (Ep2ArmoryState.WIN or TOMMY). `tilt` is the slung gun's lean from upright toward his left shoulder (rad),
## `at` the grip on his back in his own frame (metres). Null when his rig cannot hold it. Await it: a background build pauses inside.
static func arm(for_room: Node, man: Ep2TownFolk, key: String, gun_id: String, tilt: float, at: Vector3) -> Ep2DockGunner:
	var rig: Dictionary = GUNMAN.install(man, false, 0)
	if rig.is_empty() or not man.anim_player().has_animation("DockWalk"):
		return null
	var g := Ep2DockGunner.new()
	g.room = for_room
	g.who = key
	g.folk = man
	g._sk = rig["skel"]
	Ep2SpatialFit.sole_offset(g._sk)                          # his boots are measured while they are the lowest thing on him
	g._solve(rig)
	if Ep2Slice.due(): await Ep2Slice.next()
	g.gun = g._make_gun(gun_id)
	g.aim = Ep2TorsoAim.new()
	g.aim.name = "TorsoAim"
	g._sk.add_child(g.aim)
	for_room._stoop_of(man, key)                              # aim, stoop, arm reaches, gun: each works on what the one before made
	for side in ["Right", "Left"]:
		for_room._carry_ik(man, key + side, side)
	g._hang(rig, tilt, at)
	if Ep2Slice.due(): await Ep2Slice.next()
	g._strap(rig, tilt, at)
	g._make_fx(gun_id)
	g._pose_at(EASE, 0.0)
	man.play_clip("Idle")
	return g


# --- building him -------------------------------------------------------------------------------------------------------

func _solve(rig: Dictionary) -> void:
	var player: AnimationPlayer = folk.anim_player()
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(player)
	var idx: Dictionary = {}
	for n in GUNMAN.TRACKS:
		idx[n] = POSE._find(_sk, str(n))
	var relative: Basis = (rig["relative"] as Transform3D).basis
	var inv: Basis = relative.inverse()
	var fwd: Vector3 = (inv * Vector3.BACK).normalized()
	var up: Vector3 = (inv * Vector3.UP).normalized()
	up = (up - fwd * up.dot(fwd)).normalized()
	var ax: Array = [fwd, up, fwd.cross(up).normalized(), maxf(0.0001, folk.model.scale.y * relative.get_scale().y)]
	_ease_clip(player, lib)
	var wrist: Basis = STANCE._wrist(_sk, idx, ax)
	for row in [[STAND, "Stand"], [KNEEL, "Kneel"], [DUCK, "Duck"]]:
		STANCE._clip(player, lib, _sk, idx, ax, row[0], row[1], 0.0, wrist, {})
	var across: Dictionary = {}                                 # both arms holding the gun across his chest
	var port: Dictionary = _port(idx, ax, wrist)
	for side in ["Left", "Right"]:
		for part in ARM_BONES:
			var b: int = POSE._find(_sk, side + part)
			if b >= 0 and port.has(b):
				across[b] = port[b]
	var ready: Array = []
	for breath in [0.0, 1.0, 0.0]:
		var p: Dictionary = STANCE._pose(_sk, idx, ax, "Stand", 0.0, breath, wrist)
		for b in across:
			p["rot"][b] = across[b]
		ready.append(p)
	POSE._key(player, _sk, ready, [0.0, 1.3, 2.6], 2.6, READY, true)
	for row in [[WALK, "DockWalk"], [TURN, "StepTurn"]]:
		var legs: Animation = (player.get_animation(row[1]) as Animation).duplicate(true)
		for t in legs.get_track_count():
			if legs.track_get_type(t) != Animation.TYPE_ROTATION_3D:
				continue
			var b: int = _sk.find_bone(legs.track_get_path(t).get_concatenated_subnames())
			if across.has(b):
				for k in legs.track_get_key_count(t):
					legs.track_set_key_value(t, k, across[b])
		Ep2TownFolk.put_clip(lib, row[0], legs)
	for clip in [STAND, KNEEL, DUCK, READY]:
		if not String(clip).to_lower() in folk.floor_true_clips:
			folk.floor_true_clips.append(String(clip).to_lower())


## Standing with the gun across his chest, muzzle up to his left: the butt by his right ribs, both hands where they hold it to fire.
func _port(idx: Dictionary, ax: Array, wrist: Basis) -> Dictionary:
	var stand: Dictionary = STANCE._pose(_sk, idx, ax, "Stand", 0.0, 0.0, wrist)
	var rot: Dictionary = POSE._rest_rotations(_sk)
	for b in stand["rot"]:
		rot[b] = stand["rot"][b]
	var hips: int = idx["Hips"]
	var G: Callable = func(i: int) -> Transform3D: return POSE._global(_sk, i, rot, stand["hips_pos"], hips)
	var fwd: Vector3 = ax[0]
	var up: Vector3 = ax[1]
	var right: Vector3 = ax[2]
	var unit: float = ax[3]
	var dir: Vector3 = (fwd * 0.50 + up * 0.72 - right * 0.48).normalized()
	var top: Vector3 = (fwd * 0.72 - up * 0.60 + right * 0.02)
	top = (top - dir * top.dot(dir)).normalized()
	var shoulder: Vector3 = (G.call(idx["RightArm"]) as Transform3D).origin
	var butt: Vector3 = shoulder + (fwd * 0.10 - up * 0.36 + right * 0.02) / unit
	var grip: Vector3 = butt + dir * (STANCE.GRIP_BACK / unit)
	var fore: Vector3 = butt + (dir * (STANCE.FORE_GRIP - 0.05) - top * 0.035 + right * 0.03) / unit
	POSE._reach_arm(_sk, idx, rot, G, "Right", grip, shoulder - up * (0.45 / unit) + right * (0.35 / unit) - fwd * (0.1 / unit), dir)
	STANCE._set_global(_sk, idx["RightHand"], rot, G, Basis(top.cross(dir).normalized(), top, dir).orthonormalized() * wrist)
	var left: Vector3 = (G.call(idx["LeftArm"]) as Transform3D).origin
	POSE._reach_arm(_sk, idx, rot, G, "Left", fore, left - up * (0.5 / unit) - right * (0.25 / unit), (dir * 0.97 + right * 0.20 - top * 0.10).normalized())
	return rot


## His idle leaves the collarbones and wrists unkeyed. This copy of it puts them back at rest, and he goes through it on the way from his
## fight to his idle.
func _ease_clip(player: AnimationPlayer, lib: AnimationLibrary) -> void:
	var own: Animation = (player.get_animation("Idle") as Animation).duplicate(true)
	var base: String = str(own.track_get_path(0).get_concatenated_names())
	for side in ["Left", "Right"]:
		for part in ["Shoulder", "Hand"]:
			var b: int = POSE._find(_sk, side + part)
			var path := NodePath("%s:%s" % [base, _sk.get_bone_name(b)])
			if b >= 0 and own.find_track(path, Animation.TYPE_ROTATION_3D) < 0:
				var t: int = own.add_track(Animation.TYPE_ROTATION_3D)
				own.track_set_path(t, path)
				own.rotation_track_insert_key(t, 0.0, _sk.get_bone_rest(b).basis.get_rotation_quaternion())
	Ep2TownFolk.put_clip(lib, EASE, own)


## The gun as a node with the grip at its origin and the barrel along +z, its sights up.
func _make_gun(id: String) -> Node3D:
	if id == Ep2ArmoryState.WIN:
		var win: Node3D = Ep2HammerLoadout.long_gun_in_hand(id)
		win.name = "RichWinchester"
		muzzle_z = float(win.get_meta("muzzle"))
		return win
	var root := Node3D.new()
	root.name = "UtahThompson"
	bore_y = 0.095
	muzzle_z = (TOMMY_GRIP_X - TOMMY_MUZZLE_X) * TOMMY_SCALE
	if Ep2Extras.has(TOMMY_MODEL):
		var g: Node3D = (load(TOMMY_MODEL) as PackedScene).instantiate() as Node3D
		g.transform = Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * TOMMY_SCALE),
			Vector3(0.0, bore_y - TOMMY_BORE_Y * TOMMY_SCALE, TOMMY_GRIP_X * TOMMY_SCALE))
		root.add_child(g)
	return root


func _pose_at(clip: String, time: float) -> void:
	var player: AnimationPlayer = folk.anim_player()
	player.play(clip, 0.0)
	player.seek(time, true)
	player.advance(0.0)


func _hang(rig: Dictionary, tilt: float, at: Vector3) -> void:
	var to_folk: Transform3D = folk.model.transform * (rig["relative"] as Transform3D)
	_pose_at(STAND, 0.0)
	var hand: Transform3D = to_folk * _sk.get_bone_global_pose(int(rig["hand"]))
	_held = hand.affine_inverse() * Transform3D(Basis.IDENTITY, hand.origin)
	_pose_at(EASE, 0.3)
	var chest: int = POSE._find(_sk, "Spine2")
	var back: Transform3D = to_folk * _sk.get_bone_global_pose(chest)
	_sling = back.affine_inverse() * Transform3D(_sling_basis(tilt), at)
	_sling_right = (back.basis.inverse() * Vector3.LEFT).normalized()
	rest = Ep2GunRest.new()
	rest.name = "GunRest"
	rest.hand = int(rig["hand"])
	rest.back = chest
	rest.seat = _sling
	_sk.add_child(rest)
	rest.gun = gun
	rest.add_child(gun)


## On his back: muzzle up to his left shoulder, grip by his right hip, one flat side to the coat.
static func _sling_basis(tilt: float) -> Basis:
	var dir := Vector3(sin(tilt), cos(tilt), 0.0)
	return Basis(Vector3.BACK, dir.cross(Vector3.BACK), dir)


## The sling: a leather band fitted round his own chest, over the left shoulder and under the right arm.
func _strap(rig: Dictionary, tilt: float, at: Vector3) -> void:
	const HALF_WIDE := 0.021
	const PROUD := 0.011
	var to_folk: Transform3D = folk.model.transform * (rig["relative"] as Transform3D)
	var dir := Vector3(sin(tilt + 0.35), cos(tilt + 0.35), 0.0)
	var normal: Vector3 = dir.cross(Vector3.BACK)
	var middle := Vector3(0.0, at.y + 0.22, 0.0)
	var flat := PackedVector2Array()
	for part in ["Spine", "Spine1", "Spine2", "LeftShoulder", "RightShoulder", "Hips"]:
		var b: int = POSE._find(_sk, part)
		if b < 0:
			continue
		var bind: Transform3D = to_folk * _sk.get_bone_global_rest(b)
		for p in Ep2SpatialFit.bone_local_points(folk.model, _sk.get_bone_name(b), 0.3):
			var q: Vector3 = bind * p - middle
			if absf(q.dot(normal)) < 0.035:
				flat.append(Vector2(q.dot(dir), q.z))
	var hull: PackedVector2Array = Geometry2D.convex_hull(flat)
	if hull.size() < 4:
		return
	var loop: Array = Geometry2D.offset_polygon(hull, PROUD, Geometry2D.JOIN_ROUND)
	if loop.is_empty():
		return
	var ring: PackedVector2Array = loop[0]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along: float = 0.0
	for i in ring.size():
		var a: Vector2 = ring[i]
		var b: Vector2 = ring[(i + 1) % ring.size()]
		var out2 := Vector2(b.y - a.y, a.x - b.x).normalized()
		if out2.dot((a + b) * 0.5) < 0.0:
			out2 = -out2
		var pa: Vector3 = middle + dir * a.x + Vector3(0, 0, a.y)
		var pb: Vector3 = middle + dir * b.x + Vector3(0, 0, b.y)
		var n: Vector3 = dir * out2.x + Vector3(0, 0, out2.y)
		var step: float = a.distance_to(b)
		var corners: Array = [[pa - normal * HALF_WIDE, Vector2(along, 0)], [pb - normal * HALF_WIDE, Vector2(along + step, 0)],
			[pb + normal * HALF_WIDE, Vector2(along + step, HALF_WIDE * 2.0)], [pa + normal * HALF_WIDE, Vector2(along, HALF_WIDE * 2.0)]]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_uv((corners[k][1] as Vector2) * 4.0)
			st.add_vertex(corners[k][0])
		along += step
	st.generate_tangents()
	var band := MeshInstance3D.new()
	band.name = "GunSling"
	band.mesh = st.commit()
	var leather: StandardMaterial3D = Ep2Pbr.make("leather_brown", Color(0.34, 0.21, 0.12), 0.25, 0.0) if Ep2Pbr.available() else room._mat(Color(0.30, 0.18, 0.10))
	leather = leather.duplicate()
	leather.cull_mode = BaseMaterial3D.CULL_DISABLED
	band.material_override = leather
	rest.strap_seat = (to_folk * _sk.get_bone_global_rest(POSE._find(_sk, "Spine2"))).affine_inverse()
	rest.strap = band
	rest.add_child(band)


func _make_fx(id: String) -> void:
	_flash = Node3D.new()
	_flash.name = "MuzzleFlash"
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.albedo_color = Color(1.0, 0.72, 0.30)
	var tex := GradientTexture2D.new()
	tex.gradient = Gradient.new()
	tex.gradient.set_color(0, Color(1, 1, 1, 1))
	tex.gradient.set_color(1, Color(1, 1, 1, 0))
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 32
	tex.height = 32
	glow.albedo_texture = tex
	for row in [[0.34, 0.06], [0.20, 0.20]]:
		var q := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * float(row[0])
		q.mesh = quad
		q.material_override = glow
		q.position.z = row[1]
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flash.add_child(q)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.82, 0.5)
	light.light_energy = 0.3
	light.omni_range = 2.6
	_flash.add_child(light)
	gun.add_child(_flash)
	_flash.position = Vector3(0.0, bore_y, muzzle_z)
	_flash.visible = false
	_smoke = room._shot_puff(Color(0.84, 0.82, 0.78, 0.30), 1.0)
	(_smoke.mesh as QuadMesh).size = Vector2.ONE * 0.34         # a billboard is drawn at its quad's own size
	_smoke.name = "GunSmoke"
	_smoke.emitting = false
	_smoke.amount = 6
	_smoke.lifetime = 0.9
	_smoke.local_coords = false
	gun.add_child(_smoke)
	_smoke.position = _flash.position
	_sound = AudioStreamPlayer3D.new()
	_sound.name = "GunSound"
	_sound.bus = "SFX"
	_sound.unit_size = 18.0
	_sound.max_distance = 260.0
	_sound.volume_db = -3.0 if id == Ep2ArmoryState.WIN else -7.0
	_sound.max_polyphony = 4
	gun.add_child(_sound)
	for i in 3:
		var path: String = "res://src/assets/sounds/%s_%d.wav" % ["ep2_winchester_shot" if id == Ep2ArmoryState.WIN else "ep2_tommy_shot", i + 1]
		if ResourceLoader.exists(path):
			_sounds.append(load(path))


# --- the gun: his back or his hands -------------------------------------------------------------------------------------

func slung() -> bool:
	return state == Gun.SLUNG


func in_hands() -> bool:
	return state == Gun.HELD


func draw() -> void:
	if state == Gun.SLUNG:
		state = Gun.REACH
		_t = 0.0


func stow() -> void:
	if state == Gun.HELD:
		state = Gun.AWAY
		_t = 0.0
		folk.hold_clip(EASE)


func _give_to(hand: bool) -> void:
	rest.give(hand)
	_from = rest.seat
	_t = 0.0


func _reach(on: bool, at: Vector3, delta: float) -> float:
	var ik: Ep2ArmIK = room._carry_ik(folk, who + "Right", "Right")
	if ik == null:
		return 1.0 if on else 0.0
	ik.palm_local = room._palm_of(folk, who, "Right")
	room._ease_reach(ik, 1.0 if on else 0.0, delta)
	ik.influence = 1.0 if ik.reaching else 0.0
	ik.target_world = at
	ik.pole_out = 0.9
	ik.pole_down = 0.35
	return ik.reach_weight


## One frame, before his own step.
func step(delta: float) -> void:
	_t += delta
	var side: Vector3 = folk.to_global(BY_HIS_SIDE)
	var on_back: Vector3 = rest.world(rest.back_at * _sling).origin
	match state:
		Gun.SLUNG:
			rest.seat = _plumb()
		Gun.REACH:
			rest.seat = _plumb()
			if _reach(true, on_back, delta) > 0.985 or _t > REACH_MAX_S:
				_give_to(true)
				state = Gun.ROUND
				folk.hold_clip(READY)
		Gun.ROUND:
			var k: float = smoothstep(0.0, 1.0, clampf(_t / SWING_S, 0.0, 1.0))
			var w: float = _reach(_t < SWING_S * 0.5, on_back.lerp(side, k), delta)
			rest.seat = _from.interpolate_with(_held, smoothstep(0.0, 1.0, clampf(_t / (SWING_S + SETTLE_S), 0.0, 1.0)))
			if w <= 0.001 and _t >= SWING_S + SETTLE_S:
				rest.seat = _held
				state = Gun.HELD
		Gun.AWAY:
			var k: float = smoothstep(0.0, 1.0, clampf((_t - 0.5) / 0.9, 0.0, 1.0))
			if _reach(true, side.lerp(on_back, k), delta) > 0.985 and _t > 1.4:
				_give_to(false)
				state = Gun.HANG
		Gun.HANG:
			rest.seat = _from.interpolate_with(_plumb(), smoothstep(0.0, 1.0, clampf(_t / SETTLE_S, 0.0, 1.0)))
			if _reach(_t < SETTLE_S * 0.6, on_back, delta) <= 0.001 and _t >= SETTLE_S:
				state = Gun.SLUNG
				folk.hold_clip("Idle")
	var bend: Ep2LoadStoop = room._stoop_of(folk, who)
	if bend != null and state != Gun.SLUNG:
		bend.grip = move_toward(bend.grip, 1.0 if state in [Gun.ROUND, Gun.HELD, Gun.AWAY] else 0.0, delta * 4.0)
	for i in 4:                                               # in small steps: one long frame must not make the spring ring
		var h: float = minf(delta, 0.05) * 0.25
		_jolt_v += (-420.0 * aim.jolt - 34.0 * _jolt_v) * h
		aim.jolt += _jolt_v * h
	aim.forward = folk.global_basis.z
	if state != Gun.HELD:
		aim.pitch = move_toward(aim.pitch, 0.0, delta * 1.2)
		aim.yaw = move_toward(aim.yaw, 0.0, delta * 1.2)
	_flash_t -= delta
	_flash.visible = _flash_t > 0.0


## The gun hangs by its strap: as he bends forward it stays upright instead of swinging its butt out behind him.
func _plumb() -> Transform3D:
	var bend: Ep2LoadStoop = room._stoop_of(folk, who)
	var lean: float = bend.drop * Ep2LoadStoop.LEAN_PER_M if bend != null else 0.0
	return Transform3D(Basis(_sling_right, lean) * _sling.basis, _sling.origin) if lean > 0.001 else _sling


## At once back on the strap with his hands empty (a stand-down that took too long).
func stow_now() -> void:
	if state == Gun.SLUNG:
		return
	rest.in_hand = false
	rest.seat = _sling
	state = Gun.SLUNG
	aim.pitch = 0.0
	aim.yaw = 0.0
	var ik: Ep2ArmIK = room._carry_ik(folk, who + "Right", "Right")
	if ik != null:
		room._ease_reach(ik, 0.0, 99.0)
		ik.influence = 0.0
	var bend: Ep2LoadStoop = room._stoop_of(folk, who)
	if bend != null:
		bend.grip = 0.0
	folk.hold_clip("Idle")


# --- shooting -----------------------------------------------------------------------------------------------------------

func muzzle() -> Vector3:
	return gun.to_global(Vector3(0.0, bore_y, muzzle_z))


func bore() -> Vector3:
	return gun.global_basis.z.normalized()


## The flash, the report, the smoke and the push on his shoulder.
func fire(hard: float, smoke: bool) -> void:
	shots += 1
	_jolt_v += 26.0 * hard
	_flash.rotation.z = float(shots) * 1.9
	_flash.scale = Vector3.ONE * (0.85 + 0.3 * float(shots % 3) * 0.5)
	_flash_t = FLASH_S
	_flash.visible = true
	if smoke:
		_smoke.restart()
	if not _sounds.is_empty() and _sound.is_inside_tree():
		_sound.stream = _sounds[shots % _sounds.size()]
		_sound.play()
