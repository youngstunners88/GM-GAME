extends BossBase

const BOSS_ID := "crystal"
const ORB := preload("res://src/boss/boss_projectile.tscn")
## On-screen body size. Mirrored by distributor.tscn's RectangleShape2D.
const BODY := 240.0

enum Phase { PATROL, GRAVITY_TELL, HOARD_GRAVITY, SHARD_THROW, VULNERABLE, SWOOP_TELL, SWOOP }

## Hurt shape in local space (origin top-left). The Hitbox node stays at the
## origin; only its shape is offset.
const HURTBOX_SIZE := Vector2(155.0, 171.0)
const HURTBOX_CENTER := Vector2(119.0, 116.0)

@export var patrol_speed: float = 80.0
@export var throw_cooldown: float = 1.5
@export var vulnerable_time: float = 1.2

@export var pull_speed: float = 130.0
@export var pull_radius: float = 420.0
## Weakest pull at the field's edge, as a fraction of full strength.
const PULL_EDGE_FRACTION := 0.6

var current_phase_state: Phase = Phase.PATROL
## Positive so he chases for a beat before his first action.
var throw_timer: float = 2.2
var state_timer: float = 0.0
var direction: float = 1.0
## Counts actions so the pull and the volley ALTERNATE instead of one attack
## on repeat.
var _cycles: int = 0
var _tell_duration: float = 0.65

var _volley_id: int = 0
var _volley_size: int = 0
var _volley_redirected: int = 0
## Redirect damage taken this volley; capped so one volley cannot burst him.
var _volley_damage: int = 0
const MAX_REDIRECT_DAMAGE_PER_VOLLEY := 1

## --- Token-gated spectacle (read once at fight start, never re-read) ---
var _has_diamonds: bool = false   # Prism Pools — sparkle anchors + louder tell
var _has_gold: bool = false       # Gold Ballast — resist the pull
var _has_smoke: bool = false      # Haze Softener — Blaze slows incoming orbs
var _prisms: Array[Node2D] = []

var _phase_tint: Color = Color(1, 1, 1, 1)

var _disc: Polygon2D

## Assigned, NOT redeclared: EnemyBase already owns `sprite`, and shadowing
## it is a parse error that leaves this entire script unattached.
@onready var boss_sprite: BossSprite = $ColorRect
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var hitbox: Area2D = $Hitbox
@onready var hitbox_shape: CollisionShape2D = $Hitbox/CollisionShape2D

func _ready() -> void:
	max_health = 16
	health = 16
	phase_thresholds = [11, 5]
	add_to_group("enemy")
	add_to_group("boss")
	boss_sprite.color = Color(0.3, 0.2, 0.6, 1.0)
	boss_sprite.size = Vector2(BODY, BODY)
	collision.position = Vector2(BODY / 2.0, BODY / 2.0)
	_build_diamond_surfboard()
	var hurt_shape := RectangleShape2D.new()
	hurt_shape.size = HURTBOX_SIZE
	hitbox_shape.shape = hurt_shape
	hitbox_shape.position = HURTBOX_CENTER
	hitbox.body_entered.connect(_on_hitbox_body_entered)
	hitbox.area_entered.connect(_on_hitbox_area_entered)
	hitbox.monitoring = true
	hitbox.monitorable = false
	boss_display_name = "The Distributor"
	throw_timer = 2.2
	_setup_health_bar()
	BossVoiceSystem.set_active(self, BOSS_ID)
	BossVoiceSystem.say(self, BOSS_ID, "intro", true)
	# Spectacle gates — real balances, read once at fight start.
	_has_diamonds = Web3Bridge.holds("diamonds")
	_has_gold = Web3Bridge.holds("goldmine")
	_has_smoke = Web3Bridge.holds("smoke")
	if _has_diamonds:
		_spawn_prism_pools()

