class_name Ep2SaloonDarts
extends Node3D
## The BONDS dart board on the saloon's right wall: each wedge is one bond of the Bond Market. The barman sells the darts; a turn is
## three throws from the brass line, scored on the slate. This node's frame: origin on the wall behind the bull, +z toward the thrower,
## +x to his right, +y up. The room (GoldTownChamber) owns the camera, the input and the purse.

const KIT := Ep2Extras.DARTS_KIT
const ART := Ep2Extras.DARTS_ART
const FEATHER := "res://src/episode2/extras/town/darts/dart_feather.png"
const PRICE_BTC := 1.0 / 28.0
const PRICE_TEXT := "1/28 BTC"
const DARTS := 3

const WALL_AT := Vector3(5.85, 1.73, -5.0)       # saloon-local: the wall's inside face, the bull's height, between the two side windows
const YAW := -PI * 0.5
const FACE_Z := 0.050                            # the playing face stands this far off the wall (build_darts_kit.py)
const BOSS_Z := 0.062                            # ...and the BONDS boss in the middle this far
const RIM_Z := 0.066                             # ...and the carved frame
const OCHE := 2.37                               # m from the playing face to the throwing line
const REACH_Z := Vector2(1.2, 3.6)               # how far out from the wall, and how far to either side, he can step up from
const REACH_X := 0.95

## Rings in artwork pixels (measured on the board picture); PX is one of those pixels in metres.
const PX := 0.55 / 619.0
const R_BULL := 192.0
const R_TRIPLE := Vector2(280.0, 303.0)
const R_DOUBLE := Vector2(495.0, 522.0)
const R_RIM := 619.0
const BULL_POINTS := 50
const BOND_POINTS := 10
const STAR_POINTS := 25

## The 18 wedges clockwise from the top: [bond, what it pairs]. A star wedge is no bond, only points.
const WEDGES: Array = [["GOLD", "ETH + GOLD"], ["STAR", ""], ["HORIZON", "ETH + HORIZON"], ["XAUT", "ETH + XAUT"], ["WBTC", "ETH + WBTC"],
	["DIAMONDS", "ETH + DIAMONDS"], ["BLAZE", "ETH + BLAZE"], ["TITANX", "ETH + TITANX"], ["X28", "ETH + X28"], ["H420", "ETH + H420"],
	["DRAGONX", "ETH + DRAGONX"], ["SMOKE", "ETH + SMOKE"], ["LOUNGE", "ETH + LOUNGE"], ["USDC", "ETH + USDC"], ["USDX", "ETH + USDX"],
	["AURYN", "ETH + AU"], ["ORX", "ETH + ORX"], ["STAR", ""]]
const BOND_COUNT := 16

enum Phase { IDLE, STEP_UP, AIM, WIND_UP, FLY, SHOW, WALK_UP, PULL, WALK_BACK }
const STEP_S := 0.7
const WIND_S := 0.22
const FLY_S := 0.24
const SHOW_S := 1.7
const WALK_S := 1.1
const PULL_S := 0.9
const PULL_STAND := 0.75                         # m off the face when he pulls his darts
const AIM_YAW := 0.29                            # rad either side of the bull the aim may go (the windows are outside it)
const AIM_PITCH := 0.30
const SWAY := Vector2(0.021, 0.017)              # rad: how far a relaxed arm wanders
const STEADY_S := 2.2                            # s he can hold his breath before the arm tires
const FOV := 40.0
const FIT_DEG := 30.0                            # the board and a margin must fit this width on a narrow (portrait) screen
const DART_SIZE := 1.6                          # the modelled dart, enlarged so its feathers read from the line
const DART_TILT := 0.32                          # rad: the tail hangs a little below the point

signal landed(hit: Dictionary)
signal turn_over(total: int)

var phase: Phase = Phase.IDLE
var steady: float = 0.0                          # 0..1: how steady the arm is now
var throws: Array[Dictionary] = []               # this turn's hits
var turns: int = 0
var last_hit: Dictionary = {}
var sfx: Callable = Callable()                   # (id) -> void, the room's sound player
var _t: float = 0.0
var _clock: float = 0.0
var _aim := Vector2.ZERO                         # yaw / pitch off the line to the bull
var _want_steady: bool = false
var _breath: float = STEADY_S
var _from: Vector3 = Vector3.ZERO                # where a walk started (this node's frame)
var _locked := Vector2.ZERO
var _fly_from: Vector3 = Vector3.ZERO
var _fly_to: Vector3 = Vector3.ZERO
var _leaving: bool = false
var _pulled: int = 0
var _retry: float = 0.0
var _dart_src: MeshInstance3D = null
var _stuck: Array[Node3D] = []
var _flying: Node3D = null
var _hand: Node3D = null                         # his glove and the dart in it, on the camera
var _hand_dart: Node3D = null
var _slate: Label3D = null


