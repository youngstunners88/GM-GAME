extends CharacterBody2D
enum State { PATROL, CHARGE, VULNERABLE, DEFEATED }
const BOSS_ID := "tax"

const SPAWN_GRACE_SEC: float = 1.2
var _spawn_grace_until_msec: int = 0

func _enter_tree() -> void:
	_spawn_grace_until_msec = Time.get_ticks_msec() + int(SPAWN_GRACE_SEC * 1000.0)

func is_spawn_grace_active() -> bool:
	return Time.get_ticks_msec() < _spawn_grace_until_msec
const BODY := 220.0
const HURTBOX_SIZE := Vector2(175.5, 209.5)
const HURTBOX_CENTER := Vector2(112.6, 104.8)
const CLIPBOARD := preload("res://src/boss/boss_projectile.tscn")

@export var patrol_speed: float = 235.0
@export var charge_speed: float = 430.0
@export var vulnerable_time: float = 1.1
@export var max_health: int = 10

var current_state: State = State.PATROL
var health: int = 10
var patrol_direction: float = 1.0
var charge_target: Vector2 = Vector2.ZERO
var state_timer: float = 0.0
var throw_timer: float = 2.0
var hop_timer: float = 6.0
var phase: int = 1
var _base_patrol_speed: float = 90.0
## Time (s) spent continuously in PATROL without entering CHARGE. Drives the
## anti-starvation guard below — see CHARGE_STALL_LIMIT.
var _patrol_stall: float = 0.0
const CHARGE_STALL_LIMIT: float = 3.2
## Gate on the leap so he arcs instead of vibrating against a wall every frame.
var _leap_cooldown: float = 0.0
const LEAP_VELOCITY: float = -620.0
const AIR_JUMP_VELOCITY: float = -560.0
const CEILING_SIDESTEP_SEC: float = 1.2
var _air_jump_ready: bool = false
var _ceiling_sidestep: float = 0.0
var _sidestep_dir: float = 1.0

const VAULT_MARGIN: float = 46.0
const VAULT_MAX_RISE: float = 250.0
## How long horizontal commit stays forced after a vault kicks off. Long enough
## to carry a 220px body fully across a 100-150px ledge at patrol speed, short
## enough that it ends before he could reach another wall and re-lock.
const VAULT_COMMIT_SEC: float = 0.8
const VAULT_WINDUP_SEC: float = 0.4
var _vault_timer: float = 0.0
var _vault_dir: float = 1.0
## Counts down the telegraph; > 0 means "planted at the wall, about to vault".
var _vault_windup: float = 0.0
var _vault_launch_feet: float = 0.0

## World-space AABB of a platform (its child RectangleShape2D). Used to classify
## overhead vs wall platforms once in _ready.
func _platform_rect(pl: Node) -> Rect2:
	for c in pl.get_children():
		if c is CollisionShape2D and (c as CollisionShape2D).shape is RectangleShape2D:
			var sz: Vector2 = ((c as CollisionShape2D).shape as RectangleShape2D).size
			var centre: Vector2 = (pl as Node2D).global_position + (c as CollisionShape2D).position
			return Rect2(centre - sz * 0.5, sz)
	return Rect2()

func _collect_blocking_soft(dir: float) -> Array:
	var space := get_world_2d().direct_space_state
	var lead_x: float = global_position.x + (BODY if dir > 0.0 else 0.0)
	var feet_y: float = global_position.y + BODY
	var found: Array = []
	for step: int in range(0, 24):
		var y: float = feet_y - 4.0 - float(step) * 10.0
		if y < global_position.y - 4.0:
			break
		var from := Vector2(lead_x - dir * 6.0, y)
		var params := PhysicsRayQueryParameters2D.create(from, from + Vector2(dir * 46.0, 0.0))
		params.collision_mask = 1
		params.exclude = [get_rid()]
		var hit: Dictionary = space.intersect_ray(params)
		if not hit.is_empty():
			var c: Object = hit.get("collider")
			if c is Node and (c as Node).is_in_group("boss_soft_platform") and not found.has(c):
				found.append(c)
	return found

