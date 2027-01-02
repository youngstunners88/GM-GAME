class_name Ep2HorsePatch
extends Node3D
## Logan mends the shot horse with his own hands. He shows Lil Blunt a flat hand (hold it steady), then sees to each wound where it is, one
## side of the horse at a time, never with his back in front of the work: out of the satchel on his hip comes a cloth, he wipes the blood off and puts it away, out comes a linen pad
## with its roll, he presses it on the hole and winds the bandage round. The horse is healed the moment the last one is tied.
signal healed
signal finished

enum Phase { IDLE, WALK, WORK, BACK, TURN }
const SHOW_ANGLE := 1.25            # radians between the horse's nose and Lil Blunt once it has shown him its flank
const SHOW_OK := Vector2(0.95, 2.0) # inside this he sees the flank already and the horse stays as it stands
const TURN_RATE := 0.62             # rad/s, a horse stepping round
const NECK_BACK := 0.16             # he stands this far behind a wound on the neck
const NECK_TURN := 0.40             # radians he turns toward the nose there
const FLANK_ALONG := 0.34           # at the flank he stands this far along from the hole, on the side away from Lil Blunt
const STAND_OFF := 0.62             # his hips from the horse's middle line at the barrel
const NECK_OFF := 0.53              # and at the narrower neck
const FLANK_TURN := 0.70            # radians he turns toward that hole
const ANKLE := 0.124
const STAND_HIP := 0.94
const WALK_SPEED := 1.25
const WALK_MAX := 16.0              # seconds: something is in his way, he starts from where he got to
## Seconds of the whole work, and of the work on one hole.
const GREET := 1.4                  # the flat hand to Lil Blunt
const CARE := 7.1                   # one hole, from the satchel to the last pat
const PIVOT := 1.5                  # he steps across from the neck to the flank
const IN_BAG := 0.65                # his hand is in the satchel
const CLOTH_OUT := 0.95
const WASH_FROM := 1.6              # the cloth is on the blood
const WASH_TO := 3.0
const BACK_IN_BAG := 3.6            # the cloth goes away, the pad and its roll come out
const PAD_OUT := 3.9
const DRESS_ON := 4.6               # the pad is pressed on the hole
const BAND_TO := 6.3                # the bandage is all the way round and tied
const FLANK_FROM := GREET + CARE + PIVOT
const HEALED_AT := FLANK_FROM + BAND_TO
const WORK_SECONDS := FLANK_FROM + CARE + 1.0
const STAIN_LEFT := 0.30            # what washing leaves in the hair
const CLEAN_CLOTH := Color(.80, .74, .61)
const BLOODY_CLOTH := Color(.46, .05, .04)
## The open top of the satchel he wears on his left hip, on the resting model (x to his left, z ahead of him).
const SATCHEL := Vector3(0.27, 0.95, 0.12)
const BAG_HAND := "Left"
const STEADY_HAND := "Right"
## Where his other hand keeps the horse quiet [along, height, off the coat]: by side, and at the flank by the end he stands at.
const STEADY := {"neck_l": Vector3(0.36, 1.27, 0.0), "neck_r": Vector3(0.66, 1.72, 0.0), "flank_l_tail": Vector3(-0.50, 1.12, 0.0),
	"flank_r_tail": Vector3(-0.27, 1.36, 0.045), "flank_l_nose": Vector3(-0.34, 1.05, 0.0), "flank_r_nose": Vector3(0.38, 1.27, 0.0)}

## The places he sees to from where he stands now, and after them those on the horse's other side.
var _sites: Array = ["neck", "flank"]
var _rounds: Array = []
var _hail: float = 1.0               # 1 on his first round: the flat hand to Lil Blunt
var phase: int = Phase.IDLE
var _logan: Ep2TownFolk
var _horse: Node3D
var _model: Node3D
var _rig: Ep2ContactRig
var _wound: Ep2HorseWound
var _side: float = -1.0              # the flank he works on: -1 the horse's left, +1 its right
var _end: float = 1.0                # the end of the horse Lil Blunt watches from: +1 the head, -1 the tail
var _cloth: MeshInstance3D
var _pad: MeshInstance3D
var _roll: MeshInstance3D
var _bag := Vector3.ZERO             # the satchel's top in the space of his pelvis bone
var _t: float = 0.0
var _done: bool = false              # the last bandage is tied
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
	_wound = Ep2HorseWound.of(horse)
	if _wound == null: return false
	return true


