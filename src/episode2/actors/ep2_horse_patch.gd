class_name Ep2HorsePatch
extends Node3D
## Logan mends the shot horse with his own hands: he walks round to the flank Lil Blunt is standing at, calms it with one palm, washes the
## blood off with a cloth, works salve into the hole, lays a linen dressing on it and winds a bandage round the barrel.
signal finished

enum Phase { IDLE, WALK, WORK, BACK, TURN }
const SHOW_ANGLE := 1.25            # radians between the horse's nose and Lil Blunt once it has shown him its flank
const SHOW_OK := Vector2(0.95, 2.0) # inside this he sees the flank already and the horse stays as it stands
const TURN_RATE := 0.62             # rad/s, a horse stepping round
const WOUND_X := -0.18              # along its rest pose, nose at +x
const WOUND_Y := 1.20
const CALM_OFF := 0.30               # from the hole to his quiet hand, on the side he stands
const STAND_ALONG := 0.34           # he stands this far along from the hole, so his back is never in front of the work
const TURN_IN := 0.70               # radians he turns from the flank toward the hole
const BRIDLE := Vector3(1.10, 1.52, -.07)
const STAND_OFF := 0.62             # his hips from the horse's middle line
const ANKLE := 0.124
const STAND_HIP := 0.94
const WALK_SPEED := 1.25
const WALK_MAX := 16.0              # seconds: something is in his way, he starts from where he got to
const WASH_FROM := 1.7              # his cloth is on the blood
const WASH_TO := 4.6
const SALVE_FROM := 5.5             # his bare palm is on the hole
const SALVE_TO := 7.6
const DRESS_ON := 8.7               # the linen is under his palms
const BAND_TO := 11.4               # the bandage is all the way round
const WORK_SECONDS := 12.8
const STAIN_LEFT := 0.30            # what washing leaves in the hair
const CLEAN_CLOTH := Color(.80, .74, .61)
const BLOODY_CLOTH := Color(.46, .05, .04)

var phase: int = Phase.IDLE
var _logan: Ep2TownFolk
var _horse: Node3D
var _model: Node3D
var _frame: Ep2HorseFrame
var _rig: Ep2ContactRig
var _wound: Ep2HorseWound
var _side: float = -1.0              # the flank he works on: -1 the horse's left, +1 its right
var _end: float = 1.0                # the end of the horse Lil Blunt watches from: +1 the head, -1 the tail
var _dressings: Dictionary = {}
var _dressing: MeshInstance3D
var _cloth: MeshInstance3D
var _t: float = 0.0
var _home := Vector3.ZERO
var _stand := Vector3.ZERO
var _place: Callable                 # (position, yaw): puts the horse on the ground there
var _turn_to: float = 0.0
var _turn_v: float = 0.0
var _watcher := Vector3.INF
var _ground: Callable                # height under a point of the yard; without it no blood falls


## `horse` faces its own +Z and holds the rigged model as a child. False when the model has no such skeleton.
func bind(horse: Node3D) -> bool:
	name = "LoganHorsePatch"
	_horse = horse
	for child in horse.get_children():
		if child is Node3D and not child.find_children("*", "Skeleton3D", true, false).is_empty():
			_model = child
			break
	if _model == null: return false
	_frame = Ep2HorseFrame.of(_model)
	if _frame == null: return false
	_wound = Ep2HorseWound.of(horse)
	if _wound == null: return false
	var linen: Material = _linen()
	for side in [-1.0, 1.0]:
		_side = side
		_dressings[side] = _on_coat("LinenDressing", Vector2(.15, .115), .017, linen)
		_dressings[side].hide()
	_side = -1.0
	_dressing = _dressings[_side]
	return true


## Shows what state the horse is in: `count` open wounds, or none. While he works on it the blood goes under his hands.
func show_wounds(count: int) -> void:
	if _wound == null or phase != Phase.IDLE or (count == 0 and is_dressed()): return
	_wound.show_wounds(count)
	if count > 0:
		for side in _dressings: _dressings[side].hide()


func is_dressed() -> bool: return _dressing != null and _dressing.visible
func is_wound_open() -> bool: return _wound != null and _wound.wounds > 0 and not is_dressed()
func get_wound() -> Ep2HorseWound: return _wound
func wound_point() -> Vector3: return _coat(WOUND_X, WOUND_Y, .02)
func is_working() -> bool: return phase != Phase.IDLE
## True from the moment his hands reach the horse until they leave it.
func hands_on() -> bool: return phase == Phase.WORK and _t > WASH_FROM and _t < WORK_SECONDS - .7