## True when a soft wall is blocking him in direction `dir` (something to jump).
func _blocking_is_soft(dir: float) -> bool:
	return not _collect_blocking_soft(dir).is_empty()

func _launch_vault(dir: float) -> void:
	var feet_y: float = global_position.y + BODY
	var ledge_top: float = _wall_top_y(dir)
	var rise: float = VAULT_MAX_RISE
	if ledge_top != INF and ledge_top < feet_y:
		rise = clampf((feet_y - ledge_top) + VAULT_MARGIN, 0.0, VAULT_MAX_RISE)
	velocity.y = -sqrt(2.0 * 980.0 * rise)
	_vault_dir = dir
	_vault_timer = VAULT_COMMIT_SEC
	_vault_launch_feet = feet_y
	_leap_cooldown = 1.2 * _aggression_cd_scale()
	_air_jump_ready = false

func _aggression_cd_scale() -> float:
	return [1.0, 1.0, 0.9, 0.8][clampi(phase, 1, 3)]

## Reset the vault/telegraph timers when he leaves PATROL (charge, damage).
func _end_vault() -> void:
	_vault_timer = 0.0
	_vault_windup = 0.0

func _wall_top_y(dir: float) -> float:
	var space := get_world_2d().direct_space_state
	var lead_x: float = global_position.x + (BODY if dir > 0.0 else 0.0)
	var feet_y: float = global_position.y + BODY
	var head_y: float = global_position.y
	var top_blocked: float = INF
	var blocked_rows: int = 0
	# Sample the body span from just below the feet up to the head.
	for step: int in range(0, 20):
		var y: float = feet_y - 4.0 - float(step) * 12.0
		if y < head_y - 4.0:
			break
		var from := Vector2(lead_x - dir * 6.0, y)
		var to := from + Vector2(dir * 46.0, 0.0)
		var params := PhysicsRayQueryParameters2D.create(from, to)
		params.collision_mask = 1
		params.exclude = [get_rid()]
		if not space.intersect_ray(params).is_empty():
			blocked_rows += 1
			top_blocked = minf(top_blocked, y)
	# Nothing ahead across the whole body = false is_on_wall (an edge, another
	# body). A wall blocking essentially the ENTIRE body height (a 600px seal)
	# is not a ledge to hop — refuse it so he never launches into a full wall.
	if top_blocked == INF or blocked_rows >= 16:
		return INF
	return top_blocked

func _ceiling_escape_dir() -> float:
	var space := get_world_2d().direct_space_state
	var head_y: float = global_position.y + 8.0
	var open_dist: Dictionary = {1.0: INF, -1.0: INF}
	for dir: float in [1.0, -1.0]:
		for dist: float in [120.0, 220.0, 320.0, 420.0]:
			var from := Vector2(global_position.x + BODY / 2.0 + dist * dir, head_y)
			var params := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, -260.0))
			params.collision_mask = 1
			params.exclude = [get_rid()]
			if space.intersect_ray(params).is_empty():
				open_dist[dir] = dist
				break
	if open_dist[1.0] < open_dist[-1.0]:
		return 1.0
	if open_dist[-1.0] < open_dist[1.0]:
		return -1.0
	return signf(patrol_direction) if not is_zero_approx(patrol_direction) else 1.0
const WALK_ACCEL: float = 560.0
const TURN_DECEL: float = 1300.0
## Horizontal slack before he commits to a new facing, in px.
const TURN_DEAD_ZONE: float = 34.0
const VULNERABLE_DRIFT: float = 170.0
var _health_bar: BossHealthBar

var _has_diamonds: bool = false   # Phase "Diamond Surge": reflectable shards
var _has_gold: bool = false       # Phase "Gold Rush": golden safe platforms
var _has_smoke: bool = false      # Blaze Mode lasts 2x during the fight
var _shard_timer: float = 7.0
var _gold_platforms_spawned: bool = false