## Shows what state the horse is in: open wounds, or the linen over the ones he mended. While he works it is his hands that change it.
func show_wounds(count: int, dressed: int = 0, spots: Array = []) -> void:
	if _wound != null and phase == Phase.IDLE: _wound.wear(count, dressed, spots)


func is_dressed() -> bool: return _wound != null and _wound.dressed > 0
func is_wound_open() -> bool: return _wound != null and _wound.wounds > 0
func get_wound() -> Ep2HorseWound: return _wound
## When his work on the place `i` of this round begins, when the last bandage of it is tied, and when his hands are off the horse.
func _from(i: int) -> float: return GREET + float(i) * (CARE + PIVOT)
func _tied_at() -> float: return _from(_sites.size() - 1) + BAND_TO
func _work_s() -> float: return _from(_sites.size() - 1) + CARE + 1.0
func _index() -> int:
	var i: int = 0
	while i + 1 < _sites.size() and _t >= _from(i + 1) - PIVOT: i += 1
	return i
## The place he is at (the first before he starts).
func site() -> String: return _sites[_index()] if phase == Phase.WORK else _sites[0]
func wound_point() -> Vector3: return _hole(site(), .02)
func is_working() -> bool: return phase != Phase.IDLE
## True from the moment his hands reach the horse until they leave it.
func hands_on() -> bool: return phase == Phase.WORK and _t > GREET + .4 and _t < _work_s() - .7


## Logan leaves his mark for the horse. `ground` gives the height under a point of the yard; `watcher` is where Lil Blunt stands.
func start(logan: Ep2TownFolk, home: Vector3, ground: Callable, watcher: Vector3 = Vector3.INF) -> void:
	_logan = logan
	_rig = Ep2ContactRig.of(logan)
	_bag = (_logan.model.transform * _rig._rel * _rig.skel.get_bone_global_rest(int(_rig._b["Hips"]))).affine_inverse() * SATCHEL
	_home = home
	_ground = ground
	_watcher = watcher
	_logan.use_height = true
	_hail = 1.0
	_plan(watcher)
	if _place.is_valid() and watcher != Vector3.INF and _needs_turn(watcher):
		phase = Phase.TURN
		_turn_v = 0.0
		return
	_go(watcher)


## One round for each side that was hit: the side Lil Blunt sees first, and along it from the head back.
func _plan(watcher: Vector3) -> void:
	var all: Array = _wound.sites()
	_rounds = [all]
	if _wound.side_of(all[0]) != 0.0:
		var seen: float = 1.0 if watcher != Vector3.INF and (_horse.transform.affine_inverse() * watcher).x < 0.0 else -1.0
		_rounds = [seen, -seen].map(func(side: float) -> Array: return all.filter(func(at: String) -> bool: return _wound.side_of(at) == side)) \
			.filter(func(list: Array) -> bool: return not list.is_empty())
		for list: Array in _rounds: list.sort_custom(func(a: String, b: String) -> bool: return _wound.hole_of(a).x > _wound.hole_of(b).x)
	_sites = _rounds.pop_front()


## True when he would look at its nose or its tail instead of the wound; picks the way round that keeps clear of Logan.
func _needs_turn(watcher: Vector3) -> bool:
	var to: Vector3 = watcher - _horse.position
	var bearing: float = atan2(to.x, to.z)
	var now: float = _horse.rotation.y
	var seen: float = absf(wrapf(bearing - now, -PI, PI))
	var side: float = _wound.side_of(_sites[0])                   # the wounded side, when only one was hit
	if seen > SHOW_OK.x and seen < SHOW_OK.y and (side == 0.0 or signf(wrapf(bearing - now, -PI, PI)) == -side): return false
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
		if (_wound.wounds == 1 and s < 0.0) if side == 0.0 else s == side: score += 3.0 if side == 0.0 else 20.0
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
		if seen.z < (Ep2HorseWound.HOLE["flank"].x if _wound.side_of(_sites[0]) == 0.0 else _wound.hole_of(_sites[-1]).x): _end = -1.0
	if _wound.side_of(_sites[0]) != 0.0: _side = _wound.side_of(_sites[0])
	_t = 0.0
	_done = false
	phase = Phase.WALK
	_stand = _stance(0.0)
	_logan.walk_path(_round_the_horse(_logan.position, _stand), WALK_SPEED)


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
			var yaw: float = _work_yaw(0.0)
			if face.length() > .01: _logan.face_yaw(yaw)
			if absf(wrapf(_logan.rotation.y - yaw, -PI, PI)) < .08 or _t > WALK_MAX + 1.0:
				phase = Phase.WORK
				_t = 0.0
				_by_hand(true, 0.0)
		Phase.WORK:
			_t += delta
			_by_hand(true, delta)
			_work(_t)
			if _t >= _work_s():
				_by_hand(false, 0.0)
				_put_props_away()
				if not _rounds.is_empty():                     # round the horse to what is on its other side
					_logan.position = _stand
					_logan.carry_sole_fix(0.0)
					_sites = _rounds.pop_front()
					_hail = 0.0
					_go(_watcher)
					return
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
	if phase == Phase.WORK:
		_by_hand(false, 0.0)
		if _wound.wounds > 0: _wound.reopen()
	_put_props_away()
	phase = Phase.IDLE


