extends Node3D
## The ore line: breaker (the rock the pick cleaned, under the sledge), loader (pieces to barrow), hauler (smokes until he must take it to
## the scale), weighmaster (poise and book), carrier (box to strong bin). Round them works a second team (stockpile_hands.gd).
## Also the live collision circles, the stop on a shot, and the Reserve's one inspect.

const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const MAN := preload("res://src/episode2/extras/stockpile/crew_man.gd")
const ORE := preload("res://src/episode2/extras/stockpile/stockpile_ore.gd")
const HANDS := preload("res://src/episode2/extras/stockpile/stockpile_hands.gd")
const VOICE := preload("res://src/episode2/extras/stockpile/yard_voice.gd")
const CALL := preload("res://src/episode2/extras/stockpile/yard_call.gd")
const WAY := preload("res://src/episode2/extras/stockpile/yard_way.gd")
const LOSS := preload("res://src/episode2/extras/stockpile/yard_loss.gd")
const FRIGHT := preload("res://src/episode2/extras/stockpile/yard_fright.gd")
const SHOTS := preload("res://src/episode2/extras/stockpile/yard_shots.gd")
const SWING := preload("res://src/episode2/extras/stockpile/yard_swing.gd")
const ROCK := preload("res://src/episode2/extras/stockpile/yard_rock.gd")
const SMOKE := preload("res://src/episode2/extras/stockpile/yard_smoke.gd")
const CREW_DIR := "res://src/episode2/extras/stockpile/crew/crew_%s.glb"
const PROSPECTOR := "res://src/episode2/extras/people/auction_guest_youth.glb"

const ASLEEP_AT := 260.0                 # m from Lil Blunt: nobody works out of sight
const FAR_AT := 90.0                     # m from Lil Blunt: past here the yard moves at FAR_STEP, unless he has the telescope on it
const FAR_STEP := 0.05
const RESERVE_REACH := 1.9
const RESERVE_LINE := "THE RESERVE. Stone and iron, sealed shut - what the town puts by is kept back here until it is needed."

## [id, body, height, local place (x, z), local yaw]
const CREW := [
	["breaker", CREW_DIR % "breaker", 1.86, Vector2(-5.95, 2.1), PI * 0.5],
	["loader", PROSPECTOR, 1.74, Vector2(-3.25, 3.85), -PI * 0.75],
	["hauler", CREW_DIR % "hauler", 1.78, Vector2(-4.0, 4.85), PI * 0.5],
	["weighmaster", CREW_DIR % "weighmaster", 1.74, Vector2(2.6, 1.42), 0.0],
	["carrier", CREW_DIR % "carrier", 1.83, Vector2(4.1, 2.95), -PI * 0.5],
]
const TRAY_STAND := Vector2(-2.95, 4.24)      # the loader's place beside the barrow
const CHUNK_SPOTS := [Vector2(-3.92, 3.40), Vector2(-4.02, 3.72), Vector2(-3.68, 3.22), Vector2(-4.16, 3.36)]
const BLOCK_TOP := 0.165
const BOULDER_R := 0.19
const LUG_MPS := 0.80                    # with the rock at his belt
const HEAP_PICK := Vector2(-6.75, 3.1)       # the rock being cleaned, at the foot of the heap
const PICK_REACH := 0.50                 # m the breaker stands from it to lift it
const ROLLS_FROM := Vector3(-0.38, 0.50, -0.52)      # where on the heap the next one starts, from there
const SWINGS := 5
const SLEDGE_FACE := Vector3(0.0, 0.93, 0.125)      # the middle of its striking face, in the tool's frame

## The barrow: out with the load, back a step, round and home.
const OUT_PATH := [Vector2(-4.0, 4.85), Vector2(-2.9, 4.85), Vector2(-1.75, 4.25), Vector2(-0.95, 3.2), Vector2(-0.35, 2.66), Vector2(0.26, 2.6)]
const HOME_PATH := [Vector2(-0.95, 2.72), Vector2(-0.95, 3.9), Vector2(-1.25, 5.3), Vector2(-2.2, 6.4), Vector2(-3.8, 6.85), Vector2(-5.5, 6.75), Vector2(-6.5, 6.0),
	Vector2(-6.1, 5.1), Vector2(-5.1, 4.85), Vector2(-4.0, 4.85)]
const LOADED_MPS := 1.02
const BALKS_FOR := 3.0                   # s he goes on smoking when the load is ready
const EMPTY_MPS := 1.40
const BACK_MPS := 0.55
const LEAD := 1.65
const WHEEL_R := 0.22
const BARROW_R := 0.5
const FIRM := 0.86                       # fingers closed round a handle
const CUPPED := 0.34                     # and round a rock
const HAND_AHEAD := 0.30                 # the grips ahead of his feet
const TRAY_SLOTS := [Vector3(-0.13, 0.31, -0.42), Vector3(0.13, 0.31, -0.47), Vector3(-0.13, 0.32, -0.70), Vector3(0.13, 0.32, -0.75)]
const BOX_SLOTS := [Vector3(-0.11, 0.18, -0.17), Vector3(0.11, 0.18, -0.13), Vector3(-0.11, 0.18, 0.13), Vector3(0.11, 0.19, 0.17)]

const GRIP_AT := Vector2(3.33, 2.6)      # the carrier's place at the scale
const WAIT_AT := Vector2(4.1, 2.95)
const BIN_AT := Vector2(4.6, -3.42)
const CARRY_OUT := [Vector2(3.95, 2.3), Vector2(4.5, 1.2), Vector2(4.6, -0.6), Vector2(4.6, -3.42)]
const CARRY_BACK := [Vector2(4.6, -0.6), Vector2(4.5, 1.2), Vector2(4.0, 2.4), Vector2(3.33, 2.6)]
const CARRY_MPS := 0.80
const STEP_MPS := 1.10                   # a man crossing to his next job
const BOX_HOME := Vector3(2.80, 0.13, 2.6)
const BEAM_AT := Vector3(-0.24, 1.21, -0.66)     # the beam's bearing, in the scale's frame
const POISE_FROM := 0.02                 # where the poise balances the bare plate, along the beam
const POISE_STEP := 0.058                # ...and how much further for the box, and for each piece
const BOX_WEIGHT := 2.0

const GRIT := Color(0.30, 0.20, 0.15, 0.50)   # what a shovel stirs out of a heap: the heap's own dirt, low and small
const DUST := Color(0.72, 0.60, 0.45, 0.55)
const SOUNDS := {
	"strike": ["res://src/episode2/extras/audio/river/rock_hit.wav", "res://src/episode2/extras/audio/town/miners_hammer_1.ogg", "res://src/episode2/extras/audio/town/miners_hammer_3.ogg"],
	"split": ["res://src/episode2/extras/audio/river/rock_break.wav"],
	"drop": ["res://src/episode2/extras/audio/town/body_thud.wav"],
	"tip": ["res://src/episode2/extras/audio/river/rock_break.wav"],
}
const SOUND_DB := {"strike": -9.0, "split": -9.0, "drop": -14.0, "tip": -13.0}


class Worker:
	var id: String = ""
	var folk: Node3D = null              # his crew_man
	var home: Vector3 = Vector3.ZERO
	var home_yaw: float = 0.0
	var state: String = "wait"
	var t: float = 0.0                   # seconds in this state
	var n: int = 0
	var leg: int = 0
	var circle: Array = []
	var alert_t: float = 0.0
	var danger: Vector3 = Vector3.ZERO
	var from: Vector3 = Vector3.ZERO     # where he picked the thing in his hands up
	var talk: RefCounted = null          # the yard_talk he is in