@onready var sprite: BossSprite = $ColorRect
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var hitbox: Area2D = $Hitbox
@onready var hitbox_shape: CollisionShape2D = $Hitbox/CollisionShape2D

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("boss")
	health = max_health
	_base_patrol_speed = patrol_speed
	sprite.color = Color(0.4, 0.25, 0.15, 1.0)
	sprite.size = Vector2(BODY, BODY)
	collision.position = Vector2(BODY / 2.0, BODY / 2.0)
	var hurt_shape := RectangleShape2D.new()
	hurt_shape.size = HURTBOX_SIZE
	hitbox_shape.shape = hurt_shape
	hitbox_shape.position = HURTBOX_CENTER
	for w in get_tree().get_nodes_in_group("secret_wall"):
		if w is CollisionObject2D:
			add_collision_exception_with(w)
	for pt in get_tree().get_nodes_in_group("boss_phase_through"):
		if pt is CollisionObject2D:
			add_collision_exception_with(pt)
	set_collision_mask_value(3, false)
	hitbox.body_entered.connect(_on_hitbox_body_entered)
	hitbox.area_entered.connect(_on_hitbox_area_entered)
	hitbox.monitoring = true
	hitbox.monitorable = false
	_health_bar = BossHealthBar.new()
	# Synchronous: add_child on an in-tree node runs the child's _ready() before
	# returning, so the bar is fully built here.
	add_child(_health_bar)
	_health_bar.set_boss(
		"The Auditor", max_health,
		[int(max_health * 0.5), int(max_health * 0.25)])
	_health_bar.set_health(health)
	BossVoiceSystem.set_active(self, BOSS_ID)
	BossVoiceSystem.say(self, BOSS_ID, "intro", true)
	# Token-gated spectacle, read once at fight start.
	_has_diamonds = Web3Bridge.holds("diamonds")
	_has_gold = Web3Bridge.holds("goldmine")
	_has_smoke = Web3Bridge.holds("smoke")
	if _has_smoke:
		# SMOKE holders: any Blaze grabbed during this fight lasts twice as
		# long (direct timer write — no re-emit, so no feedback loop).
		GameManager.power_up_changed.connect(_on_powerup_smoke_bonus)

func _exit_tree() -> void:
	if _has_smoke and GameManager.power_up_changed.is_connected(_on_powerup_smoke_bonus):
		GameManager.power_up_changed.disconnect(_on_powerup_smoke_bonus)
	BossVoiceSystem.clear_active()