func _put_props_away() -> void:
	for prop in [_cloth, _pad, _roll]:
		if prop != null: prop.hide()


## How far a palm is from where it works now, metres (the gate reads it).
func palm_gap(side: String) -> float:
	return _knuckles(side).distance_to(_hole(site(), 0.0) if side == BAG_HAND else _steady(site(), 0.0))


## How far his hand is from the top of his satchel, metres (the gate reads it).
func bag_gap() -> float: return _knuckles(BAG_HAND).distance_to(_bag_top())
func props_out() -> Array: return [_cloth, _pad, _roll].filter(func(p: Node3D) -> bool: return p != null and p.visible)
func _knuckles(side: String) -> Vector3: return (_rig.at(side + "HandIndex1") + _rig.at(side + "HandPinky1")) * .5
func _bag_top() -> Vector3: return _rig._to * _rig.skel.get_bone_global_pose(int(_rig._b["Hips"])) * _bag


func _by_hand(on: bool, delta: float) -> void:
	var ap: AnimationPlayer = _logan.anim_player()
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if on else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	if on:
		_rig.skel.reset_bone_poses()
		ap.advance(delta)


func _work(t: float) -> void:
	var w: float = smoothstep(0.0, .5, t) * (1.0 - smoothstep(_work_s() - .5, _work_s(), t))
	var yaw: float = _work_yaw(_turned(t))
	var facing := Basis(Vector3.UP, yaw)
	_stand = _stance(_turned(t))
	var floor_y: float = _stand.y
	_logan.position = Vector3(_stand.x, floor_y, _stand.z)
	_logan.rotation = Vector3(0, yaw, 0)
	_logan.facing = yaw
	var k: float = _turned(t)                                     # which place he is at, a fraction on the way to the next
	var s: float = t - _from(_index())
	var at_site: String = site()
	var reach: float = _reach(s)
	var low: float = _mix(k, func(at: String) -> float: return clampf(0.98 - _wound.hole_of(at).y, 0.0, 0.5)) * .85 * w     # down to a wound on the leg
	var hips: Vector3 = Vector3(_stand.x, floor_y + STAND_HIP - .05 * w - low, _stand.z) - facing.z * (.05 * w + low * .35)
	_rig.begin()
	_rig.seat(hips, w)
	_rig.square(facing.x, w)
	_rig.lean(facing.x, lerpf(.10, _mix(k, func(at: String) -> float: return .20 if _wound.on_neck(at) else .32), reach) * w + low * .6)
	_rig.lean(Vector3.UP, -.35 * reach)                            # the shoulder of the working arm goes with it
	for side in ["Left", "Right"]: _step_foot(side, t, floor_y, w)
	var hole: Transform3D = _spot(at_site)
	var watcher: Vector3 = _logan.position + facing.z + Vector3.UP if _watcher == Vector3.INF else _watcher + Vector3.UP * 1.5
	var to_him: float = (_hail * (1.0 - smoothstep(GREET - .4, GREET, t)) + _last() * smoothstep(_work_s() - 1.3, _work_s() - .9, t)) * w
	var bag: Vector3 = _bag_top()
	_rig.look(hole.origin.lerp(bag, .6 * _in_bag(s)).lerp(watcher, to_him), .9 * w)
	_steady_hand(t, facing, k)
	_bag_hand(t, s, at_site, hole, hips, facing, watcher, reach)
	_show_props(s, hole.basis.z)
	_change_wound(s, at_site)
	if t >= _tied_at() and _rounds.is_empty() and not _done:
		_done = true
		_wound.heal()
		healed.emit()