## A mid-fight scene change frees him without die(); release the voice system.
func _exit_tree() -> void:
	BossVoiceSystem.clear_active()

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	throw_timer -= delta
	state_timer -= delta

	match current_phase_state:
		Phase.PATROL:
			_hover_pursue(delta, 1.0)
			if throw_timer <= 0.0:
				match _cycles % 4:
					0:
						_throw_crystal_shards()
					1:
						_begin_swoop_tell()
					2:
						_begin_gravity_tell()
					_:
						_throw_shards()
				_cycles += 1

		Phase.GRAVITY_TELL:
			_hover_pursue(delta, 0.62)
			queue_redraw()
			if state_timer <= 0.0:
				_begin_hoard_gravity()

		Phase.HOARD_GRAVITY:
			_hover_pursue(delta, 0.55)
			_apply_pull(delta)
			queue_redraw()
			if state_timer <= 0.0:
				# Phase 2+: he fires the instant the field drops, so escaping
				# the pull and immediately dodging a volley is the real test.
				if current_phase >= 2:
					_throw_shards()
				else:
					current_phase_state = Phase.PATROL
					throw_timer = _cadence()
					queue_redraw()

		Phase.SHARD_THROW:
			# Keeps closing while he throws, just slower.
			_hover_pursue(delta, 0.70)
			if state_timer <= 0.0:
				_begin_vulnerable()

		Phase.SWOOP_TELL:
			_hover_brake(delta)
			_aim_swoop()
			boss_sprite.modulate = (Color(2.2, 0.7, 0.7, 1.0)
				if fmod(state_timer, 0.16) < 0.08 else _phase_tint)
			queue_redraw()
			if state_timer <= 0.0:
				_begin_swoop()

		Phase.SWOOP:
			_swoop_step(delta)
			if state_timer <= 0.0:
				_end_swoop()

		Phase.VULNERABLE:
			_hover_pursue(delta, 0.0, VULNERABLE_DRIFT)
			boss_sprite.modulate = (Color(0.75, 1.15, 1.35, 1.0)
				if fmod(state_timer, 0.34) < 0.17 else _phase_tint)
			if state_timer <= 0.0:
				_end_vulnerable()

const HOVER_ACCEL: float = 1600.0
const LOCK_COOLDOWN: float = 0.9
const LOCK_ARM_OVERLAP: float = 96.0
var _climb_locked: bool = false
var _lock_cd: float = 0.0

const STANDOFF_X: float = 60.0
const STALK_WEAVE_AMP: float = 70.0
const STALK_WEAVE_RATE: float = 1.35
var _stalk_t: float = 0.0
var _standoff_side: float = 0.0
const STANDOFF_FLIP_DEADZONE: float = 24.0
const SURGE_INTERVAL: float = 1.8
const SURGE_DURATION: float = 0.65
const SURGE_CLOSE_FACTOR: float = 0.0  ## he lunges to the player's own x during a surge
const SURGE_SPEED_MULT: float = 1.6
const SURGE_DIVE_ABOVE: float = 150.0
var _surge_t: float = 0.0
var _surge_active: bool = false
const HOVER_MAX: float = 380.0
const HOVER_CLEARANCE: float = 55.0
## Ride height measured from the player to the body's CENTRE, so the drawn gap
## under his board is the same 60px regardless of where this node's origin is.
const HOVER_ABOVE: float = BODY / 2.0 + HOVER_CLEARANCE
## He must be this far clear of the player's head before he moves sideways at
## all — see the climb rule in _hover_pursue.
const CLIMB_CLEAR_MARGIN: float = 60.0
const CLIMB_SPEED: float = 400.0
const PULL_FLOOR_MARGIN: float = 72.0

const MIN_PURSUE_SPEED: float = 380.0

var arena_min: Vector2 = Vector2.ZERO
var arena_max: Vector2 = Vector2.ZERO

## Centre of the boss's body in world space. The body box runs from this node's
## origin to +BODY, so the centre is half a body along both axes.
func hit_centre() -> Vector2:
	return global_position + Vector2(BODY / 2.0, BODY / 2.0)

## Cadence between actions, tightening per phase.
func _cadence() -> float:
	return maxf(1.2, throw_cooldown - 0.4 * (current_phase - 1))

## Speed he keeps while vulnerable: under a sprint, so he keeps closing in
## but a running player can still hold distance and shoot.
const VULNERABLE_DRIFT: float = 200.0

