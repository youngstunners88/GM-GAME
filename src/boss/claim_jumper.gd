extends BossBase
## Boss 3 — The Claim Jumper (Bandit). Lobs dynamite that lands ON the player's
## position (telegraphed danger zones); phase escalation adds more sticks and
## faster patrol, with increasingly unhinged taunts. Final phase rains dynamite.

const BOSS_ID := "bandit"
const DYNAMITE := preload("res://src/boss/dynamite.tscn")

enum State { PATROL, THROW, VULNERABLE }

const BODY := 280.0

@export var patrol_speed: float = 290.0
@export var throw_cooldown: float = 0.85
## Floor under any chasing state's speed, so a throw never stops him dead.
const MIN_CHASE_SPEED: float = 280.0

const VULNERABLE_DRIFT: float = 250.0

const VULNERABLE_SEPARATION: float = 96.0

const CHASE_SEPARATION: float = 200.0

const LUNGE_MIN: float = 118.0

const MAX_VULN_DAMAGE_PER_WINDOW: int = 3
var _vuln_damage: int = 0

@export var vulnerable_time: float = 0.7

var current_state: State = State.PATROL
## Drives the THROW commitment and the VULNERABLE window.
var state_timer: float = 0.0
var throw_timer: float = 0.0
var direction: float = 1.0
var _hop_cooldown: float = 0.0
var _air_hop_ready: bool = false
const WALK_ACCEL: float = 620.0
const TURN_DECEL: float = 1400.0
const TURN_DEAD_ZONE: float = 34.0

const SURGE_INTERVAL: float = 2.4
const SURGE_DURATION: float = 0.65
const SURGE_SPEED_MULT: float = 1.6
## Last player position; _ground_chase derives the player's velocity from it
## so the standoff matches their speed.
var _last_player_x: float = 0.0
var _last_player_y: float = 0.0
var _surge_t: float = 0.0
var _surge_active: bool = false
## True on any frame `_clamp_to_arena()` held him at an arena bound.
var _clamp_blocked: bool = false
## Clears ~196px at gravity 980 — same envelope the Auditor uses.
const HOP_VELOCITY: float = -620.0
## Total airtime of one hop: 2 * |HOP_VELOCITY| / gravity ≈ 1.265s. Used to size
## the hop's horizontal commit so he LANDS on the player's x instead of
## overshooting (see the PATROL hop block).
const HOP_AIRTIME: float = -2.0 * HOP_VELOCITY / 980.0
## Second half of the double jump, spent mid-air.
const AIR_HOP_VELOCITY: float = -560.0

## Assigned, NOT redeclared: EnemyBase already owns `sprite`, and shadowing
## it is a parse error that leaves this entire script unattached.
@onready var boss_sprite: BossSprite = $ColorRect
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var hitbox: Area2D = $Hitbox
@onready var hitbox_shape: CollisionShape2D = $Hitbox/CollisionShape2D

func _ready() -> void:
	max_health = 18
	health = max_health
	phase_thresholds = [12, 6]
	add_to_group("enemy")
	add_to_group("boss")
	boss_sprite.color = Color(0.6, 0.4, 0.2, 1.0)
	boss_sprite.size = Vector2(BODY, BODY)
	collision.position = Vector2(BODY / 2.0, BODY / 2.0)
	hitbox.position = Vector2(BODY / 2.0, BODY / 2.0)
	var contact_core := RectangleShape2D.new()
	contact_core.size = Vector2(BODY * 0.62, BODY * 0.78)
	hitbox_shape.shape = contact_core
	hitbox.body_entered.connect(_on_hitbox_body_entered)
	hitbox.area_entered.connect(_on_hitbox_area_entered)
	boss_display_name = "The Claim Jumper"
	throw_timer = 1.2
	_setup_health_bar()
	BossVoiceSystem.set_active(self, BOSS_ID)
	BossVoiceSystem.say(self, BOSS_ID, "intro", true)

var arena_min: Vector2 = Vector2.ZERO
var arena_max: Vector2 = Vector2.ZERO

## Half of the body. The origin is the TOP-LEFT, so the centre — the thing
## that actually has to stay inside the arena — is origin + this.
const HALF_BODY: float = BODY / 2.0

const ARENA_EDGE_MARGIN: float = 24.0

func _clamp_to_arena() -> bool:
	if arena_max == Vector2.ZERO:
		return false
	var lo_x: float = arena_min.x + ARENA_EDGE_MARGIN
	var hi_x: float = maxf(lo_x, arena_max.x - ARENA_EDGE_MARGIN)
	var centre_x: float = global_position.x + HALF_BODY
	var clamped_x: float = clampf(centre_x, lo_x, hi_x)
	var did_clamp := false
	if not is_equal_approx(clamped_x, centre_x):
		global_position.x += clamped_x - centre_x
		velocity.x = 0.0
		did_clamp = true
	# Only the FLOOR is clamped, not the ceiling: he hops, and pinning his
	# maximum height would cancel the hop mid-air.
	if global_position.y > arena_max.y:
		global_position.y = arena_max.y
		if velocity.y > 0.0:
			velocity.y = 0.0
	return did_clamp

