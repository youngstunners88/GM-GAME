class_name MinerShaftChamber
extends Node3D

## Emitted once the rig is running; carries the chosen payment mode.
signal rig_started(payment: String)
signal chamber_cleared(result: Dictionary)
## Emitted when the player's health hits zero. The run is over; no reward.
signal chamber_failed
## Emitted each time the player takes a hit; carries remaining health.
signal player_hit(remaining_health: int)

# --- Vest tuning (graybox; feel is tuned later, not law) ----------------------
## Seconds of encounter time that map to the full 100-day vest. Open question
## per the chamber brief — tuned by playtest, not derived from the protocol.
const VEST_SECONDS_FULL := 45.0
## Fraction of a day's vest lost per successful sabotage. A pressure knob, not
## a protocol number: the white paper has no concept of sabotage.
const SABOTAGE_VEST_PENALTY := 0.04

# --- Combat tuning (graybox) --------------------------------------------------
const START_HEALTH := 3
const START_AMMO := 12
const SHOT_RANGE := 18.0           # matches §3's "no sightline longer than 18m"
const BEAR_SPEED := 1.8            # metres/sec toward the rig
const BEAR_HP := 2
const BEAR_SABOTAGE_RANGE := 1.5   # distance from rig at which a bear sabotages
const BEAR_SABOTAGE_COOLDOWN := 2.0
const COVER_DAMAGE_IMMUNITY := true  # in cover, bear contact damages the rig, not you
const COVER_DEADZONE := 0.35        # stick pulled at least this far down = the keyboard's S / Move Down

const RIG_POSITION := Vector3(0.0, 0.0, 14.0)
const ENTRY_APRON_Z := 0.0

var _payment: String = ""
var _rig_started: bool = false
var _vest: float = 0.0             # 0..1; 1.0 == the full 100-day vest
var _resolved: bool = false        # guards double-resolve (rail #5)
var _health: int = START_HEALTH
var _ammo: int = START_AMMO
var _in_cover: bool = false
var _gold_principal: int = 0
var _diamonds_paid: int = 0
var _bears: Array = []             # [{z, hp, alive, cooldown}]
var _running: bool = false

@onready var _rig: Node3D = $Rig

const COL_BEAR_DEAD := Color(0.10, 0.10, 0.10)

var _visuals: Node3D = null
var _bear_meshes: Array = []
## Cached once — _sync_visuals() runs every frame per bear, and rebuilding the
## whole palette dictionary in that loop would be a per-frame allocation for a
## value that never changes.
var _bear_alive_color: Color = Color(0.16, 0.15, 0.18)

func _build_visuals() -> void:
	if _visuals and is_instance_valid(_visuals):
		_visuals.queue_free()
	_visuals = Node3D.new()
	_visuals.name = "Visuals"
	add_child(_visuals)
	_bear_meshes.clear()
	_bear_alive_color = Ep2Palette.table()["bandit"].albedo
	_apply_art()
	for b in _bears:
		var mi := MeshInstance3D.new()
		var caps := CapsuleMesh.new()
		caps.radius = 0.45
		caps.height = 1.8
		mi.mesh = caps
		# make_unique, NOT make: _sync_visuals() mutates albedo_color on death,
		# and a shared cached material would dim every bandit at once.
		mi.material_override = Ep2Palette.make_unique("bandit")
		mi.position = Vector3(0.0, 0.9, float(b["z"]))
		_visuals.add_child(mi)
		_bear_meshes.append(mi)