var workers: Array = []
var by_id: Dictionary = {}
var circles: Array = []                  # every live circle this node owns (all also in the town's props list)
var ore: Node3D = null
var hands: Node3D = null                 # the second team
var voice: RefCounted = null             # what they say out loud
var loss: RefCounted = null              # the men who have been shot, and what the yard does about it
var calls: RefCounted = null             # the shouts that pass the work on
var way: RefCounted = null               # Lil Blunt standing in it
var shots: RefCounted = null             # how they take gunfire
var _far_left: float = 0.0
var fright: RefCounted = null            # how the men beside a shot man take it
var barrow: Node3D = null
var box: Node3D = null
var beam: Node3D = null
var poise: Node3D = null
var sledge: Node3D = null
var boulder: Node3D = null
var next_boulder: Node3D = null
var rock: RefCounted = null              # that one, and the dirt on it
var smoke: RefCounted = null             # the hauler's
var lift: float = 0.0                    # the barrow's shafts off their legs (radians)
var barrow_circle: Array = []
var weighed: bool = false
var tilt: float = 0.0                    # the beam's angle now
var inspected: int = 0
var last_shout: String = ""
var _tilt_v: float = 0.0
var _beckoned: bool = false              # the carrier has waved this barrow in
var _poise_x: float = POISE_FROM
var _box_on: bool = true
var _wheel: Node3D = null
var _bin: Node3D = null
var _grips: Dictionary = {}
var _grip_mid := Vector3.ZERO
var _axle := Vector3.INF
var _spin: float = 0.0
var _ahead: float = HAND_AHEAD             # the grips ahead of his feet now
var _out := Curve3D.new()
var _back := Curve3D.new()
var _s: float = 0.0
var _swing: RefCounted = null            # the breaker's
var _sledge_rest := Transform3D.IDENTITY
var _sledge_held: float = 0.0
var _shake: float = 0.0
var _town: Node = null
var _prompt_shown: bool = false
var _shouted: Dictionary = {}
var _voice: Dictionary = {}
var _dust: CPUParticles3D = null
var _grit: CPUParticles3D
var _chips: CPUParticles3D = null
var _rng := RandomNumberGenerator.new()


## Build the crew into this node (already in the tree). `props` is the town's collision list; `town` the chamber (player position, HUD,
## player control) or null in a test. Returns how many men stand.
func build(props: Array, town: Node = null) -> int:
	Ep2Slice.hold()
	build_sliced(props, town)
	Ep2Slice.release()
	return workers.size()


func build_sliced(props: Array, town: Node = null) -> void:
	_town = town
	_rng.seed = 1222
	if not SITE.stockpile_drawn:
		return
	for row in CREW:
		if Ep2Slice.due(): await Ep2Slice.next()
		var m: Node3D = MAN.new()
		add_child(m)
		if not m.setup(str(row[0]), str(row[1]), float(row[2]), SITE.ground):
			m.queue_free()
			continue
		_light(m)
		var w := Worker.new()
		w.id = str(row[0])
		w.folk = m
		w.home = _w(row[3])
		w.home_yaw = SITE.YAW + float(row[4])
		m.stand_at(w.home, w.home_yaw)
		w.circle = m.circle
		m.step(0.0)
		props.append(w.circle)
		circles.append(w.circle)
		workers.append(w)
		by_id[w.id] = w
	if by_id.size() < CREW.size():
		return
	if Ep2Slice.due(): await Ep2Slice.next()
	ore = ORE.new()
	ore.name = "Ore"
	add_child(ore)
	ore.setup()
	if Ep2Slice.due(): await Ep2Slice.next()
	_build_gear(props)
	if Ep2Slice.due(): await Ep2Slice.next()
	_build_paths()
	if Ep2Slice.due(): await Ep2Slice.next()
	_measure_swing()
	if Ep2Slice.due(): await Ep2Slice.next()
	_build_fx()
	_place_barrow(true)
	_seed_ore()
	voice = VOICE.new()
	voice.setup(town)
	hands = HANDS.new()
	hands.name = "Hands"
	add_child(hands)
	await hands.build(props, self, town)
	circles.append_array(hands.circles)
	loss = LOSS.new()
	loss.setup(self, town)
	calls = CALL.new()
	calls.setup(voice, hands)
	way = WAY.new()
	way.setup(self, town)
	fright = FRIGHT.new()
	fright.setup(self, town)
	shots = SHOTS.new()
	shots.setup(self)


func _seed_ore() -> void:
	for i in ORE.PER_BOULDER:
		ore.seed_in(box, Transform3D(Basis(Vector3.UP, i * 1.9), BOX_SLOTS[i]), "box")
	for i in 2:
		ore.seed_in(barrow, Transform3D(Basis(Vector3.UP, i * 1.3), TRAY_SLOTS[i]), "barrow")
	_poise_x = _balance() - 0.09


## The line as it stands at the start of a shift: every man at his post, every tool in its place.
func start_shift() -> void:
	calls.clear()
	way.reset()
	fright.clear()
	shots.clear()
	for w: Worker in workers:
		w.state = "wait"
		w.t = 0.0
		w.n = 0
		w.leg = 0
		w.alert_t = 0.0
		w.talk = null
		w.remove_meta("yaw")
		w.circle = w.folk.circle
		for row in CREW:
			if row[0] == w.id:
				w.home = _w(row[3])
				w.home_yaw = SITE.YAW + float(row[4])
		_ready_man(w.folk)
		w.folk.stand_at(w.home, w.home_yaw)
	_measure_swing()
	_sledge_held = 0.0
	_shake = 0.0
	boulder.visible = false
	rock.clear()
	rock.roll_in(_heap_pick(), true)
	smoke.reset()
	box.global_transform = _box_home()
	_box_on = true
	weighed = false
	tilt = 0.0
	_tilt_v = 0.0
	lift = 0.0
	_s = 0.0
	_ahead = HAND_AHEAD
	_axle = Vector3.INF
	_place_barrow(true)
	ore.clear()
	_seed_ore()


## Nothing in his hands and nothing on his mind.
static func _ready_man(m) -> void:
	if m.down == "":
		m.release()
		m.speed = 0.0
		m.twist = 0.0
		m.look = 0.0
		m.nod = 0.0
		m.play("Observe", 1.0, 0.0)


## A round's line through the yard's men: the law's hit, or {} when it meets none of them within `far`.
func trace_round(eye: Vector3, dir: Vector3, far: float) -> Dictionary:
	return loss.trace(eye, dir, far) if loss != null else {}


## The man in `hit` takes the round. True when it kills him.
func take_round(hit: Dictionary, dir: Vector3) -> bool:
	return loss.take_round(hit, dir)


func _build_gear(props: Array) -> void:
	var kit: Node3D = (load(SITE.STOCKPILE) as PackedScene).instantiate() as Node3D
	var scale_n := Node3D.new()
	scale_n.name = "ScaleHead"
	add_child(scale_n)
	scale_n.transform = SITE.xform() * Transform3D(Basis.IDENTITY, SITE.SCALE)
	beam = SITE.take(kit, "ScaleBeam", scale_n)
	beam.position = BEAM_AT
	poise = SITE.take(kit, "ScalePoise", beam)
	box = SITE.take(kit, "GoldBox", self)
	box.global_transform = _box_home()
	sledge = SITE.take_moving(kit, "Sledge", self)
	boulder = SITE.take(kit, "Boulder", self)
	next_boulder = SITE.take(kit, "Boulder", self)
	boulder.visible = false
	rock = ROCK.new()
	rock.setup(next_boulder, ore.kit(), self, _heap_pick())
	rock.roll_in(_heap_pick(), true)
	kit.free()
	var yard: Node3D = (load(SITE.KIT) as PackedScene).instantiate() as Node3D
	barrow = SITE.take_moving(yard, "Wheelbarrow", self)
	yard.free()
	_wheel = barrow.find_child("Wheel", true, false) as Node3D
	var rubble: Node3D = barrow.find_child("Load", true, false) as Node3D
	if rubble != null:
		rubble.hide()
	var a: Node3D = barrow.find_child("Grip_L", true, false) as Node3D
	var b: Node3D = barrow.find_child("Grip_R", true, false) as Node3D
	_grip_mid = (a.position + b.position) * 0.5
	_grips = {"Left": a, "Right": b} if a.position.x > b.position.x else {"Left": b, "Right": a}      # his left is the barrow's +x
	smoke = SMOKE.new()
	smoke.setup(self)
	smoke.give((by_id["hauler"] as Worker).folk)
	barrow_circle = [Vector2.ZERO, BARROW_R]
	props.append(barrow_circle)
	circles.append(barrow_circle)