## Logan leaves his mark for the horse. `ground` gives the height under a point of the yard; `watcher` is where Lil Blunt stands.
func start(logan: Ep2TownFolk, home: Vector3, ground: Callable, watcher: Vector3 = Vector3.INF) -> void:
	_logan = logan
	_rig = Ep2ContactRig.of(logan)
	_home = home
	_ground = ground
	_watcher = watcher
	_logan.use_height = true
	if _place.is_valid() and watcher != Vector3.INF and _needs_turn(watcher):
		phase = Phase.TURN
		_turn_v = 0.0
		return
	_go(watcher)


## True when he would look at its nose or its tail instead of the wound; picks the way round that keeps clear of Logan.
func _needs_turn(watcher: Vector3) -> bool:
	var to: Vector3 = watcher - _horse.position
	var bearing: float = atan2(to.x, to.z)
	var now: float = _horse.rotation.y
	var seen: float = absf(wrapf(bearing - now, -PI, PI))
	if seen > SHOW_OK.x and seen < SHOW_OK.y: return false
	var best: float = -INF
	for s in [-1.0, 1.0]:
		var goal: float = bearing + s * SHOW_ANGLE
		var way: float = wrapf(goal - now, -PI, PI)
		var clear: float = INF
		for k in 9:
			var ahead := Vector3(sin(now + way * k / 8.0), 0, cos(now + way * k / 8.0))
			var at: Vector3 = _logan.position - _horse.position
			at.y = 0.0
			clear = minf(clear, (at - ahead * clampf(at.dot(ahead), -1.15, 1.35)).length())
		var score: float = minf(clear, 0.9) * 10.0 - absf(way)
		if score > best:
			best = score
			_turn_to = now + way
	return true


func _go(watcher: Vector3) -> void:
	_side = -1.0
	_end = 1.0
	if watcher != Vector3.INF:
		var seen: Vector3 = _horse.transform.affine_inverse() * watcher
		if seen.x < 0.0: _side = 1.0
		if seen.z < WOUND_X: _end = -1.0
	_dressing = _dressings[_side]
	_t = 0.0
	phase = Phase.WALK
	_stand = _side_point(WOUND_X - _end * STAND_ALONG, STAND_OFF)
	_logan.walk_path(_round_the_horse(_logan.position, _stand), WALK_SPEED)


## Along the horse from the hole to his quiet hand.
func _calm() -> float: return -_end * CALM_OFF
## The hand nearer the hole does the work, the other keeps the horse quiet.
func work_hand() -> String: return "Right" if _side * _end > 0.0 else "Left"
func quiet_hand() -> String: return "Left" if work_hand() == "Right" else "Right"


func advance(delta: float) -> void:
	if _wound != null and phase != Phase.WORK and _ground.is_valid() and not is_dressed(): _wound.bleed(delta, _ground)
	match phase:
		Phase.TURN:
			var left: float = _turn_to - _horse.rotation.y
			_turn_v = move_toward(_turn_v, minf(TURN_RATE, absf(left) * 2.0 + .04), delta * 1.2)
			_place.call(_horse.position, _horse.rotation.y + clampf(left, -_turn_v * delta, _turn_v * delta))
			if absf(_turn_to - _horse.rotation.y) < .01: _go(_watcher)
		Phase.WALK:
			_t += delta
			if _logan.is_walking() and _t < WALK_MAX: return
			_logan.stop()
			var face: Vector3 = _horse.position - _stand
			var yaw: float = _flank_yaw()
			if face.length() > .01: _logan.face_yaw(yaw)
			if absf(wrapf(_logan.rotation.y - yaw, -PI, PI)) < .08 or _t > WALK_MAX + 1.0:
				phase = Phase.WORK
				_t = 0.0
				_by_hand(true, 0.0)
		Phase.WORK:
			_t += delta
			_by_hand(true, delta)
			_work(_t)
			if _t >= WORK_SECONDS:
				_by_hand(false, 0.0)
				if _cloth != null: _cloth.hide()
				phase = Phase.BACK
				_t = 0.0
				_logan.position = _stand
				_logan.carry_sole_fix(0.0)
				_logan.walk_path(_round_the_horse(_stand, _home), WALK_SPEED)
				finished.emit()
		Phase.BACK:
			_t += delta
			if not _logan.is_walking() or _t > WALK_MAX:
				_logan.stop()
				phase = Phase.IDLE