const LEDGE_PROBE_MARGIN: float = 16.0
const LEDGE_PROBE_DROP: float = 120.0

## True when there is NO floor ahead in `facing` — i.e. the next step walks off
## a ledge. Belt and braces alongside the arena clamp: the clamp stops him
## leaving the arena box, this stops him walking into a pit INSIDE it.
func _ledge_ahead(facing: float) -> bool:
	if arena_max != Vector2.ZERO:
		var centre_x: float = global_position.x + HALF_BODY
		var probe_x: float = centre_x + HALF_BODY * facing + LEDGE_PROBE_MARGIN * facing
		if probe_x >= arena_max.x or probe_x <= arena_min.x:
			return false
	var space := get_world_2d().direct_space_state
	# Cast from just above his feet, ahead of the body, straight down. Body is
	# BODYxBODY with its ORIGIN AT THE TOP-LEFT (collision sits at +HALF_BODY),
	# so the feet are at origin.y + BODY and the centre at origin.x + HALF_BODY.
	var foot_y: float = global_position.y + BODY
	var toe_x: float = global_position.x + HALF_BODY + HALF_BODY * facing
	var from := Vector2(toe_x + LEDGE_PROBE_MARGIN * facing, foot_y - 8.0)
	var params := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, LEDGE_PROBE_DROP))
	# World geometry only (layer 1) — never treat the player or a pickup as floor.
	params.collision_mask = 1
	params.exclude = [get_rid()]
	return space.intersect_ray(params).is_empty()

const HOP_REACH: float = 300.0

func _gap_crossable(facing: float) -> bool:
	var space := get_world_2d().direct_space_state
	var foot_y: float = global_position.y + BODY
	for dist: float in [140.0, 200.0, 260.0, HOP_REACH]:
		var from := Vector2(global_position.x + HALF_BODY + dist * facing, foot_y - 190.0)
		var params := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, 310.0))
		params.collision_mask = 1
		params.exclude = [get_rid()]
		if not space.intersect_ray(params).is_empty():
			return true
	return false

func _higher_ground_ahead(facing: float) -> bool:
	var space := get_world_2d().direct_space_state
	var foot_y: float = global_position.y + BODY
	for dist: float in [140.0, 200.0, 260.0, HOP_REACH]:
		var from := Vector2(global_position.x + HALF_BODY + dist * facing, foot_y - 190.0)
		# Cast DOWN only to 40px above the current feet — a hit means ground that
		# is meaningfully higher than where he stands, i.e. an actual ledge.
		var params := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, 150.0))
		params.collision_mask = 1
		params.exclude = [get_rid()]
		if not space.intersect_ray(params).is_empty():
			return true
	return false