func _build_paths() -> void:
	for pair in [[_out, OUT_PATH], [_back, HOME_PATH]]:
		var c: Curve3D = pair[0]
		var pts: Array = pair[1]
		c.bake_interval = 0.05
		for i in pts.size():
			var tan: Vector3 = (_w(pts[mini(i + 1, pts.size() - 1)]) - _w(pts[maxi(i - 1, 0)])) / 6.0
			c.add_point(_w(pts[i]), -tan, tan)


## The sledge goes where the clip's own hands take it, its head turned to come down on its face. The blow lands on the boulder's crown,
## and he stands so that it lands there.
func _measure_swing() -> void:
	var w: Worker = by_id["breaker"]
	var m = w.folk
	_swing = SWING.new()
	_swing.measure(m, SLEDGE_FACE, BLOCK_TOP + BOULDER_R * 1.75)
	var face_at: Vector3 = _swing.at(_swing.hit) * SLEDGE_FACE
	var face := Basis(Vector3.UP, w.home_yaw)
	w.home = _w(Vector2(SITE.BLOCK.x, SITE.BLOCK.z)) - face * Vector3(face_at.x, 0.0, face_at.z)
	m.stand_at(w.home, w.home_yaw)
	var foot: Vector3 = w.home + face * Vector3(-0.38, 0.0, 0.24)
	var up: Vector3 = Vector3(0.0, 1.0, 0.0).rotated(face.x, 0.22)
	_sledge_rest = _upright(foot + up * 0.98, -up, face.x)              # it stands on its head beside him, the butt by his hand
	sledge.global_transform = _sledge_rest


## The sledge in his frame at fraction `k` of the swing: its mesh has the head along x, and the head swings along the tool's z.
func _sledge_at(k: float) -> Transform3D:
	return _swing.at(k) * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)


func _process(delta: float) -> void:
	_step_reserve()
	if ore == null or way == null:
		return
	var off: float = (_town.get("_player_pos") as Vector3).distance_to(SITE.FRONT) if _town != null and "_player_pos" in _town else 0.0
	if off > ASLEEP_AT:
		hands.tick_away(minf(delta, 0.25))
		loss.step(minf(delta, 0.25))
		voice.step()
		return
	_far_left = minf(_far_left + delta, 0.25)
	if off > FAR_AT and _far_left < FAR_STEP and not _telescope_up():
		return
	var left: float = _far_left
	_far_left = 0.0
	while left > 0.0:                                              # a slow frame is walked through in short steps
		var dt: float = minf(left, 0.05)
		tick(dt)
		left -= dt


func _telescope_up() -> bool:
	var vm: Variant = _town.get("_vm") if _town != null else null
	return is_instance_valid(vm) and vm.scope_k() > 0.0


func tick(delta: float) -> void:
	shots.step(delta)
	for w: Worker in workers:
		if w.folk.down != "":
			w.folk.step_down(delta, loss.watched())
			continue
		w.t += delta
		if w.alert_t > 0.0:
			_step_alert(w, delta)
		elif w.talk != null:
			w.t -= delta
			w.talk.act(w.folk, delta)
			if w.talk.over:
				w.talk = null
		else:
			call("_" + w.id, w, w.folk, delta)
		if calls != null:
			calls.touch(w.folk, w.alert_t <= 0.0 and w.talk == null, delta)
		w.folk.step(delta)
	_step_scale(delta)
	_step_barrow_rest(delta)
	_hold_things()
	rock.step(delta)
	smoke.give((by_id["hauler"] as Worker).folk)
	smoke.follow()
	ore.step(delta)
	if hands != null and hands.barrow != null:
		hands.tick(delta)
	if loss != null:
		loss.step(delta)
	if way != null:
		calls.step(delta)
		way.step(delta)
	voice.step()


## One man of the line tells another his turn has come.
func _pass_on(from: String, topic: String, sign_: String, to: String) -> void:
	if calls != null:
		var next: Node3D = (by_id[to] as Worker).folk
		calls.pass_on((by_id[from] as Worker).folk, topic, sign_, func() -> Vector3: return next.global_position)


func _go(w: Worker, state: String) -> void:
	w.state = state
	w.t = 0.0
	w.leg = 0


# ---------------------------------------------------------------- the breaker
func _breaker(w: Worker, m, delta: float) -> void:
	match w.state:
		"wait":                                                       # leaning on his sledge until the ground is clear for more
			m.turn_to(w.home_yaw, delta)
			m.play("Rest" if w.t > 3.0 else "Observe")
			m.reach("Left", _sledge_rest.origin, 0.0)
			m.reach("Right", _sledge_rest.origin, 1.0 if w.t > 0.4 else 0.0, 0.55, Vector3.ZERO, Vector3.DOWN)
			if w.t > 1.2 and ore.at_stage("floor").size() + ore.at_stage("hands").size() <= 2 and ore.still("floor") and _rock_ready():
				m.release()
				_go(w, "to_heap")
		"to_heap":
			if w.leg == 0:
				if m.walk_to(_pick_stand(), STEP_MPS, delta):
					w.leg = 1
			else:
				m.stride(0.0)
				if m.turn_to(m.yaw_to(_heap_pick()), delta) < 0.04:
					_go(w, "lift")
		"lift":
			var k: float = _dip(w.t, 1.1, 0.35, 1.5)
			m.scrub("Stoop", k)
			var at: Vector3 = _heap_pick() if w.t < 1.3 else _carry(m, k, _heap_pick())
			_grip_round(m, at, BOULDER_R * 0.92, 1.0 if w.t >= 1.1 else smoothstep(0.2, 0.7, k))
			if w.t >= 1.3:
				if next_boulder.visible:                                 # what is still caked on it falls off as he heaves
					while not rock.crust.is_empty():
						rock.chip(m.global_position)
					boulder.global_basis = next_boulder.global_basis
				boulder.visible = true
				next_boulder.visible = false
				boulder.global_position = at
			if w.t > 2.95:
				_go(w, "to_block")
		"to_block":
			if w.leg == 0:
				if m.walk_to(w.home, LUG_MPS, delta, "Strain"):
					w.leg = 1
			else:
				m.stride(0.0)
			boulder.global_position = _carry(m, 0.0, Vector3.ZERO)
			_grip_round(m, boulder.global_position, BOULDER_R * 0.92)
			if w.leg == 1 and m.turn_to(w.home_yaw, delta) < 0.03:
				_go(w, "set")
		"set":                                                        # he walks it up to the block, lowers it on, and steps back to his mark
			var near: Vector3 = _block_top() - (Basis(Vector3.UP, w.home_yaw) * Vector3(0.0, 0.0, 0.53))
			if w.leg == 0:
				boulder.global_position = _carry(m, 0.0, Vector3.ZERO)
				_grip_round(m, boulder.global_position, BOULDER_R * 0.92)
				if _shuffle(m, near, w.home_yaw, 0.6, delta):
					w.leg = 1
					w.t = 0.0
			elif w.leg == 1:
				var k: float = _dip(w.t, 1.0, 0.25, 0.9)
				m.scrub("Stoop", k)
				boulder.global_position = _carry(m, k, _block_top()) if w.t < 1.05 else _block_top()
				if w.t < 1.15:
					_grip_round(m, boulder.global_position, BOULDER_R * 0.92)
				else:
					m.release()
				if w.t > 2.1:
					w.leg = 2
			elif _shuffle(m, w.home, w.home_yaw, -0.6, delta):
				w.n = 0
				_go(w, "take")
		"take":                                                       # both hands to the sledge
			var h: float = smoothstep(0.5, 1.7, w.t)
			_sledge_held = h
			m.scrub("Sledge", lerpf(_swing.hit, SWING.TOP, smoothstep(0.6, 1.9, w.t)), 0.6)
			_grip_sledge(m, SWING.TOP if h >= 1.0 else m._scrub)
			if w.t > 2.0:
				_go(w, "swing")
		"swing":                                                      # up slow, a held breath at the top, down hard, and the shock of it
			var k: float = 0.0
			if w.leg == 0 and w.t < 0.14 and way != null and way.too_near(_block_top(), 1.15):
				w.t = 0.0                                              # not with somebody under it
			if w.t < 0.14:
				k = SWING.TOP
			elif w.t < 0.74:
				k = lerpf(SWING.TOP, _swing.hit, pow((w.t - 0.14) / 0.60, 1.4))
			elif w.t < 1.05:
				k = _swing.hit - 0.02 * sin((w.t - 0.74) / 0.31 * PI)
			else:
				k = lerpf(_swing.hit, SWING.TOP, smoothstep(1.05, 2.2, w.t))
			m.scrub("Sledge", k)
			_grip_sledge(m, k)
			if w.leg == 0 and w.t >= 0.74:
				w.leg = 1
				w.n += 1
				_blow(w)
			if w.t >= 2.2 and w.n < SWINGS:
				_go(w, "swing")
			elif w.t >= 1.05 and w.n >= SWINGS:
				_go(w, "stow")
		"stow":
			_sledge_held = 1.0 - smoothstep(0.1, 1.2, w.t)
			m.scrub("Sledge", _swing.hit)
			_grip_sledge(m, _swing.hit)
			if w.t > 1.3:
				m.release()
				m.play("Rest" if w.t > 1.6 else "Observe")
			if w.t > 4.0:
				_go(w, "wait")