## 1 while the other side of the horse needs nothing more.
func _last() -> float: return 1.0 if _rounds.is_empty() else 0.0
## 0 facing the first place, 1 the second, and so on.
func _turned(t: float) -> float:
	var k: float = 0.0
	for i in range(1, _sites.size()): k += smoothstep(_from(i) - PIVOT, _from(i), t)
	return k
## What `of` gives for the place at `k`, blended toward the next one.
func _mix(k: float, of: Callable) -> Variant:
	var i: int = clampi(int(k), 0, _sites.size() - 1)
	return lerp(of.call(_sites[i]), of.call(_sites[mini(i + 1, _sites.size() - 1)]), clampf(k - i, 0.0, 1.0))
## 0 his hand is at his side or in the satchel, 1 it is on the hole.
func _reach(s: float) -> float:
	return Ep2MotionTrack.at([[-9.0, 0.0], [CLOTH_OUT, 0.0], [WASH_FROM, 1.0], [WASH_TO, 1.0], [BACK_IN_BAG, 0.0], [PAD_OUT, 0.0], [DRESS_ON, 1.0], [BAND_TO + .3, 1.0], [CARE, 0.0], [99.0, 0.0]], s)
func _in_bag(s: float) -> float:
	return smoothstep(.1, IN_BAG, s) * (1.0 - smoothstep(CLOTH_OUT, WASH_FROM, s)) + smoothstep(WASH_TO, BACK_IN_BAG, s) * (1.0 - smoothstep(PAD_OUT, DRESS_ON, s))


## He turns from one hole to the other a boot at a time.
func _step_foot(side: String, t: float, floor_y: float, w: float) -> void:
	var s: float = 1.0 if side == "Left" else -1.0
	var late: float = PIVOT * .25 if s * _side < 0.0 else 0.0
	var k: float = 0.0
	var step: float = 0.0
	for i in range(1, _sites.size()):
		var gone: float = clampf((t - _from(i) + PIVOT - late) / PIVOT, 0.0, 1.0) * 2.0           # two short steps, each boot in turn
		var now: float = clampf((gone - floorf(gone)) * 2.0, 0.0, 1.0) if gone < 2.0 else 0.0
		k += (floorf(gone) + smoothstep(0.0, 1.0, now)) * .5
		if now > 0.0 and now < 1.0: step = now
	var turned := Basis(Vector3.UP, _work_yaw(k))
	var under: Vector3 = _stance(k)
	var at: Vector3 = Vector3(under.x, floor_y + ANKLE + .05 * sin(PI * step), under.z) + turned * Vector3(s * .13, 0, .07 * s)
	_rig.foot(side, at, turned.z + Vector3.UP * .2, turned * Vector3(s * .2, 0, 1), w)


## The other hand keeps the horse quiet: on it first, off it last, and a pat when the work is done.
func _steady_hand(t: float, facing: Basis, k: float) -> void:
	var on: float = smoothstep(.5, 1.2, t) * (1.0 - smoothstep(_work_s() - .8, _work_s() - .2, t))
	var out: Vector3 = (_mix(k, func(at: String) -> Vector3: return _spot(at).basis.z) as Vector3).normalized()
	var pat: float = maxf(0.0, sin((t - _work_s() + 1.3) * 11.0)) * smoothstep(_work_s() - 1.3, _work_s() - 1.2, t) * (1.0 - smoothstep(_work_s() - .9, _work_s() - .8, t))
	var at: Vector3 = (_mix(k, func(at_place: String) -> Vector3: return _steady(at_place, .022)) as Vector3) + out * (.16 * (1.0 - on) + .14 * sin(PI * fposmod(k, 1.0)) + .05 * pat)
	_palm(STEADY_HAND, at, facing.x * .35 + Vector3.UP * .75 + facing.z * .4, -out, on, .15, facing)