func _apply_art() -> void:
	var we := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we:
		we.environment = Ep2Palette.make_environment()
	var sun := get_node_or_null("Sun") as DirectionalLight3D
	if sun:
		var key := Ep2Palette.make_key_light()
		sun.light_color = key.light_color
		sun.light_energy = key.light_energy
		sun.shadow_enabled = key.shadow_enabled
		key.queue_free()

	for path in ["Floor", "WallWest", "WallEast"]:
		var mi := get_node_or_null(path) as MeshInstance3D
		if mi:
			mi.material_override = Ep2Palette.make("rock")
	var rig := get_node_or_null("Rig/RigMesh") as MeshInstance3D
	if rig:
		rig.material_override = Ep2Palette.make("wood_light")
	var lever := get_node_or_null("Rig/EarlyClaimLever") as MeshInstance3D
	if lever:
		# The Early Claim lever is the one thing in the room you can pull for
		# gold, so it wears gold — the value read of ref 3's nugget carts.
		lever.material_override = Ep2Palette.make("gold")
	for path in ["CoverA", "CoverB", "CoverC"]:
		var mi2 := get_node_or_null(path) as MeshInstance3D
		if mi2:
			mi2.material_override = Ep2Palette.make("crate")

	for spec in [Vector3(-5.2, 2.6, 2.0), Vector3(5.2, 2.6, 7.0), Vector3(-5.2, 2.6, 12.0)]:
		var lamp := Ep2Palette.make_lantern_light()
		lamp.position = spec
		_visuals.add_child(lamp)
		var bulb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.18
		sm.height = 0.36
		bulb.mesh = sm
		bulb.material_override = Ep2Palette.make("lantern")
		bulb.position = spec
		_visuals.add_child(bulb)


## Keep each bear mesh on its live z and dim it when killed. Cosmetic only.
func _sync_visuals() -> void:
	for i in mini(_bear_meshes.size(), _bears.size()):
		var mi: MeshInstance3D = _bear_meshes[i]
		if not is_instance_valid(mi):
			continue
		var b: Dictionary = _bears[i]
		mi.position.z = float(b["z"])
		mi.visible = true
		var m: StandardMaterial3D = mi.material_override
		if m:
			m.albedo_color = _bear_alive_color if b["alive"] else COL_BEAR_DEAD
		if not b["alive"]:
			mi.position.y = 0.25
			mi.rotation.x = deg_to_rad(90.0)

func _ready() -> void:
	if _rig:
		_rig.position = RIG_POSITION

func setup(gold_principal: int, bears: Array = [], diamonds_paid: int = 0) -> void:
	_gold_principal = max(0, gold_principal)
	_diamonds_paid = max(0, diamonds_paid)
	_bears.clear()
	for b in bears:
		_bears.append({
			"z": float(b.get("z", 0.0)),
			"hp": int(b.get("hp", BEAR_HP)),
			"alive": true,
			"cooldown": 0.0,
		})
	_payment = ""
	_rig_started = false
	_vest = 0.0
	_resolved = false
	_health = START_HEALTH
	_ammo = START_AMMO
	_in_cover = false
	_running = true
	_build_visuals()

func _physics_process(delta: float) -> void:
	if _running:
		_advance(delta)

## Split out so a headless test can step the sim deterministically without a
## real frame clock — identical contract to RunnerGraybox.step().
func step(delta: float) -> void:
	if _running:
		_advance(delta)

func _advance(delta: float) -> void:
	# The vest only accrues once the rig is actually started. Standing in the
	# chamber doing nothing must never earn GOLD.
	if _rig_started and not _resolved:
		_vest = minf(1.0, _vest + delta / VEST_SECONDS_FULL)

	_advance_bears(delta)
	_sync_visuals()

	# Full vest resolves the encounter on its own — hold-to-full is the
	# patient branch of the brief's risk/reward decision.
	if _rig_started and not _resolved and _vest >= 1.0:
		_resolve(false)

func _advance_bears(delta: float) -> void:
	for b in _bears:
		if not b["alive"]:
			continue
		b["cooldown"] = maxf(0.0, b["cooldown"] - delta)
		# Bears only mobilise once the rig is running — the brief's pressure
		# phase is triggered BY starting the vest, not by entering the room.
		if not _rig_started:
			continue
		var dist: float = RIG_POSITION.z - b["z"]
		if dist > BEAR_SABOTAGE_RANGE:
			b["z"] += BEAR_SPEED * delta
		elif b["cooldown"] <= 0.0:
			_sabotage(b)

## A bear that reaches the rig either damages the player, or — if the player
## is behind cover — attacks the rig's vest instead. Cover is therefore a real
## trade, not a free win: you stop losing health and start losing yield.
func _sabotage(b: Dictionary) -> void:
	b["cooldown"] = BEAR_SABOTAGE_COOLDOWN
	if _in_cover and COVER_DAMAGE_IMMUNITY:
		_vest = maxf(0.0, _vest - SABOTAGE_VEST_PENALTY)
		return
	_health -= 1
	player_hit.emit(_health)
	if _health <= 0:
		_health = 0
		_running = false
		if not _resolved:
			_resolved = true
			chamber_failed.emit()