func _blow(w: Worker) -> void:
	var at: Vector3 = _block_top() + Vector3.UP * BOULDER_R
	_shake = 1.0
	_puff(_chips, at)
	if w.n < SWINGS:
		_sound("strike", at)
		return
	_puff(_dust, at)
	_sound("split", at)
	boulder.visible = false
	var spots: Array = []
	var lying: Array = ore.at_stage("floor").map(func(o) -> Vector2: return _xz(o.node.global_position))
	for s in CHUNK_SPOTS:
		var p: Vector3 = _w(s)
		for q in lying:
			if (q as Vector2).distance_to(_xz(p)) < 0.16:
				p += _w_dir(Vector3(-0.20, 0.0, -0.10))
		p.y = SITE.ground(p)
		spots.append(p)
	ore.split(_block_top(), spots)
	_pass_on("breaker", "broke", "", "loader")


## His palms on the sledge as it lies between its resting place and the swing (`_sledge_held` 0..1).
func _grip_sledge(m, k: float) -> void:
	var held: Transform3D = m.global_transform * _sledge_at(k)
	sledge.global_transform = _sledge_rest.interpolate_with(held, _sledge_held)
	var up: Vector3 = sledge.global_basis.y
	var r: float = clampf((m.global_transform * _swing.palm(k, 1) - held.origin).dot(held.basis.y), 0.24, 0.66)
	m.reach("Left", sledge.global_position + up * 0.08, 1.0, FIRM, up)
	m.reach("Right", sledge.global_position + up * lerpf(0.22, r, _sledge_held), smoothstep(0.6, 1.0, _sledge_held), FIRM, up)


# ---------------------------------------------------------------- the loader
func _loader(w: Worker, m, delta: float) -> void:
	var tray: Vector3 = barrow.global_transform * Vector3(0.10, 0.46, -0.58)
	var held: Array = ore.at_stage("hands")
	match w.state:
		"wait":
			m.release()
			if not m.walk_to(w.home, STEP_MPS, delta):
				return
			m.turn_to(m.yaw_to(_block_top()), delta)
			m.play("Observe")
			if w.t > 0.5 and _barrow_waiting() and ore.at_stage("barrow").size() < ORE.PER_BOULDER and not ore.at_stage("floor").is_empty() and ore.still("floor"):
				_go(w, "face")
			elif w.t > 0.5 and _barrow_away() and not ore.at_stage("floor").is_empty() and ore.still("floor"):
				_go(w, "face")
		"face":                                                       # over to the nearest piece, toes just short of it
			var at: Vector3 = _nearest_piece(m).node.global_position
			var off := Vector3(m.position.x - at.x, 0.0, m.position.z - at.z)
			var there: bool = off.length() < 0.50 or m.walk_to(at + off.normalized() * 0.44, STEP_MPS, delta)
			if there:
				m.stride(0.0)
				if m.turn_to(m.yaw_to(at), delta) < 0.05:
					_go(w, "pick")
		"pick":
			var k: float = _dip(w.t, 0.80, 0.18, 0.95)
			m.scrub("Stoop", k)
			if held.is_empty():
				var p = _nearest_piece(m)
				_grip_round(m, p.node.global_position, 0.11, smoothstep(0.2, 0.7, k))
				if w.t > 0.95:
					w.from = p.node.global_position
					ore.pass_to(p, m, Transform3D(p.node.global_basis.orthonormalized(), m.to_local(p.node.global_position)), "hands", 0.02, 0.0)
			else:
				held[0].slot.origin = m.to_local(_carry(m, k, w.from))
				_grip_round(m, m.to_global(held[0].slot.origin), 0.11)
			if w.t > 1.95:
				_go(w, "turn" if _barrow_waiting() else "ready")
		"ready":                                                      # the barrow is away: he has the first piece in his hands for it
			held[0].slot.origin = m.to_local(_carry(m, 0.0, Vector3.ZERO))
			if m.walk_to(w.home, 0.9, delta):
				m.stride(0.0)
				if m.turn_to(m.yaw_to(_w(HOME_PATH[-1])), delta) < 0.05:
					m.play("Observe")
			_grip_round(m, m.to_global(held[0].slot.origin), 0.11)
			if _barrow_waiting():
				_go(w, "turn")
		"turn":                                                       # to the barrow's side with it
			held[0].slot.origin = m.to_local(_carry(m, 0.0, Vector3.ZERO))
			if m.walk_to(_w(TRAY_STAND), 0.95, delta):
				m.stride(0.0)
				if m.turn_to(m.yaw_to(tray), delta) < 0.05:
					_go(w, "drop")
			_grip_round(m, m.to_global(held[0].slot.origin), 0.11)
		"drop":                                                       # out over the tray, and let go
			var k: float = _dip(w.t, 0.46, 0.12, 0.55)
			m.scrub("Stoop", k * 0.62)
			if not held.is_empty():
				held[0].slot.origin = m.to_local(_carry(m, k, tray))
				_grip_round(m, m.to_global(held[0].slot.origin), 0.11)
				if w.t > 0.52:
					var i: int = ore.at_stage("barrow").size()
					ore.pass_to(held[0], barrow, Transform3D(Basis(Vector3.UP, i * 1.3), TRAY_SLOTS[i]), "barrow", 0.22, 0.02)
					_sound("drop", tray)
			else:
				m.release()
			if w.t > 1.1:
				if ore.at_stage("barrow").size() >= ORE.PER_BOULDER:
					_pass_on("loader", "full", "go", "hauler")
				_go(w, "wait" if ore.at_stage("barrow").size() >= ORE.PER_BOULDER or ore.at_stage("floor").is_empty() else "face")


func _nearest_piece(m) -> Object:
	var best: Object = null
	for p in ore.at_stage("floor"):
		if best == null or m.position.distance_to(p.node.global_position) < m.position.distance_to(best.node.global_position) - 0.02:
			best = p
	return best


func _barrow_away() -> bool:
	var h: Worker = by_id["hauler"]
	return h.folk.down == "" and h.state in ["push", "tip", "back", "round", "home", "lower"]


func _barrow_waiting() -> bool:
	return (by_id["hauler"] as Worker).state == "park" and lift < 0.02