func _hover_pursue(delta: float, speed_scale: float = 1.0,
		min_speed: float = MIN_PURSUE_SPEED) -> void:
	var p := get_tree().get_first_node_in_group("player")
	if p:
		var dx_now: float = hit_centre().x - p.global_position.x
		if absf(dx_now) > STANDOFF_FLIP_DEADZONE:
			_standoff_side = signf(dx_now)
		if _standoff_side == 0.0:
			_standoff_side = 1.0
		_stalk_t += delta
		var breathe: float = sin(_stalk_t * STALK_WEAVE_RATE) * STALK_WEAVE_AMP
		var standoff_now: float = STANDOFF_X + breathe
		_surge_t += delta
		if not _surge_active and _surge_t >= SURGE_INTERVAL:
			_surge_active = true
			_surge_t = 0.0
		var above_now: float = HOVER_ABOVE
		if _surge_active:
			standoff_now = STANDOFF_X * SURGE_CLOSE_FACTOR
			above_now = SURGE_DIVE_ABOVE
			if _surge_t >= SURGE_DURATION:
				_surge_active = false
				_surge_t = 0.0
		var target: Vector2 = p.global_position + Vector2(
			_standoff_side * standoff_now, -above_now)
		var to: Vector2 = target - hit_centre()
		var centre: Vector2 = hit_centre()
		var body_bottom: float = centre.y + BODY / 2.0
		var too_low: bool = body_bottom > p.global_position.y - CLIMB_CLEAR_MARGIN
		_lock_cd = maxf(0.0, _lock_cd - delta)
		var raw_lock: bool = too_low and absf(centre.x - p.global_position.x) < BODY * 0.6
		var imminent: bool = raw_lock and absf(centre.x - p.global_position.x) < LOCK_ARM_OVERLAP
		if _climb_locked:
			if not raw_lock:
				_climb_locked = false
				_lock_cd = LOCK_COOLDOWN
		else:
			if imminent or (_lock_cd <= 0.0 and raw_lock):
				_climb_locked = true
		var climbing: bool = _climb_locked
		if climbing:
			to.x *= 0.5   # damped, not zeroed — he keeps closing during the lock
		var speed: float = CLIMB_SPEED if climbing else maxf(HOVER_MAX * speed_scale, min_speed)
		if _surge_active:
			speed *= SURGE_SPEED_MULT
		velocity = velocity.move_toward(to.normalized() * speed, HOVER_ACCEL * delta)
		boss_sprite.set_facing(to.x > 0.0)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, HOVER_ACCEL * delta)
	# He hovers: no gravity.
	move_and_slide()
	_clamp_to_arena()

func _hover_brake(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, HOVER_ACCEL * delta)
	move_and_slide()
	_clamp_to_arena()

const ARENA_EDGE_MARGIN: float = 24.0

func _clamp_to_arena() -> void:
	if arena_max == Vector2.ZERO:
		return
	var lo_x: float = arena_min.x + ARENA_EDGE_MARGIN
	var hi_x: float = maxf(lo_x, arena_max.x - ARENA_EDGE_MARGIN)
	var centre: Vector2 = hit_centre()
	var clamped_x: float = clampf(centre.x, lo_x, hi_x)
	var clamped_y: float = clampf(centre.y, arena_min.y, arena_max.y)
	if not is_equal_approx(clamped_x, centre.x):
		velocity.x = 0.0
	if not is_equal_approx(clamped_y, centre.y):
		velocity.y = 0.0
	global_position += Vector2(clamped_x - centre.x, clamped_y - centre.y)