static func build(parent: Node3D) -> Ep2SaloonDarts:
	var n := Ep2SaloonDarts.new()
	n.name = "SaloonDarts"
	n.transform = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Saloon")) * Transform3D(Basis(Vector3.UP, YAW), WALL_AT)
	parent.add_child(n)
	n._dress()
	return n


## The board is on the wall and playable (its art is in the streamed pack).
func is_ready() -> bool:
	return _dart_src != null


func active() -> bool:
	return phase != Phase.IDLE


func _dress() -> void:
	if _dart_src != null or not Ep2Extras.has(KIT) or not Ep2Extras.has(ART):
		return
	var kit: Node3D = (load(KIT) as PackedScene).instantiate() as Node3D
	var board: MeshInstance3D = _piece(kit, "Darts_Board")
	var face := StandardMaterial3D.new()
	face.resource_name = "BondsFace"
	face.albedo_texture = load(ART) as Texture2D
	face.roughness = 0.72
	face.metallic_specular = 0.35
	face.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	face.emission_enabled = true                   # a little of its own light: the saloon's lamps hang on the far side of the room
	face.emission_texture = face.albedo_texture
	face.emission_energy_multiplier = 0.22
	for i in board.mesh.get_surface_count():
		if board.mesh.surface_get_material(i).resource_name == "FaceArt":
			board.set_surface_override_material(i, face)
	add_child(board)
	var slate: MeshInstance3D = _piece(kit, "Darts_Slate")
	slate.position = Vector3(-0.92, 0.0, 0.0)
	add_child(slate)
	_slate = Label3D.new()
	_slate.name = "Chalk"
	_slate.font_size = 64
	_slate.pixel_size = 0.00066
	_slate.modulate = Color(0.93, 0.92, 0.86, 0.92)
	_slate.outline_size = 0
	_slate.line_spacing = 6.0
	_slate.position = Vector3(0.0, 0.0, 0.018)
	slate.add_child(_slate)
	var oche: MeshInstance3D = _piece(kit, "Darts_Oche")
	oche.position = Vector3(0.0, Ep2GoldTown.KIT_FLOOR - WALL_AT.y, FACE_Z + OCHE - 0.16)      # his toes behind it, his eye over his toes
	add_child(oche)
	_dart_src = _piece(kit, "Darts_Dart")
	for i in _dart_src.mesh.get_surface_count():
		var m := _dart_src.mesh.surface_get_material(i) as StandardMaterial3D
		if m.resource_name.begins_with("DartFeather"):
			_dart_src.set_surface_override_material(i, _feather(0.45))      # bright enough to find against the picture from the line
	kit.free()
	_write_slate()