# ---------------------------------------------------------------- the hauler
func _hauler(w: Worker, m, delta: float) -> void:
	var up: float = _lift_for(m)
	match w.state:
		"wait":
			_go(w, "park")
		"park":                                                       # the barrow on its legs; he gets his wind back
			var busy: bool = smoke.idle(w.home_yaw, _player_at(), calls, delta)
			if not busy and ore.at_stage("barrow").size() >= ORE.PER_BOULDER and ore.still("barrow") and _box_coming() \
					and not loss.lies_ahead(m, 3.5, 1.0):
				_go(w, "balk")
		"balk":                                                       # he is wanted: he will not hear of it, has one more draw, and gives in
			var mate: Vector3 = (by_id["loader"] as Worker).folk.global_position
			if w.leg == 0:
				w.leg = 1
				w.n += 1
				smoke.refuse(mate, 2.4)
				calls.tell(m, "yard_balk_%d" % (w.n % 3))
			if w.t < BALKS_FOR:
				smoke.sulk(mate, delta)
			else:
				smoke.to_lips()
				m.release()
				m.nod = 0.0
				m.look = move_toward(m.look, 0.0, delta * 2.0)
				if m.turn_to(w.home_yaw, delta) > 0.04:
					m.stride(0.0)
				elif w.t > BALKS_FOR + 0.6 and (by_id["loader"] as Worker).state == "wait" and (by_id["loader"] as Worker).t > 0.6:
					_go(w, "grip")
		"grip":                                                       # down to the shafts, a heave that does not quite take, then up
			var heave: float = smoothstep(0.75, 1.0, w.t) * 0.35 - smoothstep(1.1, 1.3, w.t) * 0.3 + smoothstep(1.55, 2.3, w.t) * 0.95
			lift = up * clampf(heave, 0.0, 1.0)
			_grip_barrow(m, smoothstep(0.25, 0.7, w.t))
			m.scrub("Stoop", 0.70 * smoothstep(0.0, 0.7, w.t) * (1.0 - smoothstep(1.7, 2.6, w.t)))
			if w.t > 2.6:
				_s = 0.0
				_beckoned = false
				_pass_on("hauler", "roll", "", "weighmaster")
				_go(w, "push")
		"push":
			_grip_barrow(m)
			if _s < 0.05 and loss.lies_ahead(m, 3.5, 1.0):               # not over a man on the ground: down on its legs again
				_go(w, "lower")
				return
			var surge: float = 0.72 + 0.28 * sin(_s * 5.2)               # he drives it in surges, a shove to each stride
			if _roll(m, _out, LOADED_MPS * surge, delta, "Strain"):
				_go(w, "tip")
		"tip":
			_grip_barrow(m)
			if w.leg == 0 and not _box_empty():                        # the box is a few steps off yet: he holds the load level for it
				w.t = 0.0
			var k: float = smoothstep(0.1, 0.95, w.t) - smoothstep(1.9, 2.8, w.t)
			lift = up + 0.42 * k
			m.scrub("Stoop", 0.16 * (1.0 - k))
			if w.leg == 0 and w.t > 0.7:
				w.leg = 1
				var load: Array = ore.at_stage("barrow")
				for i in load.size():
					ore.pass_to(load[i], box, Transform3D(Basis(Vector3.UP, i * 1.9), BOX_SLOTS[i]), "box", 0.42, 0.16, 0.13 * i)
				_sound("tip", box.global_position)
			if w.t > 2.9:
				_go(w, "back")
		"back":                                                       # a few steps straight back, clear of the scale
			_grip_barrow(m)
			var to: Vector3 = _w(HOME_PATH[0])
			if _shuffle(m, to, m.rotation.y, -BACK_MPS, delta):
				_s = 0.0
				_go(w, "round")
			_place_barrow(true)
		"round":
			_grip_barrow(m)
			m.stride(0.0)
			var ahead: Vector3 = _back.sample_baked(LEAD)
			if not _blocked(m):
				if m.turn_to(m.yaw_to(ahead), delta, 1.1) < 0.05:
					_go(w, "home")
			_place_barrow(true)
		"home":
			_grip_barrow(m)
			if _roll(m, _back, EMPTY_MPS, delta, "Walk"):
				_go(w, "lower")
		"lower":
			_grip_barrow(m)
			m.scrub("Stoop", 0.70 * (smoothstep(0.2, 1.0, w.t) - smoothstep(1.2, 1.9, w.t)))
			m.turn_to(w.home_yaw, delta)
			_place_barrow(true)
			lift = up * (1.0 - smoothstep(0.3, 1.1, w.t))
			if w.t > 1.2:
				m.release()
			if w.t > 1.9:
				_go(w, "park")


## Along `path` behind the wheel; true at its end. He steers by looking a barrow's length ahead and stops for anyone in the way.
func _roll(m, path: Curve3D, mps: float, delta: float, gait: String) -> bool:
	var len: float = path.get_baked_length()
	var end_dir: Vector3 = (path.sample_baked(len) - path.sample_baked(len - 0.2)).normalized()
	var ahead: Vector3 = path.sample_baked(minf(_s + LEAD, len)) + end_dir * maxf(0.0, _s + LEAD - len)
	var off: float = m.turn_to(m.yaw_to(ahead), delta, 1.5)
	var goal: float = 0.0 if _blocked(m) else mps * maxf(0.25, cos(minf(off * 1.6, 1.4))) * clampf((len - _s) / 0.5, 0.3, 1.0)
	m.speed = move_toward(m.speed, goal, delta * 1.3)
	var ds: float = minf(m.speed * delta, len - _s)
	_s += ds
	_ahead = move_toward(_ahead, HAND_AHEAD, ds * 0.2)
	var p: Vector3 = path.sample_baked(_s)
	m.position.x = p.x
	m.position.z = p.z
	if m.speed > 0.03:
		m.stride(m.speed, gait)
	else:
		m.play("Observe")
	lift = _lift_for(m) + 0.012 * sin(_s * 9.0) * float(ore.at_stage("barrow").size() > 0)
	_place_barrow(true)
	if _s >= len - 0.002:
		m.speed = 0.0
		return true
	return false


func _grip_barrow(m, w: float = 1.0) -> void:
	for side in _grips:
		m.reach(side, (_grips[side] as Node3D).global_position, w, FIRM, barrow.global_basis.z)


## The barrow follows his hands: grips ahead of his hips, wheel on the ground, the lift about the axle. Set down it stays where it stands.
func _place_barrow(follow: bool) -> void:
	var m = (by_id["hauler"] as Worker).folk
	var dir: Vector3 = m.global_basis.z if follow else barrow.global_basis.z
	dir = (dir * Vector3(1, 0, 1)).normalized()
	if follow or _axle == Vector3.INF:
		var back: float = _grip_mid.y * sin(lift) + _grip_mid.z * cos(lift)
		var at: Vector3 = m.global_position + dir * (_ahead - back)
		if _axle != Vector3.INF:
			_spin -= (at - _axle).dot(dir) / WHEEL_R
		_axle = at
	else:
		_ahead = (_axle - m.global_position).dot(dir) + _grip_mid.y * sin(lift) + _grip_mid.z * cos(lift)
	var y: float = SITE.ground(_axle) + WHEEL_R
	barrow.global_transform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)) * Basis(Vector3.RIGHT, lift), Vector3(_axle.x, y, _axle.z))
	_wheel.rotation.x = _spin
	barrow_circle[0] = _xz(barrow.global_transform * Vector3(0.0, 0.0, -0.45))



func _step_barrow_rest(delta: float) -> void:
	var w: Worker = by_id["hauler"]
	if w.folk.down != "":
		lift = move_toward(lift, 0.0, delta * 2.2)               # let go, it drops on its legs
	if w.folk.down != "" or w.alert_t > 0.0 or w.state in ["grip", "tip", "park"]:
		_place_barrow(false)


## The lift that brings the grips to where his arms hang, wheel on the ground.
func _lift_for(m) -> float:
	var want: float = m.shoulder_height() - m.arm_length() * 1.0 - WHEEL_R - 0.03
	var lo: float = -0.1
	var hi: float = 0.6
	for i in 14:
		var mid: float = (lo + hi) * 0.5
		if _grip_mid.y * cos(mid) - _grip_mid.z * sin(mid) < want:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


## Someone in front of the wheel: Lil Blunt, or a man who is not at the barrow.
func _blocked(m) -> bool:
	var nose: Vector2 = _xz(m.global_position + m.global_basis.z * (LEAD + 0.75))
	var mid: Vector2 = _xz(m.global_position + m.global_basis.z * 1.1)
	var pp: Vector2 = _player()
	if pp.distance_to(nose) < 1.0 or pp.distance_to(mid) < 0.8:
		return true
	for w: Worker in workers:
		if w.folk != m and (w.id == "carrier" or w.folk.down != "") and _lies_near(w.folk, nose, 0.7):
			return true
	return _hand_near(_xz(m.global_position + m.global_basis.z * 1.95), 0.65) or _hand_near(mid, 0.7)