func _ground_chase(delta: float, speed: float, min_separation: float = 0.0) -> bool:
	_surge_t += delta
	if not _surge_active and _surge_t >= SURGE_INTERVAL:
		_surge_active = true
		_surge_t = 0.0
	if _surge_active:
		speed *= SURGE_SPEED_MULT
		if _surge_t >= SURGE_DURATION:
			_surge_active = false
			_surge_t = 0.0
	var pl := get_tree().get_first_node_in_group("player")
	var dx: float = 0.0
	var have_player := false
	if pl:
		have_player = true
		dx = pl.global_position.x - (global_position.x + HALF_BODY)
		if absf(dx) > TURN_DEAD_ZONE:
			direction = signf(dx)
	# Ease into the target speed so he reads as heavy, not robotic.
	var target_vx: float = speed * direction
	if _surge_active and have_player:
		if absf(dx) <= LUNGE_MIN:
			target_vx = 0.0  # arrived just outside contact — don't self-trigger the run-reset
	elif have_player and min_separation > 0.0 and absf(dx) < min_separation:
		var player_vx: float = (pl as Node2D).global_position.x - _last_player_x
		player_vx = player_vx / maxf(delta, 0.0001)
		target_vx = clampf(player_vx, -speed, speed)
		if absf(dx) < min_separation * 0.6:
			target_vx += -signf(dx) * speed * 0.25
			target_vx = clampf(target_vx, -speed, speed)
	if have_player:
		_last_player_x = (pl as Node2D).global_position.x
		_last_player_y = (pl as Node2D).global_position.y
	var rate: float = (TURN_DECEL
		if signf(target_vx) != signf(velocity.x) and not is_zero_approx(velocity.x)
		else WALK_ACCEL)
	velocity.x = move_toward(velocity.x, target_vx, rate * delta)
	var at_ledge := false
	if is_on_floor() and not is_zero_approx(target_vx):
		at_ledge = _ledge_ahead(signf(target_vx))
		if at_ledge:
			velocity.x = 0.0
	velocity.y += 980.0 * delta
	move_and_slide()
	_clamp_blocked = _clamp_to_arena()
	return at_ledge

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	var pl_face := get_tree().get_first_node_in_group("player")
	if pl_face:
		var fdx: float = pl_face.global_position.x - (global_position.x + HALF_BODY)
		if absf(fdx) > TURN_DEAD_ZONE:
			boss_sprite.set_facing(fdx > 0.0)

	throw_timer -= delta
	_hop_cooldown -= delta
	state_timer -= delta

	match current_state:
		State.PATROL:
			var pl := get_tree().get_first_node_in_group("player")
			var at_ledge: bool = _ground_chase(delta, patrol_speed, CHASE_SEPARATION)
			var reference_y: float = pl.global_position.y if pl != null else _last_player_y
			var already_high_enough: bool = global_position.y < reference_y - 400.0
			if is_on_floor() and _hop_cooldown <= 0.0 and not already_high_enough:
				# A ledge only justifies a hop when there is somewhere to LAND.
				# Otherwise he holds the lip: still blocking the arena, never
				# suiciding into the void.
				var want_hop := is_on_wall() or (at_ledge and _gap_crossable(direction))
				if pl and pl.global_position.y < global_position.y - 80.0 and _higher_ground_ahead(direction):
					want_hop = true
				if want_hop:
					velocity.y = HOP_VELOCITY
					var pdx: float = (pl.global_position.x - (global_position.x + HALF_BODY)) if pl else direction * HOP_REACH
					var target_pdx: float = pdx
					if pl and absf(pdx) > CHASE_SEPARATION:
						target_pdx = pdx - signf(pdx) * CHASE_SEPARATION
					elif pl:
						target_pdx = 0.0
					velocity.x = clampf(target_pdx / HOP_AIRTIME, -patrol_speed, patrol_speed)
					_hop_cooldown = 0.7
					_air_hop_ready = true
			if _air_hop_ready and not is_on_floor() and velocity.y > -120.0 and not already_high_enough:
				velocity.y = AIR_HOP_VELOCITY
				_air_hop_ready = false
				var kick := create_tween()
				kick.tween_property(boss_sprite, "scale", Vector2(0.75, 1.3), 0.08)
				kick.tween_property(boss_sprite, "scale", Vector2(1.0, 1.0), 0.12)
			if is_on_floor() and velocity.y >= 0.0:
				_air_hop_ready = false
			if throw_timer <= 0:
				_throw_dynamite()

		State.THROW:
			_ground_chase(delta, maxf(patrol_speed * 0.72, MIN_CHASE_SPEED), CHASE_SEPARATION)
			if state_timer <= 0.0:
				_begin_vulnerable()

		State.VULNERABLE:
			_ground_chase(delta, VULNERABLE_DRIFT, VULNERABLE_SEPARATION)
			_clamp_to_arena()
			boss_sprite.modulate = Color(1.0, 0.3, 0.3, 1.0) if fmod(state_timer, 0.2) < 0.1 else Color(1.0, 0.1, 0.1, 1.0)
			if state_timer <= 0.0:
				_end_vulnerable()

## Opens the damage window (`take_damage()` requires it); shrinks per phase.
func _begin_vulnerable() -> void:
	current_state = State.VULNERABLE
	_vuln_damage = 0
	state_timer = maxf(0.45, vulnerable_time - 0.15 * (current_phase - 1))

## Shared exit from VULNERABLE (timeout or damage cap).
func _end_vulnerable() -> void:
	current_state = State.PATROL
	boss_sprite.modulate = Color(1, 1, 1, 1)
	# The next throw's cooldown starts when the window ends.
	throw_timer = maxf(0.8, throw_cooldown - 0.3 * (current_phase - 1))

## Accelerate patrol + taunt on phase transition (BossBase calls this).
func _on_phase_changed() -> void:
	if current_phase >= 2:
		patrol_speed = 335.0
		BossVoiceSystem.say(self, BOSS_ID, "phase50", true)
	if current_phase >= 3:
		patrol_speed = 385.0
		BossVoiceSystem.say(self, BOSS_ID, "phase25", true)
		ScreenShake.medium()