## The hand with the supplies: the flat hand to Lil Blunt, the satchel, the hole, the satchel, the hole again, and an open hand at the end.
func _bag_hand(t: float, s: float, at_site: String, hole: Transform3D, hips: Vector3, facing: Basis, watcher: Vector3, reach: float) -> void:
	var out: Vector3 = hole.basis.z
	var wash: float = smoothstep(WASH_FROM, WASH_FROM + .2, s) * (1.0 - smoothstep(WASH_TO - .2, WASH_TO, s))
	var wind: float = smoothstep(DRESS_ON + .2, DRESS_ON + .5, s) * (1.0 - smoothstep(BAND_TO - .3, BAND_TO, s))
	var press: float = maxf(0.0, sin((s - BAND_TO) * 10.0)) * smoothstep(BAND_TO, BAND_TO + .05, s) * (1.0 - smoothstep(BAND_TO + .28, BAND_TO + .31, s))
	var stroke: float = .5 - .5 * cos((s - WASH_FROM) * 6.0)       # down the runs and back up to the hole
	var off := Vector3(.05 * wash * sin(s * 1.9), -.13 * wash * stroke + .10 * wind * sin(s * 5.2), .022 + .05 * press)
	var work: Vector3 = hole * off
	# what he shows Lil Blunt: palm out at the start, palm up at the end, never further round than his arm goes
	var to: Vector3 = facing.inverse() * (watcher - hips)
	var turn: float = clampf(atan2(to.x, to.z), -.35, 1.5)
	var him: Vector3 = facing * Vector3(sin(turn), 0, cos(turn))
	var begin: float = _hail * smoothstep(.15, .6, t) * (1.0 - smoothstep(GREET - .2, GREET + .3, t))
	var end: float = smoothstep(CARE, CARE + .4, s) if at_site == _sites[-1] and _rounds.is_empty() else 0.0
	var rest: Vector3 = hips + facing * Vector3(.27, .05, .16)
	var show: Vector3 = hips + facing * Vector3(.16, 0, 0) + him * .34 + Vector3.UP * (lerpf(.34, .22, end) + .02 * sin(t * 5.0))
	var gesture: float = maxf(begin, end)
	var bag: Vector3 = _bag_top() + Vector3.UP * .05 * sin(PI * clampf((s - IN_BAG) / (CLOTH_OUT - IN_BAG), 0.0, 1.0))
	var start: Vector3 = rest.lerp(show, gesture)
	var from: Vector3 = start.lerp(bag, smoothstep(.1, IN_BAG, s) if s < DRESS_ON else 0.0)
	var at: Vector3 = from.lerp(work, reach) + out * .10 * sin(PI * reach)
	var in_bag: float = _in_bag(s)
	var fingers: Vector3 = (facing.x * -.25 + Vector3.UP * .6 + facing.z * .5).lerp(Vector3.DOWN + facing.z * .3, 1.0 - reach).normalized()
	var faces: Vector3 = (-out).lerp(-facing.x, 1.0 - reach)
	fingers = fingers.lerp(Vector3.UP * .9 + him * .3, begin).lerp(him + Vector3.UP * .15, end).normalized()
	faces = faces.lerp(him, begin).lerp(Vector3.UP, end)
	_palm(BAG_HAND, at, fingers, faces, smoothstep(.1, .6, t) * (1.0 - smoothstep(_work_s() - .4, _work_s(), t)),
		lerpf(lerpf(.35, .9, in_bag), .12, maxf(reach, gesture)), facing)


## What he holds: each thing comes up out of the satchel in his fist, and the cloth goes back down into it.
func _show_props(s: float, out: Vector3) -> void:
	if _cloth == null:
		_cloth = _make_prop("WashCloth", Vector3(.15, .11, .012))
		_pad = _make_prop("LinenPad", Vector3(.16, .13, .016))
		_roll = _make_prop("LinenRoll", Vector3.ZERO)
	var mid: float = (BACK_IN_BAG + PAD_OUT) * .5
	_cloth.visible = s > IN_BAG + .1 and s < mid
	_pad.visible = s >= mid and s < DRESS_ON
	_roll.visible = s >= mid and s < BAND_TO
	var hand: Vector3 = _knuckles(BAG_HAND)
	var drawn: float = smoothstep(IN_BAG + .1, CLOTH_OUT + .25, s) * (1.0 - smoothstep(BACK_IN_BAG - .25, mid, s)) if s < mid else smoothstep(mid, PAD_OUT + .25, s)
	var flat: Basis = Basis.looking_at(out, Vector3.UP)
	for prop in [_cloth, _pad]:
		prop.position = hand - out * .012
		prop.basis = flat.scaled(Vector3.ONE * lerpf(.35, 1.0, drawn))
	_roll.position = hand + out * .035
	_roll.basis = flat.scaled(Vector3.ONE * lerpf(1.0, .55, smoothstep(DRESS_ON, BAND_TO, s)))
	_cloth.material_override.albedo_color = CLEAN_CLOTH.lerp(BLOODY_CLOTH, smoothstep(WASH_FROM, WASH_TO - .3, s))