func _build_diamond_surfboard() -> void:
	var board := Node2D.new()
	board.name = "DiamondSurfboard"
	# Under the soles: the body box is BODY tall from this node's origin.
	board.position = Vector2(BODY / 2.0, BODY - 6.0)
	board.z_index = -1
	add_child(board)

	var half_w: float = BODY * 0.62
	var half_h: float = BODY * 0.085

	# Crystal underglow so it reads on the cavern's dark floor.
	var glow := Sprite2D.new()
	glow.texture = preload("res://src/assets/sprites/fx_dot.png")
	glow.modulate = Color(0.45, 0.9, 1.0, 0.34)
	glow.scale = Vector2(half_w / 12.0, half_h / 7.0)
	glow.position = Vector2(0, 4)
	board.add_child(glow)

	# Faceted deck — a stretched diamond built from two mirrored triangles so
	# it reads as cut crystal rather than a plain lozenge.
	var deck := Polygon2D.new()
	deck.polygon = PackedVector2Array([
		Vector2(-half_w, 0.0),
		Vector2(-half_w * 0.45, -half_h),
		Vector2(half_w * 0.45, -half_h),
		Vector2(half_w, 0.0),
		Vector2(half_w * 0.45, half_h),
		Vector2(-half_w * 0.45, half_h),
	])
	deck.color = Color(0.62, 0.93, 1.0, 0.96)
	board.add_child(deck)
	_disc = deck

	# Bright top facet + dark keel give the flat polygon depth.
	var facet := Polygon2D.new()
	facet.polygon = PackedVector2Array([
		Vector2(-half_w * 0.82, -half_h * 0.18),
		Vector2(-half_w * 0.35, -half_h * 0.86),
		Vector2(half_w * 0.35, -half_h * 0.86),
		Vector2(half_w * 0.82, -half_h * 0.18),
	])
	facet.color = Color(0.90, 0.99, 1.0, 0.95)
	board.add_child(facet)

	var keel := Polygon2D.new()
	keel.polygon = PackedVector2Array([
		Vector2(-half_w * 0.5, half_h * 0.2),
		Vector2(half_w * 0.5, half_h * 0.2),
		Vector2(0.0, half_h * 1.5),
	])
	keel.color = Color(0.20, 0.52, 0.78, 0.95)
	board.add_child(keel)

	# Hover bob — he SURFS on it rather than standing on a slab.
	var bob := board.create_tween().set_loops()
	bob.tween_property(board, "position:y", BODY - 12.0, 1.1).set_trans(Tween.TRANS_SINE)
	bob.tween_property(board, "position:y", BODY - 6.0, 1.1).set_trans(Tween.TRANS_SINE)

# --- SWOOP ---------------------------------------------------------------

## Telegraph, then a steering dive straight at Lil Blunt's live position.
## Contact during the dive costs a heart (not a restart); a dodged dive
## leaves him open for a short window.
const SWOOP_TELL_TIME: float = 0.6
const SWOOP_TIME: float = 0.75
const SWOOP_SPEED: float = 700.0
const SWOOP_SPEED_PER_PHASE: float = 90.0
## Max steering toward the live player, radians per second.
const SWOOP_TURN_RATE: float = 2.6
const SWOOP_OPEN_TIME: float = 0.9
var _swoop_aim: Vector2 = Vector2.DOWN
var _swoop_hit: bool = false

func _player_point() -> Vector2:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return hit_centre() + Vector2.DOWN * 100.0
	return p.global_position + Vector2(16.0, 16.0)

func _aim_swoop() -> void:
	_swoop_aim = hit_centre().direction_to(_player_point())
	boss_sprite.set_facing(_swoop_aim.x > 0.0)

func _begin_swoop_tell() -> void:
	current_phase_state = Phase.SWOOP_TELL
	state_timer = maxf(0.45, SWOOP_TELL_TIME - 0.05 * (current_phase - 1))
	_aim_swoop()
	BossVoiceSystem.say(self, BOSS_ID, "taunt")
	AudioManager.play_sfx("tax_alert")

func _begin_swoop() -> void:
	current_phase_state = Phase.SWOOP
	state_timer = SWOOP_TIME
	_swoop_hit = false
	set_collision_mask_value(PLAYER_LAYER, false)
	_aim_swoop()
	velocity = _swoop_aim * (SWOOP_SPEED + SWOOP_SPEED_PER_PHASE * (current_phase - 1))
	boss_sprite.modulate = _phase_tint
	ScreenShake.shake(0.2, 4.0)
	AudioManager.play_sfx("dash")
	queue_redraw()

## Physics layer of the player body; ignored during a dive so the body cannot
## stop short of him before the hurt-box reaches.
const PLAYER_LAYER: int = 2