func _physics_process(delta: float) -> void:
	if current_state == State.DEFEATED:
		return
	state_timer -= delta
	throw_timer -= delta
	hop_timer -= delta
	_leap_cooldown -= delta
	_vault_timer -= delta

	# "Diamond Surge" (DIAMONDS holders, phase 2+): the Auditor summons slow
	# diamond shards — hit one with an attack and it reflects back for damage
	# that lands even outside his vulnerable window. Spectacle + skill reward.
	if _has_diamonds and phase >= 2:
		_shard_timer -= delta
		if _shard_timer <= 0.0:
			_shard_timer = 7.0
			_summon_diamond_shards()

	match current_state:
		State.PATROL:
			# Stalk the live player; with no player, keep the current direction.
			var _pl := get_tree().get_first_node_in_group("player")
			if _pl:
				var dx: float = _pl.global_position.x - global_position.x
				if absf(dx) > TURN_DEAD_ZONE:
					var stalk_dir := signf(dx)
					patrol_direction = stalk_dir
			# Ease toward the target speed instead of snapping to it. Turning
			# round brakes harder than setting off, which reads as weight.
			var target_vx := patrol_speed * patrol_direction
			var rate: float = (TURN_DECEL if signf(target_vx) != signf(velocity.x)
				and not is_zero_approx(velocity.x) else WALK_ACCEL)
			velocity.x = move_toward(velocity.x, target_vx, rate * delta)
			if _vault_timer > 0.0:
				velocity.x = _vault_dir * patrol_speed * 1.25
			velocity.y += 980.0 * delta
			move_and_slide()
			# A vault never rises more than VAULT_MAX_RISE above its launch height.
			if _vault_timer > 0.0 and velocity.y < 0.0 \
					and (global_position.y + BODY) <= _vault_launch_feet - VAULT_MAX_RISE:
				velocity.y = 0.0
			if absf(velocity.x) > 12.0:
				sprite.set_facing(velocity.x > 0.0)
			var already_high_enough: bool = _pl != null and global_position.y < _pl.global_position.y - 400.0
			if _vault_timer <= 0.0 and not already_high_enough:
				if _vault_windup > 0.0:
					# Planted at the wall, telegraphing the vault.
					_vault_windup -= delta
					sprite.modulate = Color(1.0, 0.85, 0.6, 1.0)
					if _vault_windup <= 0.0:
						sprite.modulate = Color(1, 1, 1, 1)
						_launch_vault(_vault_dir)
				elif is_on_wall() and is_on_floor() and _leap_cooldown <= 0.0 \
						and _blocking_is_soft(patrol_direction) \
						and _wall_top_y(patrol_direction) != INF:
					# A soft spacing platform / block is stopping him: start the
					# telegraph, lock the direction, then _launch_vault fires above.
					_vault_windup = VAULT_WINDUP_SEC
					_vault_dir = patrol_direction
			# He also hops when the player is well above him, so he pursues up
			# the stage's terraces instead of pacing along the bottom of them.
			if _pl and is_on_floor() and _leap_cooldown <= 0.0 \
					and _pl.global_position.y < global_position.y - 90.0 \
					and _ceiling_sidestep <= 0.0 and not already_high_enough:
				velocity.y = LEAP_VELOCITY
				_leap_cooldown = 0.9 * _aggression_cd_scale()
				_air_jump_ready = true
			if is_on_ceiling() and _vault_timer <= 0.0:
				velocity.y = maxf(velocity.y, 0.0)
				_ceiling_sidestep = CEILING_SIDESTEP_SEC
				_air_jump_ready = false
				# Sidestep to the nearer open side; the player is usually right
				# above whatever blocks him.
				_sidestep_dir = _ceiling_escape_dir()
			# A vault owns horizontal movement; a pending sidestep waits for it.
			if _ceiling_sidestep > 0.0 and _vault_timer <= 0.0:
				_ceiling_sidestep -= delta
				velocity.x = patrol_speed * _sidestep_dir
				sprite.set_facing(_sidestep_dir > 0.0)
			if _air_jump_ready and not is_on_floor() and velocity.y > -120.0 and not already_high_enough:
				velocity.y = AIR_JUMP_VELOCITY
				_air_jump_ready = false
			if is_on_floor() and velocity.y >= 0.0:
				_air_jump_ready = false
			# Ranged pressure — cadence tightens per phase.
			if throw_timer <= 0.0:
				throw_timer = [0.0, 2.6, 2.0, 1.4][phase]
				_throw_clipboard()
			# Occasional reposition hop, never during a vault.
			if hop_timer <= 0.0 and _vault_timer <= 0.0 and _vault_windup <= 0.0:
				hop_timer = 6.0 if phase < 3 else 3.5
				velocity.y = -300.0
				velocity.x = velocity.x * 0.45
			_patrol_stall += delta
			var _force_charge: bool = _patrol_stall >= CHARGE_STALL_LIMIT and is_on_floor()
			if _force_charge:
				_vault_timer = 0.0
				_vault_windup = 0.0
			if (state_timer <= 0.0 and _vault_timer <= 0.0 and _vault_windup <= 0.0) \
					or _force_charge:
				state_timer = 1.4
				_patrol_stall = 0.0
				current_state = State.CHARGE
				var p := get_tree().get_first_node_in_group("player")
				if p:
					charge_target = p.global_position

		State.CHARGE:
			var live := get_tree().get_first_node_in_group("player")
			if live:
				charge_target = (live as Node2D).global_position
			var centre_x: float = global_position.x + BODY / 2.0
			var cdx: float = charge_target.x - centre_x
			velocity.x = signf(cdx) * charge_speed if absf(cdx) > TURN_DEAD_ZONE else 0.0
			velocity.y += 980.0 * delta
			move_and_slide()
			if state_timer <= 0.0 or is_on_wall():
				state_timer = vulnerable_time
				current_state = State.VULNERABLE
				sprite.color = Color(1.0, 0.2, 0.2, 1.0)
				hitbox.monitorable = true

		State.VULNERABLE:
			var vuln_target := get_tree().get_first_node_in_group("player")
			var drift_dir := 0.0
			if vuln_target:
				var vdx: float = (vuln_target as Node2D).global_position.x - (global_position.x + BODY / 2.0)
				if absf(vdx) > TURN_DEAD_ZONE:
					drift_dir = signf(vdx)
			velocity.x = move_toward(velocity.x, VULNERABLE_DRIFT * drift_dir, WALK_ACCEL * delta)
			velocity.y += 980.0 * delta
			move_and_slide()
			sprite.modulate = Color(1.0, 0.3, 0.3, 1.0) if fmod(state_timer, 0.3) < 0.15 else Color(1.0, 0.1, 0.1, 1.0)
			if state_timer <= 0.0:
				sprite.modulate = Color(1, 1, 1, 1)
				sprite.color = Color(0.4, 0.25, 0.15, 1.0)
				current_state = State.PATROL
				state_timer = maxf(1.4, 3.0 - phase * 0.5)
				hitbox.monitorable = false