## One of the second team within `r` of a ground point.
func _hand_near(p: Vector2, r: float) -> bool:
	return hands != null and hands.hands.any(func(h) -> bool: return _lies_near(h.m, p, r))


static func _lies_near(m, p: Vector2, r: float) -> bool:
	return m.body_points().any(func(q: Vector3) -> bool: return _xz(q).distance_to(p) < r)


func _player_at() -> Vector3:
	return _town.get("_player_pos") if _town != null and "_player_pos" in _town else Vector3.INF


func _player() -> Vector2:
	return _xz(_town.get("_player_pos")) if _town != null and "_player_pos" in _town else Vector2.INF


# ---------------------------------------------------------------- the weighmaster
func _weighmaster(w: Worker, m, delta: float) -> void:
	var book: Vector3 = _w(Vector2(SITE.LECTERN.x, SITE.LECTERN.z))
	match w.state:
		"wait":
			m.turn_to(w.home_yaw, delta)
			m.play("Observe")
			m.release()
			if not weighed and _box_on and ore.at_stage("box").size() >= ORE.PER_BOULDER and ore.still("box") and w.t > 0.8:
				_go(w, "weigh")
			elif absf(_poise_x - _balance()) > 0.02 and w.t > 1.5:
				_go(w, "zero")
			elif w.t > 4.0:                                            # nothing on the plate: he adds up the page
				_go(w, "to_book")
		"weigh", "zero":                                              # his right hand walks the poise along until the beam floats
			m.turn_to(w.home_yaw, delta)
			m.play("Observe")
			var poise_at: Vector3 = poise.global_position + Vector3.UP * 0.05
			m.reach("Right", poise_at, 1.0, 0.62, Vector3.ZERO, Vector3.DOWN)
			m.reach("Left", beam.global_transform * Vector3(0.54, 0.0, 0.0), 1.0 if w.state == "weigh" else 0.0, 0.7, Vector3.ZERO, Vector3.DOWN)
			if w.t > 0.9:
				var ease_in: float = 0.55 + 0.45 * sin(w.t * 5.0)
				_poise_x = move_toward(_poise_x, _balance(), delta * 0.13 * ease_in)
			if w.t > 1.2 and absf(_poise_x - _balance()) < 0.001 and absf(tilt) < 0.012 and absf(_tilt_v) < 0.05:
				w.n += 1
				if w.n > 12:
					w.n = 0
					_go(w, "to_book" if w.state == "weigh" else "wait")
		"to_book":
			m.release()
			m.stride(0.0)
			if m.turn_to(m.yaw_to(book), delta) < 0.05:
				_go(w, "write")
		"write":
			m.play("Observe")
			var pen: float = (w.t - 0.6) * 5.5
			var line := Vector3(0.10 - 0.05 * absf(sin(pen * 0.35)) + 0.012 * sin(pen * 3.0), 1.10 + 0.006 * sin(pen * 4.0), 0.06)
			var stand := Transform3D(Basis(Vector3.UP, SITE.YAW + SITE.LECTERN_YAW), book)
			m.reach("Right", stand * line, 1.0, 0.66, Vector3.ZERO, Vector3.DOWN)
			m.reach("Left", stand * Vector3(-0.14, 1.03, 0.17), 1.0, 0.08, Vector3.ZERO, Vector3.DOWN)
			if w.t > 3.6:
				var before: bool = weighed
				weighed = weighed or (_box_on and ore.at_stage("box").size() >= ORE.PER_BOULDER and ore.still("box") and absf(_poise_x - _balance()) < 0.002)
				if weighed and not before:
					_pass_on("weighmaster", "weighed", "go", "carrier")
				m.release()
				_go(w, "turn_back")
		"turn_back":
			m.stride(0.0)
			if m.turn_to(w.home_yaw, delta) < 0.05:
				_go(w, "wait")


## Where the poise balances what is on the plate now.
func _balance() -> float:
	var load: float = 0.0
	if _box_on:
		load = BOX_WEIGHT + ore.pieces.filter(func(p) -> bool: return p.stage == "box" and p.t >= 1.0).size()
	return POISE_FROM + POISE_STEP * load


## The beam is a damped balance: it swings toward the heavier side and settles level only when the poise is right.
func _step_scale(delta: float) -> void:
	var goal: float = clampf((_balance() - _poise_x) * 1.5, -0.15, 0.15)
	_tilt_v += ((goal - tilt) * 46.0 - _tilt_v * 3.4) * delta
	tilt = clampf(tilt + _tilt_v * delta, -0.17, 0.17)
	beam.rotation.z = tilt
	poise.position = Vector3(_poise_x, 0.0, 0.0)


# ---------------------------------------------------------------- the carrier
func _carrier(w: Worker, m, delta: float) -> void:
	match w.state:
		"wait":
			m.release()
			if not m.walk_to(_w(WAIT_AT), STEP_MPS, delta):
				return
			m.turn_to(m.yaw_to(_w(Vector2(SITE.SCALE.x, SITE.SCALE.z))), delta)
			m.play("Rest" if w.t > 5.0 and w.t < 9.0 else "Observe")
			if not _beckoned and (by_id["hauler"] as Worker).state == "push" and _s > _out.get_baked_length() * 0.45:
				_beckoned = true
				_pass_on("carrier", "bring", "come", "hauler")
			if weighed and (by_id["hauler"] as Worker).state in ["home", "lower", "park", "round"]:
				_go(w, "step_in")
		"step_in":
			if m.walk_to(_w(GRIP_AT), STEP_MPS, delta) and m.turn_to(SITE.YAW - PI * 0.5, delta) < 0.03:
				_go(w, "heave")
		"heave":                                                      # the first pull only rocks it; the second brings it up
			var k: float = smoothstep(0.0, 1.0, w.t) - 0.16 * _bump(w.t, 1.25, 1.95) - smoothstep(2.2, 3.9, w.t)
			m.scrub("Stoop", k)
			var up: float = 0.10 * _bump(w.t, 1.35, 1.95) + smoothstep(2.3, 3.9, w.t)
			if w.t > 1.3:
				_box_on = w.t < 2.35
				_carry_box(m, up, 0.0)
			_grip_box(m, 1.0 if w.t > 1.0 else smoothstep(0.2, 0.7, k))
			if w.t > 4.0:
				_box_on = false
				_go(w, "lug")
		"lug":
			if w.leg == 1 and w.t < 1.3:                               # halfway he stops and hitches it higher
				m.speed = 0.0
				m.scrub("Stoop", 0.24 - 0.16 * _bump(w.t, 0.3, 1.1))
				_carry_box(m, 1.0 + 0.16 * _bump(w.t, 0.35, 1.0), 0.0)
				_grip_box(m)
				return
			if w.leg >= 2 or not _in_way(m):
				if m.walk_to(_w(CARRY_OUT[_carry_leg(w)]), CARRY_MPS * (0.8 + 0.2 * sin(w.t * 5.0)), delta, "Strain"):
					w.n += 1
					if w.n == 2:
						w.leg = 1
						w.t = 0.0
					elif w.n >= CARRY_OUT.size():
						w.n = 0
						_go(w, "empty")
			else:
				m.speed = 0.0
				m.scrub("Stoop", 0.2)
			_carry_box(m, 1.0 + 0.02 * sin(w.t * 7.0), 0.0)
			_grip_box(m)
		"empty":                                                      # up to the rim, over, and let it pour
			m.turn_to(SITE.YAW + PI, delta)
			var up: float = smoothstep(0.1, 1.2, w.t) - smoothstep(3.0, 3.9, w.t)
			var over: float = smoothstep(1.2, 1.9, w.t) - smoothstep(2.6, 3.2, w.t)
			m.scrub("Stoop", 0.2 * (1.0 - up) + 0.12 * over)
			_carry_box(m, 1.0 + up, over)
			_grip_box(m)
			if w.leg == 0 and w.t > 1.6:
				w.leg = 1
				var load: Array = ore.at_stage("box")
				var bin := (_stockpile_bin() as Node3D)
				for i in load.size():
					var spot := Vector3(-0.32 + 0.2 * i + _rng.randf_range(-0.12, 0.12), 0.90, _rng.randf_range(-0.12, 0.3))
					ore.pass_to(load[i], bin, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), spot), "bin", 0.36, 0.06, 0.12 * i)
				_sound("tip", bin.global_position)
				weighed = false
			if w.t > 4.0:
				_pass_on("carrier", "banked", "", "weighmaster")
				_go(w, "return")
		"return":
			_carry_box(m, 1.0, 0.0)
			_grip_box(m)
			if _in_way(m):
				m.speed = 0.0
				m.play("Observe")
			elif m.walk_to(_w(CARRY_BACK[mini(w.n, CARRY_BACK.size() - 1)]), 1.10, delta):
				w.n += 1
				if w.n >= CARRY_BACK.size():
					w.n = 0
					_go(w, "square")
		"square":
			m.stride(0.0)
			_carry_box(m, 1.0, 0.0)
			_grip_box(m)
			if m.turn_to(SITE.YAW - PI * 0.5, delta) < 0.02:
				_go(w, "set_down")
		"set_down":
			var k: float = smoothstep(0.0, 1.2, w.t) - smoothstep(1.5, 2.4, w.t)
			m.scrub("Stoop", k)
			if w.t < 1.25:
				_carry_box(m, 1.0 - smoothstep(0.0, 1.2, w.t), 0.0)
			else:
				box.global_transform = _box_home()
				_box_on = true
			if w.t < 1.4:
				_grip_box(m)
			else:
				m.release()
			if w.t > 2.5:
				_go(w, "wait")