func _swoop_step(delta: float) -> void:
	var want: Vector2 = hit_centre().direction_to(_player_point())
	var dir: Vector2 = velocity.normalized() if velocity.length() > 1.0 else want
	var turn: float = clampf(dir.angle_to(want), -SWOOP_TURN_RATE * delta, SWOOP_TURN_RATE * delta)
	velocity = dir.rotated(turn) * velocity.length()
	boss_sprite.set_facing(velocity.x > 0.0)
	move_and_slide()
	_clamp_to_arena()
	if not _swoop_hit:
		var p := get_tree().get_first_node_in_group("player") as Node2D
		if p != null and p.has_method("take_damage") and hitbox.overlaps_body(p):
			_swoop_strike(p)

func _end_swoop() -> void:
	set_collision_mask_value(PLAYER_LAYER, true)
	queue_redraw()
	if _swoop_hit:
		current_phase_state = Phase.PATROL
		throw_timer = _cadence()
		return
	_begin_vulnerable()
	state_timer = minf(state_timer, SWOOP_OPEN_TIME)

func _swoop_strike(body: Node2D) -> void:
	_swoop_hit = true
	GameManager.last_damage_source = BOSS_ID
	BossVoiceSystem.say(self, BOSS_ID, "mock")
	body.take_damage(1)
	if body is CharacterBody2D:
		(body as CharacterBody2D).velocity = Vector2(signf(velocity.x) * 420.0, -320.0)
	velocity = Vector2(-velocity.x * 0.3, -260.0)
	state_timer = minf(state_timer, 0.25)

# --- HOARD GRAVITY -------------------------------------------------------

func _begin_gravity_tell() -> void:
	current_phase_state = Phase.GRAVITY_TELL
	state_timer = _tell_duration
	BossVoiceSystem.say(self, BOSS_ID, "taunt")
	AudioManager.play_sfx("powerup")

func _begin_hoard_gravity() -> void:
	current_phase_state = Phase.HOARD_GRAVITY
	# Longer and stronger each phase.
	state_timer = 1.4 + 0.4 * (current_phase - 1)
	ScreenShake.shake(0.25, 3.0)

## Drag the player toward the hoard.
func _apply_pull(delta: float) -> void:
	var body := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if body == null:
		return
	# Never drag a dead or respawning player — the field would fight the
	# respawn placement and could yank them straight back off a ledge.
	if StateMachine.is_dead():
		return
	var centre := hit_centre()
	var to_centre := body.global_position.direction_to(centre)
	var dist := body.global_position.distance_to(centre)
	if dist > pull_radius or dist < 8.0:
		return
	# Falls off with distance, never below PULL_EDGE_FRACTION.
	var falloff := lerpf(PULL_EDGE_FRACTION, 1.0, 1.0 - clampf(dist / pull_radius, 0.0, 1.0))
	var speed := pull_speed * falloff * (1.0 + 0.25 * (current_phase - 1))
	# GOLD "Gold Ballast": holders are heavier and resist the drag. Purely
	# player-favourable — non-holders get the shipped speed, not more.
	if _has_gold:
		speed *= 0.6
	# Vertical drag is gentler: a strong up-pull fights gravity in a way that
	# reads as a bug rather than a threat.
	var step := Vector2(to_centre.x, to_centre.y * 0.35) * speed * delta
	if step.y < 0.0:
		var clear_air: float = body.global_position.y - (centre.y + BODY / 2.0)
		step.y = -minf(-step.y, maxf(0.0, clear_air - PULL_FLOOR_MARGIN))
	# move_and_collide so walls and floor stop the drag.
	body.move_and_collide(step)

# --- SHARD THROW / FORCED DISTRIBUTION -----------------------------------