## Aimed clipboard(s) — one shot in P1, two in P2, a triple fan in P3.
func _throw_clipboard() -> void:
	var p := get_tree().get_first_node_in_group("player")
	var base := Vector2.RIGHT if patrol_direction > 0 else Vector2.LEFT
	if p:
		base = global_position.direction_to(p.global_position)
	var spreads: Array = [[0.0], [0.0], [-0.18, 0.18], [-0.32, 0.0, 0.32]][phase]
	for s: float in spreads:
		var proj := CLIPBOARD.instantiate()
		proj.direction = base.rotated(s)
		proj.speed = 240.0 + phase * 40.0
		proj.tint = Color(0.95, 0.92, 0.8, 1.0)  # paper
		proj.global_position = global_position + Vector2(BODY / 2.0, BODY * 0.42)
		get_parent().add_child(proj)
	AudioManager.play_sfx("throw")

func take_damage(amount: int) -> void:
	if current_state == State.DEFEATED or current_state != State.VULNERABLE:
		return
	var hp_before := health
	health -= amount
	AudioManager.play_sfx("damage")
	BossVoiceSystem.say(self, BOSS_ID, "hurt")
	var tween := create_tween()
	tween.tween_property(sprite, "modulate", Color(4.0, 0.25, 0.25, 1), 0.05)
	tween.tween_property(sprite, "modulate", Color(1, 1, 1, 1), 0.05)
	if _health_bar:
		_health_bar.set_health(health)
		# Left-anchored drain: the darkened pip is at the new HP index.
		_health_bar.flash_damage(health)
	if health <= 0:
		die()
		return
	_update_phase()
	current_state = State.PATROL
	state_timer = maxf(1.4, 2.0 - phase * 0.3)
	sprite.color = Color(0.4, 0.25, 0.15, 1.0)
	hitbox.set_deferred("monitorable", false)