## A dart's feather vanes. `glow` is a little light of their own.
static func _feather(glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = "DartFeather"
	m.albedo_texture = load(FEATHER) as Texture2D
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	m.metallic_specular = 0.2
	if glow > 0.0:
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = glow
	return m


static func _piece(kit: Node3D, piece: String) -> MeshInstance3D:
	var n := kit.find_child(piece, true, false) as MeshInstance3D
	n.get_parent().remove_child(n)
	n.owner = null
	n.transform = Transform3D.IDENTITY
	return n


## The barman's box of darts, for the bar (null until the pack is in).
static func box_model() -> Node3D:
	if not Ep2Extras.has(KIT):
		return null
	var kit: Node3D = (load(KIT) as PackedScene).instantiate() as Node3D
	var n: Node3D = _piece(kit, "Darts_Box")
	kit.free()
	return n


func _exit_tree() -> void:
	if is_instance_valid(_dart_src) and _dart_src.get_parent() == null:
		_dart_src.queue_free()


# --- the rules -------------------------------------------------------------------------------------------------------------------

## What a dart at `p` (metres from the bull, x right, y up) scores: {"kind": "bull" | "bond" | "star" | "miss", "bond", "pair", "ring", "points"}.
static func score_at(p: Vector2) -> Dictionary:
	var r: float = p.length() / PX
	if r > R_DOUBLE.y:
		return {"kind": "miss", "bond": "", "pair": "", "ring": 0, "points": 0}
	if r <= R_BULL:
		return {"kind": "bull", "bond": "", "pair": "", "ring": 1, "points": BULL_POINTS}
	var w: Array = WEDGES[wrapi(roundi(atan2(p.x, p.y) / (TAU / WEDGES.size())), 0, WEDGES.size())]
	var ring: int = 3 if r >= R_TRIPLE.x and r <= R_TRIPLE.y else (2 if r >= R_DOUBLE.x else 1)
	var star: bool = w[0] == "STAR"
	return {"kind": "star" if star else "bond", "bond": "" if star else str(w[0]), "pair": str(w[1]), "ring": ring,
		"points": (STAR_POINTS if star else BOND_POINTS) * ring}


## The hit in words, for the screen.
static func call_out(hit: Dictionary) -> String:
	var times: String = ["", "", "DOUBLE ", "TRIPLE "][int(hit["ring"])]
	match str(hit["kind"]):
		"bull":
			return "BONDS! BULLSEYE - %d" % int(hit["points"])
		"star":
			return "%sSTAR - %d" % [times, int(hit["points"])]
		"bond":
			return "%s%s BOND - %d\n%s" % [times, str(hit["bond"]), int(hit["points"]), str(hit["pair"])]
	return "OFF THE BOARD"


func turn_total() -> int:
	var total: int = 0
	for h in throws:
		total += int(h["points"])
	return total


# --- stepping up, aiming, throwing ------------------------------------------------------------------------------------------------

## He is close enough to the throwing line to step up to it.
func in_reach(player: Vector3) -> bool:
	if not is_ready() or active():
		return false
	var p: Vector3 = transform.affine_inverse() * player
	return absf(p.x) < REACH_X and p.z > REACH_Z.x and p.z < REACH_Z.y and p.y < 0.0


func step_up(player: Vector3) -> bool:
	if not in_reach(player):
		return false
	_from = transform.affine_inverse() * player
	_aim = Vector2(0.0, -0.10)
	_leaving = false
	_begin_turn()
	_enter(Phase.STEP_UP)
	return true


func _begin_turn() -> void:
	throws.clear()
	_breath = STEADY_S
	_write_slate()


## [E] at the line: he is done. Any darts in the board come out first.
func leave() -> void:
	if phase != Phase.AIM:
		_leaving = active()
		return
	if _stuck.is_empty():
		_stop()
		return
	_leaving = true
	_from = _oche_at()
	_enter(Phase.WALK_UP)


## Something else needs him now (the law, a scripted move): the game stops where it is.
func abort() -> void:
	if not active():
		return
	for d in _stuck:
		d.queue_free()
	_stuck.clear()
	if _flying != null:
		_flying.queue_free()
		_flying = null
	_stop()


func _stop() -> void:
	phase = Phase.IDLE
	_leaving = false
	_want_steady = false
	steady = 0.0
	if _hand != null:
		_hand.visible = false


func aim_by(relative: Vector2, k: float) -> void:
	if phase in [Phase.AIM, Phase.STEP_UP]:
		_aim = Vector2(clampf(_aim.x + relative.x * k, -AIM_YAW, AIM_YAW), clampf(_aim.y - relative.y * k, -AIM_PITCH, AIM_PITCH))


func hold_steady(on: bool) -> void:
	_want_steady = on and active()


## Let one go at whatever is under the sight.
func throw_dart() -> bool:
	if phase != Phase.AIM or throws.size() >= DARTS:
		return false
	_locked = aim_now()
	_enter(Phase.WIND_UP)
	return true


## Where the arm points now, off the line to the bull (yaw to the right, pitch up): his aim plus the sway of the arm.
func aim_now() -> Vector2:
	if phase in [Phase.WIND_UP, Phase.FLY]:
		return _locked
	var k: float = lerpf(1.0, 0.16, steady) * (1.0 + 0.6 * clampf(1.0 - _breath / STEADY_S, 0.0, 1.0) * (1.0 - steady))
	return _aim + Vector2(SWAY.x * (0.7 * sin(_clock * 1.13) + 0.3 * sin(_clock * 2.71 + 0.8)),
		SWAY.y * (0.7 * sin(_clock * 1.61 + 1.9) + 0.3 * sin(_clock * 3.07))) * k


## The view direction for `aim` from `eye`, in this node's frame.
static func _ray(eye: Vector3, aim: Vector2) -> Vector3:
	var to_bull: Vector3 = Vector3(0.0, 0.0, FACE_Z) - eye
	var yaw: float = atan2(to_bull.x, -to_bull.z) + aim.x
	var pitch: float = atan2(to_bull.y, Vector2(to_bull.x, to_bull.z).length()) + aim.y
	return Vector3(sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))