## Aimed, slightly-homing ETH orbs. Count + spread + cadence scale with the
## HP phase (1/2/3): 3 orbs -> 5 orbs -> 5 fast orbs. Every orb is
## redirectable during its unstable window (Forced Distribution).
func _throw_shards() -> void:
	current_phase_state = Phase.SHARD_THROW
	state_timer = 0.45
	throw_timer = _cadence()
	# _draw() only paints during the two gravity states, but it is not re-run
	# until something requests it — without this the collapsing rings would
	# stay frozen on screen after the field ends.
	queue_redraw()
	var count: int = [0, 3, 5, 5][current_phase]
	_volley_id += 1
	_volley_size = count
	_volley_redirected = 0
	_volley_damage = 0
	var p := get_tree().get_first_node_in_group("player")
	var base := Vector2.DOWN if p == null else global_position.direction_to(p.global_position)
	for i in range(count):
		var spread := (float(i) - float(count - 1) / 2.0) * 0.22
		var orb := ORB.instantiate()
		orb.direction = base.rotated(spread)
		orb.speed = 650.0 + 60.0 * (current_phase - 1)
		orb.lifetime = 8.0
		orb.homing = 0.6 if current_phase >= 2 else 0.0
		orb.tint = Color(0.7, 0.9, 1.0, 0.0)  # base dot hidden
		orb.redirectable = true
		orb.owner_boss = self
		# SMOKE "Haze Softener": holders running Blaze meet slower orbs.
		# Never changes orb COUNT or pattern — only incoming speed.
		if _has_smoke and GameManager.has_power_up("blaze"):
			orb.speed *= 0.6
		orb.volley_id = _volley_id
		orb.redirected.connect(_on_orb_redirected.bind(_volley_id))
		# add_child BEFORE setting global_position: on a node outside the tree
		# global_position is just local position, so if the parent ever gains a
		# non-identity transform the orbs would spawn offset from the muzzle.
		get_parent().add_child(orb)
		orb.global_position = global_position + Vector2(BODY / 2.0, BODY * 0.21)
		# The visible DIAMOND — a classic rhombus, distinct from the crystal
		# shard's elongated kite so the two attacks read apart. Passive child of
		# the orb; the redirect/homing logic never reads it.
		var gem := Polygon2D.new()
		gem.polygon = PackedVector2Array([
			Vector2(0, -11), Vector2(8, 0), Vector2(0, 11), Vector2(-8, 0)])
		gem.color = Color(0.72, 0.93, 1.0, 0.96)
		orb.add_child(gem)
		var facet := Polygon2D.new()
		facet.polygon = PackedVector2Array([
			Vector2(0, -11), Vector2(8, 0), Vector2(0, 0), Vector2(-8, 0)])
		facet.color = Color(0.92, 0.99, 1.0, 0.95)
		orb.add_child(facet)
	AudioManager.play_sfx("throw")

func _throw_crystal_shards() -> void:
	current_phase_state = Phase.SHARD_THROW
	state_timer = 0.4
	throw_timer = _cadence()
	queue_redraw()
	var count: int = [0, 2, 3, 4][current_phase]
	var p := get_tree().get_first_node_in_group("player")
	var base := Vector2.DOWN if p == null else global_position.direction_to(p.global_position)
	# Tighter fan than the ETH-orb volley (0.12 vs 0.22 rad step) — reads as a
	# focused barrage rather than a wide spread.
	for i in range(count):
		var spread := (float(i) - float(count - 1) / 2.0) * 0.12
		var shard := ORB.instantiate()
		shard.direction = base.rotated(spread)
		shard.speed = 750.0 + 50.0 * (current_phase - 1)
		shard.lifetime = 5.0
		shard.homing = 0.0
		shard.tint = Color(0.85, 0.98, 1.0, 0.0)  # base dot hidden
		shard.redirectable = false
		get_parent().add_child(shard)
		shard.global_position = global_position + Vector2(BODY / 2.0, BODY * 0.21)
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([
			Vector2(16, 0), Vector2(2, 6), Vector2(-14, 3),
			Vector2(-14, -3), Vector2(2, -6)])
		poly.color = Color(0.85, 0.98, 1.0, 1.0)
		poly.rotation = shard.direction.angle()
		shard.add_child(poly)
	AudioManager.play_sfx("throw")

func take_redirected_orb(from_volley: int = -1) -> void:
	if is_dead:
		return
	if from_volley != _volley_id:
		return
	if _volley_damage >= MAX_REDIRECT_DAMAGE_PER_VOLLEY:
		return
	_volley_damage += 1
	ScreenShake.medium()
	EffectSpawner.float_text(global_position, "DISTRIBUTED", Color(0.7, 0.95, 1.0))
	_damage(1)

func _on_orb_redirected(from_volley: int) -> void:
	# Ignore flips of orbs left over from an earlier volley.
	if from_volley != _volley_id:
		return
	_volley_redirected += 1
	if _volley_size > 0 and _volley_redirected >= _volley_size:
		_pool_drain()