## Drops everything at once (the room is set up again): the engine has his clip back.
func cancel() -> void:
	if phase == Phase.WORK: _by_hand(false, 0.0)
	if _cloth != null: _cloth.hide()
	phase = Phase.IDLE


## Where the rein is tied, on the horse's cheek, in the yard.
func bridle_point() -> Vector3:
	return _horse.transform * (_frame.on("head") * BRIDLE)


## How far his working palm is from the coat, metres (the gate reads it).
func palm_gap(side: String) -> float:
	var knuckles: Vector3 = (_rig.at(side + "HandIndex1") + _rig.at(side + "HandPinky1")) * .5
	return knuckles.distance_to(_coat(WOUND_X if side == work_hand() else WOUND_X + _calm(), WOUND_Y if side == work_hand() else 1.27, 0.0))


func _by_hand(on: bool, delta: float) -> void:
	var ap: AnimationPlayer = _logan.anim_player()
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if on else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	if on:
		_rig.skel.reset_bone_poses()
		ap.advance(delta)


func _work(t: float) -> void:
	var w: float = smoothstep(0.0, .5, t) * (1.0 - smoothstep(WORK_SECONDS - .5, WORK_SECONDS, t))
	var yaw: float = _flank_yaw()
	var facing := Basis(Vector3.UP, yaw)
	var floor_y: float = float(_ground.call(_stand))
	_logan.position = Vector3(_stand.x, floor_y, _stand.z)
	_logan.rotation = Vector3(0, yaw, 0)
	_logan.facing = yaw
	var out: Vector3 = _coat_out()
	var m: float = 1.0 if work_hand() == "Right" else -1.0
	var hips: Vector3 = Vector3(_stand.x, floor_y + STAND_HIP - .05 * w, _stand.z) - facing.z * .05 * w
	var stoop: float = Ep2MotionTrack.at([[0.0, 0.0], [1.2, .20], [2.0, .30], [WASH_TO, .30], [5.0, .16], [SALVE_FROM, .30], [SALVE_TO, .30], [8.1, .16], [DRESS_ON, .30], [BAND_TO, .28], [WORK_SECONDS, 0.0], [20.0, 0.0]], t)
	_rig.begin()
	_rig.seat(hips, w)
	_rig.square(facing.x, w)
	_rig.lean(facing.x, stoop)
	for side in ["Left", "Right"]:
		var s: float = 1.0 if side == "Left" else -1.0
		var at: Vector3 = Vector3(_stand.x, floor_y + ANKLE, _stand.z) + facing * Vector3(s * .13, 0, .07 * s)
		_rig.foot(side, at, facing.z + Vector3.UP * .2, facing * Vector3(s * .2, 0, 1), w)
	var cut: Vector3 = _coat(WOUND_X, WOUND_Y, .022)
	_rig.look(cut, .9 * w)
	# the quiet hand: on its shoulder first, off last
	var quiet: float = smoothstep(.5, 1.2, t) * (1.0 - smoothstep(WORK_SECONDS - .8, WORK_SECONDS - .2, t))
	var breath: float = .02 * sin(t * 2.0)
	var calm: Vector3 = _coat(WOUND_X + _calm() + breath, 1.27, .022)
	var dress: float = smoothstep(8.2, DRESS_ON, t) * (1.0 - smoothstep(BAND_TO, BAND_TO + .5, t))
	calm = calm.lerp(_coat(WOUND_X + _calm() * .28, WOUND_Y + .03, .026), dress)
	# the working hand: pocket, washing strokes down the runs, pocket, salve, pocket, dressing, winding, pats
	var pocket: Vector3 = hips + facing * Vector3(-.21 * m, .02, .06)
	var reach: float = Ep2MotionTrack.at([[0.0, 0.0], [1.0, 0.0], [WASH_FROM, 1.0], [WASH_TO, 1.0], [5.0, 0.0], [5.1, 0.0], [SALVE_FROM, 1.0], [SALVE_TO, 1.0], [8.0, 0.0], [8.15, 0.0], [DRESS_ON, 1.0], [WORK_SECONDS - .8, 1.0], [WORK_SECONDS - .2, 0.0], [20.0, 0.0]], t)
	var rub: float = smoothstep(SALVE_FROM, SALVE_FROM + .3, t) * (1.0 - smoothstep(SALVE_TO - .3, SALVE_TO, t))
	var wash: float = smoothstep(WASH_FROM, WASH_FROM + .3, t) * (1.0 - smoothstep(WASH_TO - .3, WASH_TO, t))
	var wind: float = smoothstep(DRESS_ON + .3, DRESS_ON + .7, t) * (1.0 - smoothstep(BAND_TO - .4, BAND_TO, t))
	var pat: float = maxf(0.0, sin((t - BAND_TO) * 9.0)) * smoothstep(BAND_TO, BAND_TO + .05, t) * (1.0 - smoothstep(BAND_TO + .65, BAND_TO + .7, t))
	var stroke: float = .5 - .5 * cos((t - WASH_FROM) * 5.2)              # down the runs and back up to the hole
	var spot: Vector3 = _coat(WOUND_X + .045 * rub * cos(t * 6.5) + .05 * wash * sin(t * 1.9) - _calm() * .16 * dress,
		WOUND_Y + .035 * rub * sin(t * 6.5) - .15 * wash * stroke + .13 * wind * sin(t * 4.6), .022 + .07 * pat)
	var arc: Vector3 = out * .10 * sin(PI * clampf(reach, 0.0, 1.0))
	_palm(quiet_hand(), calm + out * .16 * (1.0 - quiet), (facing.x * -.35 * m + Vector3.UP * .75 + facing.z * .4), -out, quiet, .15, facing)
	_palm(work_hand(), pocket.lerp(spot, reach) + arc, (facing.x * .55 * m + Vector3.UP * .6 + facing.z * .4).lerp(Vector3.DOWN + facing.z * .4, 1.0 - reach), -out,
		smoothstep(.5, 1.0, t) * (1.0 - smoothstep(WORK_SECONDS - .4, WORK_SECONDS, t)), lerpf(.8, .12, reach), facing)
	if _cloth == null: _cloth = _make_cloth()
	var washing: bool = t > 1.0 and t < 5.0
	_cloth.visible = washing or (t > 8.1 and t < DRESS_ON)
	if _cloth.visible:
		_cloth.position = (_rig.at(work_hand() + "HandIndex1") + _rig.at(work_hand() + "HandPinky1")) * .5 - out * .012
		_cloth.basis = Basis.looking_at(out, Vector3.UP)
		_cloth.material_override.albedo_color = CLEAN_CLOTH.lerp(BLOODY_CLOTH, smoothstep(WASH_FROM, WASH_TO - .8, t) if washing else 0.0)
	var washed: float = lerpf(1.0, STAIN_LEFT, smoothstep(WASH_FROM + .2, WASH_TO, t))
	_wound.fade(washed, "neck")
	_wound.fade(washed, "flank_l" if _side < 0.0 else "flank_r")
	var wound_round: float = smoothstep(DRESS_ON + .2, BAND_TO, t)
	_wound.fade(lerpf(1.0, STAIN_LEFT, wound_round), "flank_r" if _side < 0.0 else "flank_l")
	if t >= DRESS_ON:
		_dressing.show()
		_wound.bandage(wound_round)
		if t >= BAND_TO: _wound.fade(0.0, "")