func _throw_dynamite() -> void:
	current_state = State.THROW
	state_timer = 0.4
	_air_hop_ready = false
	var p := get_tree().get_first_node_in_group("player")
	var target := global_position + Vector2(120 * (1.0 if direction > 0 else -1.0), -60)
	if p:
		target = p.global_position + Vector2(0, -80)
	var count: int = [0, 1, 2, 3][current_phase]
	var delay: float = maxf(1.3, 2.0 - 0.35 * (current_phase - 1))
	for i in range(count):
		var dyn := DYNAMITE.instantiate()
		dyn.global_position = target + Vector2((i - float(count - 1) / 2.0) * 70.0, 0)
		dyn.explosion_delay = delay
		get_parent().add_child(dyn)
	AudioManager.play_sfx("throw")

func take_damage(amount: int) -> void:
	if is_dead or current_state != State.VULNERABLE:
		return
	health -= amount
	AudioManager.play_sfx("damage")
	BossVoiceSystem.say(self, BOSS_ID, "hurt")
	var tween := create_tween()
	tween.tween_property(boss_sprite, "modulate", Color(4.0, 0.25, 0.25, 1), 0.05)
	tween.tween_property(boss_sprite, "modulate", Color(1, 1, 1, 1), 0.05)
	_update_health_bar()
	if health <= 0:
		die()
		return
	_check_phase_change()
	_vuln_damage += amount
	if _vuln_damage >= MAX_VULN_DAMAGE_PER_WINDOW:
		_end_vulnerable()

func die() -> void:
	is_dead = true
	# Progression + boss NFT; the gm_harness fast-kill skips only this credit.
	if not preload("res://src/debug/harness_hooks.gd").skip_boss_credit(self):
		GameManager.mark_boss_defeated("claim_jumper")
	# Episode 2 starts after this boss: its models load a little per frame during the death tween and the film.
	TransitionDirector.prewarm(GameManager.EPISODE2_SCENE)
	# fade_out_music also empties the playlist, so nothing restarts the theme.
	AudioManager.fade_out_music(0.8)
	BossVoiceSystem.say(self, BOSS_ID, "death", true)
	BossVoiceSystem.clear_active()
	set_physics_process(false)
	GameManager.add_score(750)
	ScreenShake.shake(0.6, 10.0)
	hitbox.set_deferred("monitorable", false)
	hitbox.set_deferred("monitoring", false)
	StateMachine.change_state(StateMachine.State.LEVEL_COMPLETE)
	ScreenShake.zoom_to(1.0, 0.6)
	AudioManager.play_voice("game_complete")
	ScreenShake.heavy()
	# Gold Rush Auction settlement: pro-rata XAUT payout against the enemy reserve.
	var player_contribution := GoldMineSystem.gold_balance + GoldMineSystem.auction_gold_pool
	var enemy_reserve := 50  # Strategic Reserve baseline contribution
	var total_pool := player_contribution + enemy_reserve
	GoldMineSystem.forfeit_to_auction(GoldMineSystem.gold_balance)
	var xaut_won := GoldMineSystem.settle_auction(player_contribution, total_pool)
	# Treasury revenue distribution from boss "operations" — 50/20/20/10 split
	var treasury_payout := 100
	GoldMineSystem.distribute_treasury_revenue(treasury_payout)
	GameManager.save_session()
	if is_instance_valid(health_bar):
		health_bar.queue_free()
	health_bar = null
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ZERO, 1.0)
	tween.parallel().tween_property(self, "rotation", PI * 4, 1.0)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 1.0)
	await tween.finished
	# Mark the whole campaign cleared (unlocks all realms for Continue/select).
	GameManager.highest_unlocked_level = GameManager.LEVEL_SEQUENCE.size()
	var victory := Label.new()
	victory.text = "SMOKE REALM COMPLETE!  XAUT payout: %d  Fort Knox shares: %d" % [xaut_won, GoldMineSystem.fort_knox_shares]
	victory.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory.position = global_position - Vector2(150, 75)
	victory.add_theme_font_size_override("font_size", 20)
	get_tree().current_scene.add_child(victory)
	await TransitionDirector.compile_with_bar()
	var cutscene := preload("res://src/level/stage3_boss_defeat_cutscene.gd").new()
	get_tree().current_scene.add_child(cutscene)
	cutscene.keep_cover = true        # its last frame (Lil Blunt in the cart) covers the cut into Episode 2
	cutscene.play()
	await cutscene.finished
	var cover: Control = cutscene.make_cover()
	cutscene.queue_free()
	queue_free()
	GameManager.ep2_story_unlocked = true    # earned by beating the boss: no code screen in the middle of the hand-off
	TransitionDirector.go(GameManager.next_level_scene(3), "", "", cover)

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
		if is_dead:
			return
		GameManager.last_damage_source = BOSS_ID
		BossVoiceSystem.say(self, BOSS_ID, "mock")
		GameManager.boss_contact_restart()

func _on_hitbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("projectile"):
		take_damage(1)