## Where a dart thrown along `aim` from `eye` strikes, on the board's own relief or the wall round it (this node's frame).
static func strike(eye: Vector3, aim: Vector2) -> Vector3:
	var d: Vector3 = _ray(eye, aim)
	var p: Vector3 = Vector3.ZERO
	for z in [BOSS_Z, RIM_Z, FACE_Z, 0.0]:
		p = eye + d * ((z - eye.z) / d.z)
		var r: float = Vector2(p.x, p.y).length() / PX
		if (z == BOSS_Z and r <= R_BULL) or (z == RIM_Z and r > R_DOUBLE.y and r <= R_RIM) or (z == FACE_Z and r > R_BULL and r <= R_DOUBLE.y):
			return p
	return p


## The camera's transform while he plays; `eye` is his eye (both in the room's space, like this node's own transform).
func view_xform(eye: Vector3) -> Transform3D:
	var e: Vector3 = transform.affine_inverse() * eye
	var a: Vector2 = aim_now()
	return transform * Transform3D(Basis.looking_at(_ray(e, a), Vector3.UP), e)


## This frame's field of view: opened out while he walks up to pull his darts.
func fov_now(aspect: float) -> float:
	var up: float = 0.0
	match phase:
		Phase.WALK_UP:
			up = smoothstep(0.0, 1.0, _t / WALK_S)
		Phase.PULL:
			up = 1.0
		Phase.WALK_BACK:
			up = 1.0 - smoothstep(0.0, 1.0, _t / WALK_S)
	return lerpf(view_fov(aspect), maxf(view_fov(aspect), 66.0), up)


## The vertical field of view that shows the board whatever the screen's shape.
static func view_fov(aspect: float) -> float:
	return maxf(FOV, rad_to_deg(2.0 * atan(tan(deg_to_rad(FIT_DEG) * 0.5) / maxf(aspect, 0.2))))


func view_k() -> float:
	return smoothstep(0.0, 1.0, clampf(_t / STEP_S, 0.0, 1.0)) if phase == Phase.STEP_UP else 1.0


func _oche_at() -> Vector3:
	return Vector3(0.0, _from.y, FACE_Z + OCHE)


## Where he stands this frame (the room's space, at the height he came in at).
func stand_at() -> Vector3:
	var a: Vector3 = _oche_at()
	var near := Vector3(0.0, _from.y, FACE_Z + PULL_STAND)
	match phase:
		Phase.STEP_UP:
			a = _from.lerp(a, view_k())
		Phase.WALK_UP:
			a = a.lerp(near, smoothstep(0.0, 1.0, _t / WALK_S))
		Phase.PULL:
			a = near
		Phase.WALK_BACK:
			a = near.lerp(a, smoothstep(0.0, 1.0, _t / WALK_S))
	return transform * a


func walking() -> bool:
	return phase in [Phase.STEP_UP, Phase.WALK_UP, Phase.WALK_BACK]


func _enter(p: Phase) -> void:
	phase = p
	_t = 0.0