## POOL DRAIN — every orb in one volley flipped back. Stuns him straight into
## an extended vulnerable window plus a bonus point of damage.
func _pool_drain() -> void:
	if is_dead:
		return
	_volley_size = 0
	BossVoiceSystem.say(self, BOSS_ID, "hurt", true)
	EffectSpawner.float_text(global_position, "POOL DRAIN!", Color(1.0, 0.9, 0.4))
	ScreenShake.heavy()
	_damage(1)
	if is_dead:
		return
	_begin_vulnerable()
	state_timer += 1.5   # extended window on top of the phase-scaled one

# --- VULNERABLE ----------------------------------------------------------

func _begin_vulnerable() -> void:
	current_phase_state = Phase.VULNERABLE
	# Shrinks per phase.
	state_timer = maxf(0.7, vulnerable_time - 0.25 * (current_phase - 1))
	boss_sprite.color = Color.WHITE
	# `monitoring` is already true for the whole fight (see _ready); only
	# expose the boss to INCOMING damage here.
	hitbox.set_deferred("monitorable", true)

func _end_vulnerable() -> void:
	current_phase_state = Phase.PATROL
	throw_timer = _cadence()
	boss_sprite.color = Color(0.3, 0.2, 0.6, 1.0)
	boss_sprite.modulate = _phase_tint
	hitbox.set_deferred("monitorable", false)
	queue_redraw()

# --- TELEGRAPH DRAWING ---------------------------------------------------

## Two dashed rings collapsing onto him during the tell, then the live field
## boundary while the pull is active. Procedural _draw keeps this asset-free.
func _draw() -> void:
	if is_dead:
		return
	var centre := Vector2(BODY / 2.0, BODY / 2.0)
	if current_phase_state == Phase.SWOOP_TELL:
		var lane: Vector2 = centre + _swoop_aim * 520.0
		draw_line(centre, lane, Color(1.0, 0.35, 0.35, 0.55), 6.0)
		draw_circle(lane, 14.0, Color(1.0, 0.35, 0.35, 0.45))
		return
	if current_phase_state == Phase.GRAVITY_TELL:
		var t: float = 1.0 - clampf(state_timer / maxf(_tell_duration, 0.01), 0.0, 1.0)
		for ring in 2:
			var start := pull_radius * (1.0 - 0.25 * float(ring))
			var r := lerpf(start, 70.0, t)
			var a := 0.25 + 0.45 * t
			draw_arc(centre, r, 0.0, TAU, 40, Color(0.65, 0.45, 1.0, a), 3.0)
	elif current_phase_state == Phase.HOARD_GRAVITY:
		var pulse := 0.5 + 0.5 * sin(state_timer * 12.0)
		draw_circle(centre, pull_radius, Color(0.35, 0.2, 0.75, 0.08 + 0.05 * pulse))
		draw_arc(centre, pull_radius, 0.0, TAU, 48, Color(0.7, 0.5, 1.0, 0.35 + 0.2 * pulse), 2.0)

# --- TOKEN SPECTACLE -----------------------------------------------------

func _spawn_prism_pools() -> void:
	for i in 3:
		var prism := Node2D.new()
		prism.global_position = global_position + Vector2(-260.0 + 200.0 * float(i), -170.0)
		var spr := Sprite2D.new()
		spr.texture = load("res://src/assets/sprites/sprite_item_eth-ring.png")
		spr.modulate = Color(0.5, 0.95, 1.6, 0.75)
		spr.scale = Vector2(0.55, 0.55)
		prism.add_child(spr)
		var sparkle := CPUParticles2D.new()
		sparkle.texture = load("res://src/assets/sprites/fx_dot.png")
		sparkle.amount = 8
		sparkle.lifetime = 1.6
		sparkle.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		sparkle.emission_sphere_radius = 22.0
		sparkle.gravity = Vector2.ZERO
		sparkle.initial_velocity_min = 4.0
		sparkle.initial_velocity_max = 14.0
		sparkle.scale_amount_min = 0.15
		sparkle.scale_amount_max = 0.4
		sparkle.color = Color(0.6, 0.95, 1.0, 0.5)
		prism.add_child(sparkle)
		get_parent().add_child(prism)
		_prisms.append(prism)