func _carry_leg(w: Worker) -> int:
	return mini(w.n, CARRY_OUT.size() - 1)


func _in_way(m) -> bool:
	var next: Vector2 = _xz(m.global_position + m.global_basis.z * 0.9)
	return _player().distance_to(next) < 0.75 or _hand_near(next, 0.65) \
		or workers.any(func(w: Worker) -> bool: return w.folk != m and w.folk.down != "" and _lies_near(w.folk, next, 0.55))


func _box_home() -> Transform3D:
	return SITE.xform() * Transform3D(Basis.IDENTITY, BOX_HOME)


func _box_empty() -> bool:
	return _box_on and not weighed and ore.at_stage("box").is_empty()


## Empty on the plate, or emptied and on its way back there.
func _box_coming() -> bool:
	var c: Worker = by_id["carrier"]
	return _box_empty() or c.folk.down == "" and c.state in ["empty", "return", "square", "set_down"] and ore.at_stage("box").is_empty()


func _stockpile_bin() -> Node3D:
	if _bin == null or not is_instance_valid(_bin):
		_bin = Node3D.new()
		_bin.name = "BinHeap"
		add_child(_bin)
		_bin.global_transform = SITE.xform() * Transform3D(Basis.IDENTITY, SITE.BIN)
	return _bin


## The box between the plate (up 0), his thighs (1) and the bin's rim (2); `over` pours it away from him.
func _carry_box(m, up: float, over: float) -> void:
	var held := Vector3(0.0, 0.76, 0.46)
	var high := Vector3(0.0, 1.06, 0.50)
	var low: Vector3 = m.global_transform.affine_inverse() * _box_home().origin
	var at: Vector3 = low.lerp(held, clampf(up, 0.0, 1.0)) if up <= 1.0 else held.lerp(high, up - 1.0)
	if (by_id["carrier"] as Worker).state not in ["heave", "set_down"] and up <= 1.0:
		at = held
	var b: Basis = Basis(Vector3.RIGHT, over * 1.95) * Basis(Vector3.UP, PI * 0.5)
	var handle := Vector3(0.0, 0.19, 0.0)                         # he turns it over by its handles, and it hangs from his hands
	var hold: Vector3 = m.global_transform * (at + handle)
	if up > 0.05:
		hold = hold.lerp(m.within_reach(hold, 0.405), clampf(up * 2.0, 0.0, 1.0))
	box.global_transform = Transform3D(m.global_basis.orthonormalized() * b, hold - m.global_basis.orthonormalized() * b * handle)


func _grip_box(m, w: float = 1.0) -> void:
	for s in [1.0, -1.0]:
		var at: Vector3 = box.global_transform * Vector3(0.0, 0.19, 0.405 * s)
		m.reach("Left" if (at - m.global_position).dot(m.global_basis.x) > 0.0 else "Right", at, w, 0.8, -box.global_basis.x)


# ---------------------------------------------------------------- a shot
## Lil Blunt's round, from the muzzle: only one that comes into the yard stops the work.
func hear_shot(eye: Vector3, dir: Vector3) -> void:
	shots.hear(eye, dir)


## Danger to the yard: everyone stops for a moment, sets down what he can and looks toward it, then goes back to what he was doing.
func notify_danger(where: Vector3, radius: float = 40.0) -> void:
	for w: Worker in workers:
		if w.folk.down != "" or _xz(w.folk.position).distance_to(_xz(where)) > radius or w.alert_t > 0.0 or not shots.stops(w.folk, where):
			continue
		w.alert_t = SHOTS.ALARM
		w.folk.start(SHOTS.ALARM)
		w.danger = where
		if w.talk != null:
			w.talk.close()
			w.talk = null
	if hands != null:
		hands.notify_danger(where, radius)
	last_shout = Ep2TownPeople.shout_from(workers.filter(func(w: Worker) -> bool: return w.folk.down == "").map(func(w: Worker) -> Node3D: return w.folk), where, "shot", _shouted)


## The barrow goes down on its legs before the hauler turns; what is in a man's arms stays there and turns with him.
func _step_alert(w: Worker, delta: float) -> void:
	var m = w.folk
	w.t -= delta
	if fright.has(m):
		if w.id == "hauler":                                          # the handles drop from his hands
			lift = move_toward(lift, 0.0, delta * 2.2)
		var full: bool = _hands_full(w)
		fright.step(w, m, full, delta)
		if full:
			_keep_hold(w, m)
		return
	w.alert_t -= delta
	m.speed = 0.0
	if w.id == "hauler":
		lift = move_toward(lift, 0.0, delta * 0.7)
		_grip_barrow(m)
		if lift > 0.01:
			return
		m.release()
		if m.held() > 0.05:
			m.play("Observe")
			return
	var arms_full: bool = _hands_full(w)
	if not arms_full:
		m.release()
	if not w.has_meta("yaw"):
		w.set_meta("yaw", m.rotation.y)
	var yaw: float = m.yaw_to(w.danger) if w.alert_t > 0.9 else w.get_meta("yaw", m.rotation.y)
	if m.turn_to(yaw, delta, 3.4) > 0.08:
		m.stride(0.0)
	else:
		m.play("Observe")
	if w.alert_t <= 0.0:
		w.remove_meta("yaw")
	if arms_full:
		_keep_hold(w, m)


func _hands_full(w: Worker) -> bool:
	match w.id:
		"breaker": return _sledge_held > 0.5 or (boulder.visible and w.state in ["lift", "to_block", "set"] and boulder.global_position.distance_to(_block_top()) > 0.05)
		"loader": return not ore.at_stage("hands").is_empty()
		"carrier": return not _box_on
	return false


func _keep_hold(w: Worker, m) -> void:
	match w.id:
		"breaker":
			if _sledge_held > 0.5:
				m.reach("Left", sledge.global_position + sledge.global_basis.y * 0.08, 1.0, FIRM, sledge.global_basis.y)
				m.reach("Right", sledge.global_position + sledge.global_basis.y * 0.5, 1.0, FIRM, sledge.global_basis.y)
				sledge.global_transform = m.global_transform * Transform3D(Basis(Vector3.BACK, 0.9), Vector3(0.42, 0.86, 0.30))
			else:
				boulder.global_position = _carry(m, 0.0, Vector3.ZERO)
				_grip_round(m, boulder.global_position, BOULDER_R * 0.92)
		"loader":
			ore.at_stage("hands")[0].slot.origin = m.to_local(_carry(m, 0.0, Vector3.ZERO))
			_grip_round(m, ore.at_stage("hands")[0].node.global_position, 0.11)
		"carrier":
			_carry_box(m, 1.0, 0.0)
			_grip_box(m)