## One frame. `camera` carries his hand; its position is the eye a throw is aimed from.
func step(delta: float, camera: Camera3D) -> void:
	if not is_ready():
		_retry -= delta
		if _retry <= 0.0:
			_retry = 0.5
			_dress()
		return
	if phase == Phase.IDLE:
		return
	_t += delta
	_clock += delta
	var holding: bool = _want_steady and phase == Phase.AIM and _breath > 0.0
	_breath = clampf(_breath + (-delta if holding else delta * 0.7), 0.0, STEADY_S)
	if _breath == 0.0:
		_want_steady = false                       # out of breath: he must let go and hold again
	steady = move_toward(steady, 1.0 if holding else 0.0, delta * 4.0)
	match phase:
		Phase.STEP_UP:
			if _t >= STEP_S:
				_enter(Phase.AIM)
		Phase.WIND_UP:
			if _t >= WIND_S:
				_release(camera)
		Phase.FLY:
			var k: float = clampf(_t / FLY_S, 0.0, 1.0)
			var at: Vector3 = _fly_from.lerp(_fly_to, k) + Vector3.UP * 0.16 * k * (1.0 - k)
			var slope: float = (_fly_to.y - _fly_from.y + 0.16 * (1.0 - 2.0 * k)) / maxf(_fly_from.z - _fly_to.z, 0.1)
			_flying.transform = Transform3D(Basis(Vector3.RIGHT, atan(slope)).scaled(Vector3.ONE * DART_SIZE), at)
			if k >= 1.0:
				_land()
		Phase.SHOW:
			if _t >= SHOW_S:
				_from = _oche_at()
				_enter(Phase.WALK_UP)
		Phase.WALK_UP:
			if _t >= WALK_S:
				_pulled = 0
				_enter(Phase.PULL)
		Phase.PULL:
			if _pulled < _stuck.size() and _t >= PULL_S * float(_pulled + 1) / float(_stuck.size() + 1):
				_stuck[_pulled].visible = false
				_pulled += 1
				_sound("dart_pull")
			if _t >= PULL_S:
				for d in _stuck:
					d.queue_free()
				_stuck.clear()
				_enter(Phase.WALK_BACK)
		Phase.WALK_BACK:
			if _t >= WALK_S:
				if _leaving:
					_stop()
				else:
					_begin_turn()
					_enter(Phase.AIM)
	_quiver()
	_pose_hand(camera)


func _release(camera: Camera3D) -> void:
	var inv: Transform3D = transform.affine_inverse()
	var eye: Vector3 = inv * camera.position
	_fly_to = strike(eye, _locked)
	var away: Basis = Basis.looking_at(_ray(eye, _locked), Vector3.UP)
	_fly_from = eye + away * Vector3(0.11, -0.03, -0.45)
	_flying = _dart_src.duplicate() as Node3D
	_flying.name = "Dart%d" % throws.size()
	add_child(_flying)
	_flying.position = _fly_from
	_flying.scale = Vector3.ONE * DART_SIZE
	_enter(Phase.FLY)
	_sound("dart_throw")


func _land() -> void:
	# the point goes 12 mm in; the tail hangs, and leans the way the dart came
	var lean: float = clampf((_fly_from.x - _fly_to.x) * 0.25, -0.12, 0.12)
	_flying.transform = Transform3D((Basis(Vector3.RIGHT, DART_TILT) * Basis(Vector3.UP, lean)).scaled(Vector3.ONE * DART_SIZE), _fly_to - Vector3(0.0, 0.0, 0.012))
	_flying.set_meta("rest", _flying.transform)
	_stuck.append(_flying)
	_flying = null
	last_hit = score_at(Vector2(_fly_to.x, _fly_to.y))
	last_hit["at"] = Vector2(_fly_to.x, _fly_to.y)
	throws.append(last_hit)
	_sound("dart_thunk")
	last_hit["new_bond"] = last_hit["kind"] == "bond" and str(last_hit["bond"]) not in GameManager.darts_bonds
	GameManager.record_dart(str(last_hit["bond"]))
	var done: bool = throws.size() >= DARTS
	if done:
		turns += 1
		GameManager.record_dart_turn(turn_total())
	_write_slate()
	_enter(Phase.SHOW if done else Phase.AIM)
	landed.emit(last_hit)
	if done:
		turn_over.emit(turn_total())


## The dart that has just struck shivers and settles.
func _quiver() -> void:
	if _stuck.is_empty() or not phase in [Phase.AIM, Phase.SHOW, Phase.WIND_UP] or _t > 0.6:
		return
	var d: Node3D = _stuck.back()
	var rest: Transform3D = d.get_meta("rest")
	d.transform = rest * Transform3D(Basis(Vector3.RIGHT, 0.09 * sin(_t * 62.0) * exp(-_t * 9.0)), Vector3.ZERO)


func _sound(id: String) -> void:
	if sfx.is_valid():
		sfx.call(id)


func _write_slate() -> void:
	if _slate == null:
		return
	var rows: String = "BOND DARTS\n"
	for i in DARTS:
		rows += "%d .... %s\n" % [i + 1, str(int(throws[i]["points"])) if i < throws.size() else "-"]
	rows += "TOTAL %d\nBEST %d\nBONDS %d / %d" % [turn_total(), GameManager.darts_best, GameManager.darts_bonds.size(), BOND_COUNT]
	_slate.text = rows