func _palm(side: String, at: Vector3, fingers: Vector3, faces: Vector3, w: float, grip: float, facing: Basis) -> void:
	if w <= 0.0: return
	var pole: Vector3 = facing * Vector3(.7 if side == "Left" else -.7, -.8, -.2)
	var wrist: Vector3 = at - fingers.normalized() * .09
	for i in (3 if w >= 1.0 else 1):
		_rig.hand(side, wrist, pole, fingers, faces, w, grip)
		wrist += at - (_rig.at(side + "HandIndex1") + _rig.at(side + "HandPinky1")) * .5


func _flank_yaw() -> float:
	var into: Vector3 = _horse.basis * Vector3(_side, 0, 0)       # from the wounded side in toward the horse
	var aim: Vector3 = into.normalized() * cos(TURN_IN) + _horse.basis.z.normalized() * _end * sin(TURN_IN)
	return atan2(aim.x, aim.z)


## A point beside the wounded flank: `x` along the horse, `off` metres out from its middle line.
func _side_point(x: float, off: float) -> Vector3:
	var p: Vector3 = _horse.position + _horse.basis * Vector3(-_side * off, 0, x)
	return Vector3(p.x, float(_ground.call(p)), p.z)


## Walks round the nose or the tail, whichever is nearer, never through the horse.
func _round_the_horse(from: Vector3, to: Vector3) -> Array:
	var into: Transform3D = _horse.transform.affine_inverse()
	var a: Vector3 = into * from
	var b: Vector3 = into * to
	var points: Array = []
	if Geometry2D.segment_intersects_segment(Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(0, -1.5), Vector2(0, 1.5)) != null or signf(a.x) != signf(b.x):
		var end: float = 1.95 if absf(a.z - 1.95) + absf(b.z - 1.95) <= absf(a.z + 2.0) + absf(b.z + 2.0) else -2.0
		var ends: Array = [[signf(a.x) * .9, end * .9], [0.0, end], [signf(b.x) * .9, end * .9]]
		for e in ends:
			var p: Vector3 = _horse.transform * Vector3(e[0], 0, e[1])
			points.append(Vector3(p.x, float(_ground.call(p)), p.z))
	points.append(Vector3(to.x, float(_ground.call(to)), to.z))
	return points