# ---------------------------------------------------------------- shared pieces of motion
## 0 -> 1 in `down` s, held for `hold`, back to 0 in `up` s.
static func _dip(t: float, down: float, hold: float, up: float) -> float:
	return smoothstep(0.0, down, t) - smoothstep(down + hold, down + hold + up, t)


static func _bump(t: float, a: float, b: float) -> float:
	return sin(clampf((t - a) / (b - a), 0.0, 1.0) * PI)


## Where a thing in his arms is: at `down` (world) when `k` is 1, against his belt at 0.
static func _carry(m, k: float, down: Vector3) -> Vector3:
	var belt: Vector3 = m.global_transform * Vector3(0.0, 0.96, 0.32)
	return m.within_reach(belt if k <= 0.0 else belt.lerp(down, smoothstep(0.0, 1.0, k)), BOULDER_R)


## Both palms on the sides of a round thing, a little under it.
func _grip_round(m, at: Vector3, r: float, w: float = 1.0) -> void:
	for s in [1.0, -1.0]:
		var side: Vector3 = m.global_basis.x.normalized() * s - Vector3.UP * 0.25
		m.reach("Left" if s > 0.0 else "Right", at + side * r, w, CUPPED, Vector3.ZERO, -side)


## Steps straight to `p` without turning from `yaw` (negative `mps` walks backwards). True on arrival.
func _shuffle(m, p: Vector3, yaw: float, mps: float, delta: float) -> bool:
	m.turn_to(yaw, delta)
	var d := Vector3(p.x - m.position.x, 0.0, p.z - m.position.z)
	if d.length() < 0.02:
		return true
	m.position += d.normalized() * minf(absf(mps) * delta, d.length())
	m.stride(mps)
	return false


func _heap_pick() -> Vector3:
	var p: Vector3 = _w(HEAP_PICK)
	return Vector3(p.x, SITE.ground(p) + BOULDER_R, p.z)


## Where the breaker stands to lift the cleaned rock.
func _pick_stand() -> Vector3:
	var at: Vector3 = _heap_pick()
	var off: Vector3 = ((by_id["breaker"] as Worker).home - at) * Vector3(1, 0, 1)
	return at + off.normalized() * PICK_REACH


## Clean, or as clean as it will get with nobody on the pick, and nobody swinging at it.
func _rock_ready() -> bool:
	if hands == null or hands._down("stacker"):
		return rock.here()
	return rock.clean() and hands.shovels.stacker.held < 0.05


func _block_top() -> Vector3:
	var p: Vector3 = _w(Vector2(SITE.BLOCK.x, SITE.BLOCK.z))
	return Vector3(p.x, SITE.ground(p) + BLOCK_TOP + BOULDER_R * 0.8, p.z)


## The struck boulder jumps on the block; the heap's next boulder rolls down into the taken one's place.
func _hold_things() -> void:
	if boulder.visible and (by_id["breaker"] as Worker).state == "swing":
		_shake = maxf(0.0, _shake - 0.09)
		boulder.global_position = _block_top() + Vector3(0.0, 0.025, 0.0) * sin(_shake * PI)
	if not next_boulder.visible and (by_id["breaker"] as Worker).state in ["set", "take", "swing"]:
		rock.roll_in(_heap_pick() + _w_dir(ROLLS_FROM), true)


# ---------------------------------------------------------------- dust, chips, sound, light
func _build_fx() -> void:
	_dust = _burst(26, 1.1, Vector2(0.5, 1.3), Vector3(0, 0.25, 0), 0.34, DUST, true)
	_grit = _burst(9, 0.7, Vector2(0.3, 0.8), Vector3(0, -0.9, 0), 0.17, GRIT, true)
	_chips = _burst(16, 0.6, Vector2(1.6, 3.2), Vector3(0, -9.0, 0), 0.035, Color(0.62, 0.50, 0.34), false)


func _burst(n: int, life: float, v: Vector2, g: Vector3, size: float, c: Color, soft: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = n
	p.lifetime = life
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = v.x
	p.initial_velocity_max = v.y
	p.gravity = g
	p.damping_min = 1.2 if soft else 0.0
	p.damping_max = 1.8 if soft else 0.0
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = c
	if soft:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var g2 := GradientTexture2D.new()
		g2.fill = GradientTexture2D.FILL_RADIAL
		g2.fill_from = Vector2(0.5, 0.5)
		g2.fill_to = Vector2(0.5, 0.0)
		g2.gradient = Gradient.new()
		g2.gradient.set_color(0, Color(1, 1, 1, 0.8))
		g2.gradient.set_color(1, Color(1, 1, 1, 0))
		mat.albedo_texture = g2
		var ramp := Gradient.new()
		ramp.set_color(0, Color.WHITE)
		ramp.set_color(1, Color(1, 1, 1, 0))
		p.color_ramp = ramp
	var q: PrimitiveMesh = QuadMesh.new() if soft else BoxMesh.new()
	q.set("size", Vector2.ONE * size if soft else Vector3.ONE * size)
	q.material = mat
	p.mesh = q
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	add_child(p)
	return p


func _puff(p: CPUParticles3D, at: Vector3) -> void:
	p.global_position = at
	p.restart()


func _sound(kind: String, at: Vector3) -> void:
	var path: String = (SOUNDS[kind] as Array)[_rng.randi() % (SOUNDS[kind] as Array).size()]
	if not ResourceLoader.exists(path):
		return
	var a: AudioStreamPlayer3D = _voice.get(kind)
	if a == null:
		a = AudioStreamPlayer3D.new()
		a.bus = "SFX"
		a.unit_size = 5.0
		a.max_distance = 45.0
		add_child(a)
		_voice[kind] = a
	a.stream = load(path)
	a.volume_db = SOUND_DB[kind]
	a.pitch_scale = _rng.randf_range(0.92, 1.08)
	a.global_position = at
	a.play()


## The lit sand's light on the men, whose fronts are turned from the sun like the depot's.
func _light(m: Node3D) -> void:
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if src == null:
				continue
			var mat := src.duplicate() as StandardMaterial3D
			mat.metallic = 0.0
			mat.emission_enabled = true
			mat.emission_texture = mat.albedo_texture
			mat.emission = Color(1.0, 0.88, 0.72)
			mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			mat.emission_energy_multiplier = SITE.BOUNCE
			mi.set_surface_override_material(i, mat)


# ---------------------------------------------------------------- the Reserve
## Standing at its door, [E] reads the placard (one line, no numbers). The prompt is only set and cleared on the way in and out, so it
## never fights a story beat's own prompt.
func _step_reserve() -> void:
	if _town == null or not SITE.reserve_drawn or not ("_player_pos" in _town):
		return
	var pp: Vector3 = _town.get("_player_pos")
	var spot: Vector3 = SITE.reserve_xform() * SITE.RESERVE_INSPECT
	var near: bool = Vector2(pp.x - spot.x, pp.z - spot.z).length() < RESERVE_REACH and pp.y < 2.0
	if near and _town.has_method("has_player_control") and not _town.has_player_control():
		near = false
	var hud: Node = _town.get("_hud") if "_hud" in _town else null
	if near != _prompt_shown and hud != null:
		hud.set_search_prompt(("Read the placard [E]" if TouchUi.keys_shown() else "Read the placard") if near else "")
		_prompt_shown = near
	if near and Input.is_action_just_pressed("interact"):
		inspect()


func inspect() -> void:
	inspected += 1
	var hud: Node = _town.get("_hud") if _town != null and "_hud" in _town else null
	if hud != null:
		hud.toast(RESERVE_LINE, 4.5)


# ---------------------------------------------------------------- frames
static func _upright(origin: Vector3, up: Vector3, across: Vector3) -> Transform3D:
	return SWING.upright(origin, up, across)


static func _w(p: Vector2) -> Vector3:
	return SITE.xform() * Vector3(p.x, 0.0, p.y)


static func _w_dir(v: Vector3) -> Vector3:
	return SITE.xform().basis * v


static func _xz(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)