func slate_text() -> String:
	return _slate.text if _slate != null else ""


# --- his hand -----------------------------------------------------------------------------------------------------------------------

const HAND_REST := Vector3(0.17, -0.10, -0.55)
const HAND_BACK := Vector3(0.16, -0.06, -0.40)
const HAND_OUT := Vector3(0.14, -0.11, -0.72)
const HAND_SIZE := 0.5
const HELD_SIZE := 1.2
const HAND_ARM := Vector3(0.30, -0.55, 1.0)          # the forearm runs back and down from the pinch
const HAND_PINCH := Vector3(-0.17, 0.385, 0.0)       # the glove's own frame: between his thumb and first finger (the hand's origin here)
const ARM_LONG := 1.8                                # glove metres: past the edge of the frame through the whole throw

func _build_hand(camera: Camera3D) -> void:
	_hand = Node3D.new()
	_hand.name = "DartHand"
	camera.add_child(_hand)
	_hand_dart = _dart_src.duplicate() as Node3D
	_hand_dart.name = "HeldDart"
	for i in _dart_src.get_surface_override_material_count():
		if _dart_src.mesh.surface_get_material(i).resource_name.begins_with("DartFeather"):
			(_hand_dart as MeshInstance3D).set_surface_override_material(i, _feather(0.0))       # this close, the room lights it
	_hand.add_child(_hand_dart)
	if not Ep2Extras.has(Ep2Extras.GUN_HAND):
		return
	var glove: Node3D = Ep2LilBluntArms.glove(false)
	glove.scale = Vector3.ONE * HAND_SIZE
	_hand.add_child(glove)
	Ep2ArmoryGunView._regrip(glove, Vector3.ZERO, HAND_ARM.normalized(), Vector3(-1.0, 0.45, 0.0))   # the back of his hand up, thumb and finger to the left
	glove.position -= glove.transform.basis * (HAND_PINCH - Ep2ArmoryGunView.HAND_FIST)
	var eye: Vector3 = (Transform3D(Basis(), HAND_REST) * glove.transform).affine_inverse() * Vector3.ZERO
	Ep2LilBluntArms.mend_finger(glove, false)
	Ep2LilBluntArms.grow_forearm(glove, false, eye - Ep2LilBluntArms.mouth(false), ARM_LONG, Ep2ArmoryGunView.HAND_FOREARM)
	for vi in glove.find_children("*", "VisualInstance3D", true, false):
		(vi as VisualInstance3D).layers = 1 | Ep2Viewmodel.VM_LIGHT_LAYER      # lit by the same key light as his hands on a gun


## Build his throwing hand ahead of the first throw, out of sight.
func ready_hand(camera: Camera3D) -> void:
	if _hand == null and _dart_src != null:
		_build_hand(camera)
		_hand.visible = false


func _pose_hand(camera: Camera3D) -> void:
	if camera == null:
		return
	if _hand == null:
		_build_hand(camera)
	var left: int = DARTS - throws.size()
	_hand.visible = phase in [Phase.STEP_UP, Phase.AIM, Phase.WIND_UP, Phase.FLY] and (left > 0 or phase == Phase.FLY)
	_hand_dart.visible = phase != Phase.FLY
	var at: Vector3 = HAND_REST
	match phase:
		Phase.STEP_UP:
			at = HAND_REST + Vector3(0.0, -0.35 * (1.0 - view_k()), 0.0)
		Phase.AIM:
			at = HAND_REST.lerp(HAND_REST + Vector3(-0.02, 0.02, 0.0), steady)
			if not throws.is_empty():
				at.y -= 0.30 * (1.0 - smoothstep(0.0, 0.45, _t))       # the next dart comes up from his other hand
		Phase.WIND_UP:
			at = HAND_REST.lerp(HAND_BACK, smoothstep(0.0, WIND_S, _t))
		Phase.FLY:
			at = HAND_BACK.lerp(HAND_OUT, ease(clampf(_t / (FLY_S * 0.5), 0.0, 1.0), 0.4))
	_hand.position = at
	_hand.rotation = Vector3(0.10 if phase == Phase.WIND_UP else (-0.25 if phase == Phase.FLY else 0.0), 0.0, 0.0)
	_hand_dart.transform = Transform3D(Basis(Vector3.RIGHT, 0.10).scaled(Vector3.ONE * HELD_SIZE), Vector3(0.0, 0.0, -0.075 * HELD_SIZE))