## The blood goes under the cloth on his side and under the bandage on the far side; each hole that bled gets its pad.
func _change_wound(s: float, at_site: String) -> void:
	if _wound.wounds <= 0 or s < 0.0: return
	var near: String = Ep2HorseWound.key_of(at_site, _side)
	var far: String = Ep2HorseWound.key_of(at_site, -_side)
	var tied: float = smoothstep(DRESS_ON + .2, BAND_TO, s)
	_wound.fade(lerpf(1.0, STAIN_LEFT, smoothstep(WASH_FROM + .2, WASH_TO, s)) if tied < 1.0 else 0.0, near)
	_wound.fade(1.0 - tied, far)
	if s < DRESS_ON: return
	if _wound.open_at(at_site, _side): _wound.pad(near)
	if tied > .5 and _wound.open_at(at_site, -_side): _wound.pad(far)
	_wound.bandage(tied, at_site)


func _palm(side: String, at: Vector3, fingers: Vector3, faces: Vector3, w: float, grip: float, facing: Basis) -> void:
	if w <= 0.0: return
	var pole: Vector3 = facing * Vector3(.7 if side == "Left" else -.7, -.8, -.2)
	var wrist: Vector3 = at - fingers.normalized() * .09
	for i in (3 if w >= 1.0 else 1):
		_rig.hand(side, wrist, pole, fingers, faces, w, grip)
		wrist += at - (_rig.at(side + "HandIndex1") + _rig.at(side + "HandPinky1")) * .5


## His heading at the horse: turned toward the neck (0) or the flank (1).
func _work_yaw(k: float) -> float:
	var into: Vector3 = _horse.basis * Vector3(_side, 0, 0)       # from his side in toward the horse
	var turn: float = _mix(k, func(at: String) -> float: return NECK_TURN if _wound.on_neck(at) else FLANK_TURN * _end)
	var aim: Vector3 = into.normalized() * cos(turn) + _horse.basis.z.normalized() * sin(turn)
	return atan2(aim.x, aim.z)


## Where he stands for the neck (0) or the flank (1), on the ground.
func _stance(k: float) -> Vector3:
	return _side_point(_mix(k, func(at: String) -> float: return _wound.hole_of(at).x - (NECK_BACK if _wound.on_neck(at) else _end * FLANK_ALONG)),
		_mix(k, func(at: String) -> float: return NECK_OFF if _wound.on_neck(at) else STAND_OFF))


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


func _spot(at_site: String) -> Transform3D:
	var hole: Vector2 = _wound.hole_of(at_site)
	return _wound.skin_at(hole.x, hole.y, _side)
func _hole(at_site: String, off: float) -> Vector3: return _spot(at_site) * Vector3(0, 0, off)
func _steady(at_site: String, off: float) -> Vector3:
	var at: Vector3
	if _wound.side_of(at_site) == 0.0 or _wound.on_neck(at_site):
		at = STEADY[Ep2HorseWound.key_of("neck" if _wound.on_neck(at_site) else "flank", _side) + ("" if _wound.on_neck(at_site) else ("_tail" if _end > 0.0 else "_nose"))]
	else:
		at = Vector3(clampf(_wound.hole_of(at_site).x - _end * .32, -.78, .34), clampf(_wound.hole_of(at_site).y + .1, 1.08, 1.26), 0.0)
	return _wound.skin_at(at.x, at.y, _side) * Vector3(0, 0, off + at.z)
func _coat_out() -> Vector3: return _spot(site()).basis.z


func _make_prop(label: String, size: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if size == Vector3.ZERO:
		var roll := CylinderMesh.new()
		roll.top_radius = .032
		roll.bottom_radius = .032
		roll.height = .09
		roll.radial_segments = 14
		mi.mesh = roll
	else:
		var box := BoxMesh.new()
		box.size = size
		mi.mesh = box
	mi.material_override = Ep2LoganSkiff._finish(CLEAN_CLOTH, .95)
	mi.name = label
	mi.hide()
	add_child(mi)
	return mi