# --- Player verbs -------------------------------------------------------------

## Start the miner. `payment` is "eth" or "eth_diamonds" — the brief's real
## protocol choice. No-op once started, so a mashed interact can't restart the
## vest or re-emit the signal.
func start_rig(payment: String = "eth") -> bool:
	if _rig_started or _resolved or not _running:
		return false
	if payment != "eth" and payment != "eth_diamonds":
		return false
	# Diamonds only count as paid when the player actually chose to spend them.
	if payment == "eth":
		_diamonds_paid = 0
	_payment = payment
	_rig_started = true
	rig_started.emit(payment)
	return true

## Fire at the nearest live bear within SHOT_RANGE of the rig line. Returns
## true if a shot was actually spent. Deterministic (nearest target, no RNG)
## so the headless gate can assert exact outcomes.
func shoot() -> bool:
	if not _running or _resolved or _ammo <= 0:
		return false
	_ammo -= 1
	var best: Dictionary = {}
	var best_dist: float = INF
	for b in _bears:
		if not b["alive"]:
			continue
		var d: float = absf(RIG_POSITION.z - b["z"])
		if d <= SHOT_RANGE and d < best_dist:
			best_dist = d
			best = b
	if best.is_empty():
		return true  # a miss still costs the round
	best["hp"] = int(best["hp"]) - 1
	if int(best["hp"]) <= 0:
		best["alive"] = false
	return true

func take_cover() -> void:
	_in_cover = true

func leave_cover() -> void:
	_in_cover = false

## The brief's Early Claim lever — always available once the rig runs. Takes
## partial GOLD now and forfeits the unvested remainder to the auction pool.
func early_claim() -> bool:
	if not _rig_started or _resolved or not _running:
		return false
	_resolve(true)
	return true

func set_move_input(direction: Vector2, _run: bool = false) -> void:
	if direction.y < -COVER_DEADZONE:
		take_cover()
	else:
		leave_cover()

func has_player_control() -> bool:
	return _running and not _resolved

## The post's view is fixed: a real mouse never captures the pointer and never looks around.
func wants_mouse_capture() -> bool:
	return false

## Called by the shared free-roam router on the JUMP verb. There is nothing to jump onto here.
func jump() -> bool:
	return false

## Called by the shared free-roam router on mouse look. The fixed post has none.
func look(_relative: Vector2) -> void:
	pass

# --- Resolution ---------------------------------------------------------------

func _resolve(early: bool) -> void:
	if _resolved:
		return
	_resolved = true
	_running = false
	var vest: float = clampf(_vest, 0.0, 1.0)
	# Linear 1%/day over the 100-day term: the fraction of the term served IS
	# the fraction of principal earned. floor() so rounding never mints GOLD
	# that the forfeit side isn't debited for.
	var awarded: int = int(floor(_gold_principal * vest))
	var forfeited: int = _gold_principal - awarded
	var burned: int = 0
	if _payment == "eth_diamonds" and _diamonds_paid > 0:
		burned = int(round(_diamonds_paid * _diamond_burn_pct()))
	chamber_cleared.emit({
		"gold_awarded": awarded,
		"gold_forfeited": forfeited,
		"diamonds_burned": burned,
		"vest_fraction": vest,
		"early": early,
	})

func _diamond_burn_pct() -> float:
	var gm: Node = get_node_or_null("/root/GoldMineSystem")
	if gm == null:
		return 0.20
	return float(gm.DIAMOND_BURN_PCT)

# --- Getters (headless assertions read these) ---------------------------------
func get_vest() -> float: return _vest
func get_health() -> int: return _health
func get_ammo() -> int: return _ammo
func is_rig_started() -> bool: return _rig_started
func is_resolved() -> bool: return _resolved
func is_running() -> bool: return _running
func is_in_cover() -> bool: return _in_cover
func get_payment() -> String: return _payment
func get_live_bear_count() -> int:
	var n: int = 0
	for b in _bears:
		if b["alive"]:
			n += 1
	return n
func get_bear_z(i: int) -> float:
	return float(_bears[i]["z"]) if i >= 0 and i < _bears.size() else 0.0