## Recompute phase from HP ratio; on a new phase, escalate + taunt.
func _update_phase() -> void:
	var ratio := float(health) / float(max_health)
	var new_phase := 1
	if ratio <= 0.33:
		new_phase = 3
	elif ratio <= 0.66:
		new_phase = 2
	if new_phase != phase:
		phase = new_phase
		if _health_bar:
			_health_bar.set_phase(phase)
		patrol_speed = _base_patrol_speed * (1.0 + 0.25 * (phase - 1))
		Web3Bridge.report_metric("boss_phase_reached", {"boss": BOSS_ID, "phase": phase})
		if phase == 2:
			BossVoiceSystem.say(self, BOSS_ID, "phase50", true)
		elif phase == 3:
			patrol_speed = _base_patrol_speed * 1.5
			BossVoiceSystem.say(self, BOSS_ID, "phase25", true)
			ScreenShake.medium()
			# GOLD holders: golden one-way safe platforms for the endgame.
			if _has_gold and not _gold_platforms_spawned:
				_gold_platforms_spawned = true
				_spawn_gold_platforms()

func die() -> void:
	current_state = State.DEFEATED
	GameManager.mark_boss_defeated("auditor")  # progression + the boss NFT
	# Free the bar explicitly: it is a CanvasLayer child, so it would otherwise
	# linger on screen through the whole death tween and the level transition.
	if _health_bar:
		_health_bar.queue_free()
		_health_bar = null
	BossVoiceSystem.say(self, BOSS_ID, "death", true)
	BossVoiceSystem.clear_active()
	GameManager.add_score(500)
	ScreenShake.shake(0.5, 8.0)
	hitbox.set_deferred("monitorable", false)
	hitbox.set_deferred("monitoring", false)
	StateMachine.change_state(StateMachine.State.LEVEL_COMPLETE)
	# Server-side milestone hook; idempotent, so every kill reports.
	Web3Bridge.report_event("boss_defeat", {
		"boss": "tax", "score": GameManager.total_score, "first_time": true})
	# Pacing metric for adaptive difficulty: level completion time in seconds.
	var lvl := get_tree().current_scene
	if lvl != null and "level_start_ms" in lvl:
		Web3Bridge.report_metric("level_complete", {
			"seconds": (Time.get_ticks_msec() - int(lvl.level_start_ms)) / 1000})
	ScreenShake.zoom_to(1.0, 0.6)
	AudioManager.play_voice("victory")
	ScreenShake.heavy()
	GameManager.save_session()
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ZERO, 1.0)
	tween.parallel().tween_property(self, "rotation", PI * 4, 1.0)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 1.0)
	await tween.finished
	var cutscene := preload("res://src/level/stage1_boss_defeat_cutscene.gd").new()
	get_tree().current_scene.add_child(cutscene)
	cutscene.play()
	await cutscene.finished
	# Wallet-gated badge claim; skips cleanly with no wallet or backend.
	var victory := preload("res://src/ui/victory_screen.tscn").instantiate()
	victory.setup(GameManager.total_score, 1)
	get_tree().current_scene.add_child(victory)
	queue_free()

# ---- Token-gated spectacle helpers ---------------------------------------

## Double any Blaze grabbed mid-fight for SMOKE holders. Direct timer write:
## power_up_changed is emitted BY activate_power_up, we only extend the clock.
func _on_powerup_smoke_bonus(type: String, duration: float) -> void:
	if type == "blaze" and duration > 0.0 and current_state != State.DEFEATED:
		GameManager.power_up_timer = duration * 2.0

## Two slow cyan shards that drift at the player. An attack projectile
## touching one reflects it back at the Auditor for out-of-window damage.
func _summon_diamond_shards() -> void:
	var p := get_tree().get_first_node_in_group("player")
	if p == null:
		return
	AudioManager.play_sfx("throw")
	for offset: float in [-40.0, 40.0]:
		var shard := Area2D.new()
		shard.collision_layer = 0
		shard.collision_mask = 2
		var spr := Sprite2D.new()
		spr.texture = load("res://src/assets/sprites/sprite_item_eth-ring.png")
		spr.modulate = Color(0.5, 0.95, 1.6, 1.0)
		spr.scale = Vector2(0.7, 0.7)
		shard.add_child(spr)
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(26, 26)
		cs.shape = rect
		shard.add_child(cs)
		shard.global_position = global_position + Vector2(BODY / 2.0, BODY * 0.21 + offset)
		shard.set_meta("reflected", false)
		var dir: Vector2 = shard.global_position.direction_to(p.global_position)
		shard.set_meta("dir", dir)
		shard.body_entered.connect(_on_shard_body.bind(shard))
		shard.area_entered.connect(_on_shard_area.bind(shard))
		shard.set_physics_process(false)
		get_parent().add_child(shard)
		_drive_shard(shard)