func _rest_to_yard() -> Transform3D: return _horse.transform * _frame.on("spine")
func _coat(x: float, y: float, off: float) -> Vector3: return _rest_to_yard() * (_frame.coat(_side, x, y) + _frame.out(_side, y) * off)
func _coat_out() -> Vector3: return (_rest_to_yard().basis * _frame.out(_side, WOUND_Y)).normalized()


## A piece laid on the coat round the cut, following its curve, `size` half-extents, `off` metres proud of the hair.
func _on_coat(label: String, size: Vector2, off: float, skin: Material) -> MeshInstance3D:
	var n := 8
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n + 1:
		for i in n + 1:
			var u: float = float(i) / n
			var v: float = float(j) / n
			var x: float = WOUND_X + (u * 2.0 - 1.0) * size.x
			var y: float = WOUND_Y + (1.0 - v * 2.0) * size.y
			st.set_uv(Vector2(u, v))
			st.set_normal(_frame.out(_side, y))
			st.add_vertex(_frame.coat(_side, x, y) + _frame.out(_side, y) * off)
	for j in n:
		for i in n:
			var a: int = j * (n + 1) + i
			for k in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]: st.add_index(k)
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = st.commit()
	mi.material_override = skin
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_frame.wear(mi, "spine")
	return mi


func _painted(size: int, paint: Callable) -> ImageTexture:
	var img := Image.create(size, size, true, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			img.set_pixel(x, y, paint.call(float(x) / size * 2.0 - 1.0, float(y) / size * 2.0 - 1.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _linen() -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 1.2
	var m := StandardMaterial3D.new()
	m.albedo_texture = _painted(56, func(x: float, y: float) -> Color:
		var weave: float = .95 + .05 * sin(x * 75.0) * sin(y * 75.0)
		var fold: float = 1.0 - .20 * maxf(0.0, noise.get_noise_2d(x * .6 + y * .5, (y - x * .25) * 4.5)) * 2.0
		var seep: float = (1.0 - smoothstep(.06, .30, Vector2(x, y).length() + .16 * noise.get_noise_2d(x * 2.0, y * 2.0))) * .6
		var tied: float = 1.0 - .35 * (1.0 - smoothstep(.0, .05, absf(absf(x) - .62) - .02))
		var c: Color = Color(.90, .76, .58) * weave * fold * tied
		c = c.lerp(Color(.42, .08, .05), seep)
		var edge: float = pow(pow(absf(x), 3.2) + pow(absf(y), 3.2), 1.0 / 3.2)
		c.a = 1.0 if edge < .90 + .08 * noise.get_noise_2d(x * 5.0, y * 5.0) else 0.0
		return c)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.roughness = .95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _make_cloth() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(.15, .11, .012)
	mi.mesh = box
	mi.material_override = Ep2LoganSkiff._finish(CLEAN_CLOTH, .95)
	mi.name = "FoldedLinen"
	add_child(mi)
	return mi