# --- PHASE / DAMAGE ------------------------------------------------------

## Corporate taunt + a visible escalation on each phase step (BossBase calls
## this). The palette shift is the readability cue: a player should SEE the
## fight change, not just feel the numbers move.
func _on_phase_changed() -> void:
	if current_phase == 2:
		BossVoiceSystem.say(self, BOSS_ID, "phase50", true)
		ScreenShake.medium()
		# Violet overdrive — the DIAMONDS palette pushed hot.
		_phase_tint = Color(1.25, 0.85, 1.7, 1.0)
		_tell_duration = 0.6
	elif current_phase == 3:
		BossVoiceSystem.say(self, BOSS_ID, "phase25", true)
		ScreenShake.medium()
		# Core blows out to near-white cyan.
		_phase_tint = Color(1.1, 1.7, 2.1, 1.0)
		# Tell gets shorter but never disappears — the fight stays fair.
		_tell_duration = 0.5
	boss_sprite.modulate = _phase_tint
	Web3Bridge.report_metric("boss_phase_reached", {"boss": BOSS_ID, "phase": current_phase})

func _damage(amount: int) -> void:
	if is_dead:
		return
	var before := health
	health -= amount
	AudioManager.play_sfx("damage")
	BossVoiceSystem.say(self, BOSS_ID, "hurt")
	var tween := create_tween()
	tween.tween_property(boss_sprite, "modulate", Color(4.0, 0.25, 0.25, 1), 0.05)
	tween.tween_property(boss_sprite, "modulate", _phase_tint, 0.05)
	_update_health_bar(before)
	if health <= 0:
		die()
	else:
		_check_phase_change()

func take_damage(amount: int) -> void:
	if is_dead or current_phase_state != Phase.VULNERABLE:
		return
	_damage(amount)
	if is_dead:
		return
	_end_vulnerable()

func die() -> void:
	is_dead = true
	GameManager.mark_boss_defeated("distributor")  # progression + the boss NFT
	BossVoiceSystem.say(self, BOSS_ID, "death", true)
	BossVoiceSystem.clear_active()
	set_physics_process(false)
	get_tree().call_group("boss_projectile", "queue_free")
	for prism in _prisms:
		if is_instance_valid(prism):
			prism.queue_free()
	_prisms.clear()
	GameManager.add_score(1000)
	ScreenShake.shake(0.6, 10.0)
	hitbox.set_deferred("monitorable", false)
	hitbox.set_deferred("monitoring", false)
	StateMachine.change_state(StateMachine.State.LEVEL_COMPLETE)
	ScreenShake.zoom_to(1.0, 0.6)
	AudioManager.play_voice("victory")
	ScreenShake.heavy()
	GameManager.save_session()
	if is_instance_valid(health_bar):
		health_bar.queue_free()
	health_bar = null
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ZERO, 1.0)
	tween.parallel().tween_property(self, "rotation", PI * 4, 1.0)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 1.0)
	await tween.finished
	var cutscene := preload("res://src/level/stage2_boss_defeat_cutscene.gd").new()
	get_tree().current_scene.add_child(cutscene)
	cutscene.play()
	await cutscene.finished
	queue_free()
	SceneRouter.load_scene(GameManager.next_level_scene(2), SceneRouter.Transition.DIAMOND)


func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("take_damage"):
		if current_phase_state == Phase.SWOOP:
			if not _swoop_hit:
				_swoop_strike(body)
			return
		# During spawn grace, contact only counts if it still overlaps when grace ends.
		if is_spawn_grace_active():
			var remaining: float = float(_spawn_grace_until_msec - Time.get_ticks_msec()) / 1000.0
			if remaining > 0.0:
				await get_tree().create_timer(remaining, true, false, true).timeout
			if not is_instance_valid(self) or not is_instance_valid(body):
				return
			if not is_instance_valid(hitbox) or not hitbox.overlaps_body(body):
				return
		GameManager.last_damage_source = BOSS_ID
		BossVoiceSystem.say(self, BOSS_ID, "mock")
		# Any boss touch restarts the level and forfeits the run's score.
		GameManager.boss_contact_restart()

func _on_hitbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("projectile"):
		take_damage(1)