## Manual drive via tween-less per-frame timer (Area2D has no physics tick of
## its own here; a 0.016s repeating timer keeps it dependency-free).
func _drive_shard(shard: Area2D) -> void:
	var tick := Timer.new()
	tick.wait_time = 0.016
	tick.autostart = true
	shard.add_child(tick)
	tick.timeout.connect(func() -> void:
		if not is_instance_valid(shard):
			tick.stop()
			return
		var dir: Vector2 = shard.get_meta("dir")
		var spd: float = 220.0 if bool(shard.get_meta("reflected")) else 110.0
		shard.global_position += dir * spd * 0.016
		if bool(shard.get_meta("reflected")) and is_instance_valid(self) \
				and shard.global_position.distance_to(global_position + Vector2(BODY / 2.0, BODY / 2.0)) < BODY * 0.58:
			_take_reflected_damage()
			shard.queue_free())
	get_tree().create_timer(8.0).timeout.connect(func() -> void:
		if is_instance_valid(shard):
			shard.queue_free())

func _on_shard_body(body: Node2D, shard: Area2D) -> void:
	if bool(shard.get_meta("reflected")):
		return
	if body.is_in_group("player") and body.has_method("take_damage"):
		GameManager.last_damage_source = BOSS_ID
		body.take_damage(1)
		shard.queue_free()

func _on_shard_area(area: Area2D, shard: Area2D) -> void:
	# Player attack (axe/fire) reflects the shard back at the Auditor.
	if area.is_in_group("projectile") and not bool(shard.get_meta("reflected")):
		shard.set_meta("reflected", true)
		shard.set_meta("dir", shard.global_position.direction_to(global_position + Vector2(BODY / 2.0, BODY / 2.0)))
		var spr := shard.get_child(0) as Sprite2D
		if spr:
			spr.modulate = Color(1.4, 1.6, 2.2, 1.0)
		AudioManager.play_sfx("powerup")

## Reflected shards damage the Auditor even outside VULNERABLE — the reward
## for the reflect skill-shot. Never fires once DEFEATED.
func _take_reflected_damage() -> void:
	if current_state == State.DEFEATED:
		return
	var hp_before := health
	health -= 2
	AudioManager.play_sfx("damage")
	BossVoiceSystem.say(self, BOSS_ID, "hurt")
	EffectSpawner.burst("explosion", global_position + Vector2(BODY / 2.0, BODY / 2.0))
	if is_instance_valid(_health_bar):
		_health_bar.set_health(health)
		_health_bar.flash_damage(maxi(health, 0))
	if health <= 0:
		die()
	else:
		_update_phase()

## Golden safe-zone platforms for the phase-3 endgame (GoldMine holders).
func _spawn_gold_platforms() -> void:
	for x_off: float in [-180.0, 180.0]:
		var plat := preload("res://src/level/one_way_platform.tscn").instantiate()
		plat.width = 110.0
		plat.global_position = global_position + Vector2(x_off, -90.0)
		get_parent().add_child(plat)
		var deck := plat.get_node_or_null("Deck")
		if deck:
			deck.color = Color(0.95, 0.8, 0.3, 1.0)  # gold
		EffectSpawner.burst("explosion", plat.global_position)

func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("take_damage"):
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
		GameManager.boss_contact_restart()

func _on_hitbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("projectile"):
		take_damage(1)
