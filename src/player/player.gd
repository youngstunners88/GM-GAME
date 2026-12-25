class_name Player
extends CharacterBody2D

enum Outfit { DEFAULT, MINER, CRYSTAL }

signal died

@export var walk_speed: float = 200.0
@export var jump_force: float = -430.0
@export var gravity: float = 1000.0
@export var stomp_bounce_force: float = -300.0
## Minimum downward speed for contact to count as a stomp — filters out
## brushing an enemy at the apex of a jump.
@export var stomp_min_fall_speed: float = 40.0
const STOMP_Y_MARGIN: float = 8.0
const LADDER_TOP_OUT_MARGIN: float = 44.0
@export var double_jump_force: float = -370.0
## Falling pulls harder than rising — same jump height (level gaps unchanged),
## ~15% less airtime, kills the floaty feel.
@export var fall_gravity_mult: float = 1.65
@export var max_fall_speed: float = 720.0
const FLOOR_PROBE_SPEED: float = 8.0
## px/s² — ~0.1s from standstill to full run on the ground.
@export var ground_accel: float = 2000.0
@export var ground_decel: float = 2800.0
@export var air_accel: float = 1400.0
@export var air_decel: float = 900.0
## Friction applied when moving faster than input speed in the same direction —
## lets dash/knockback/wall-jump momentum bleed off instead of hard-snapping.
@export var momentum_friction_floor: float = 1200.0
@export var momentum_friction_air: float = 350.0
## Bong "fly" power-up: hold jump/up to rise, release to drift down gently.
## No gravity while active — pure floaty control for the ~10s duration.
@export var fly_rise_speed: float = 260.0
@export var fly_sink_speed: float = 90.0

var current_outfit: Outfit = Outfit.DEFAULT
var _last_fall_speed: float = 0.0
## True from the killing blow until the respawn/game-over resolves. Guards
## die() against re-entry from multiple lethal hits in the same frame.
var _dying: bool = false

var steer_override_active: bool = false
var steer_override: float = 0.0

var level_speed_scale: float = 1.0
var level_jump_scale: float = 1.0
var level_gravity_scale: float = 1.0

var _ladder_zones: int = 0
var _climbing: bool = false
var _active_ladder: Node2D = null   # the ladder whose zone we're in (top-out)

var _stuck_anchor: Vector2 = Vector2.ZERO
var _stuck_timer: float = 0.0
var _heartbeat_fired: bool = false
const STUCK_LIMIT: float = 1.4       # seconds of "input held, no movement" before force-unstick

var _last_safe_position: Vector2 = Vector2.ZERO
var _prev_safe_position: Vector2 = Vector2.ZERO
var _safe_pos_timer: float = 0.0
@export var climb_speed: float = 150.0

@onready var sprite: LilBluntVisual = $Visual
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var camera: Camera2D = $Camera2D
@onready var smoke_spawn: Marker2D = $SmokeSpawn
@onready var hurtbox: Area2D = $Hurtbox
@onready var aura: Area2D = $Aura
@onready var power_up_handler: PowerUpHandler = $PowerUpHandler
@onready var input_handler: InputHandler = $InputHandler
@onready var wall_sparks: CPUParticles2D = $WallSparks
@onready var sprint_dust: CPUParticles2D = $SprintDust

func _ready() -> void:
	add_to_group("player")
	GameManager.reset_level()
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)
	hurtbox.body_entered.connect(_on_hurtbox_body_entered)
	aura.body_entered.connect(_on_aura_body_entered)
	ScreenShake.register_camera(camera)
	GameManager.blaze_celebration.connect(_on_blaze_celebration)

	if MobileInputHandler:
		MobileInputHandler.touch_jump.connect(_on_mobile_jump)
		MobileInputHandler.touch_dash.connect(_on_mobile_dash)

func set_movement_scale(speed_scale: float = 1.0, jump_scale: float = 1.0, gravity_scale: float = 1.0, anim_scale: float = 1.0) -> void:
	level_speed_scale = speed_scale
	level_jump_scale = jump_scale
	level_gravity_scale = gravity_scale
	if is_instance_valid(sprite):
		sprite.set_speed_scale(anim_scale)

func _physics_process(delta: float) -> void:
	if not StateMachine.is_playing():
		return

	# Roll the "last safe ground" buffer while grounded, ~2x/sec. Two slots so a
	# fall respawns at the sample before the lip, not the edge just left (see the
	# field comment). Cheap; runs every frame but only samples on the timer.
	if is_on_floor() and not _dying:
		_safe_pos_timer -= delta
		if _safe_pos_timer <= 0.0:
			_safe_pos_timer = 0.5
			_prev_safe_position = _last_safe_position if _last_safe_position != Vector2.ZERO else global_position
			_last_safe_position = global_position

	var speed_mult: float = power_up_handler.speed_multiplier
	var jump_mult: float = power_up_handler.jump_multiplier
	var sprint_mult: float = input_handler.get_sprint_multiplier()

	# Get movement input from keyboard OR mobile
	var movement_direction: float = input_handler.get_movement_direction()
	if MobileInputHandler:
		movement_direction = MobileInputHandler.get_movement_input()
	if steer_override_active and is_zero_approx(movement_direction):
		movement_direction = steer_override

	var wants_move: bool = movement_direction != 0.0 \
		or Input.is_action_pressed("move_up") or Input.is_action_pressed("move_down") \
		or input_handler.is_jump_pressed()
	if wants_move and not GameManager.has_power_up("fly"):
		if _stuck_anchor.distance_to(global_position) > 6.0:
			_stuck_anchor = global_position
			_stuck_timer = 0.0
		else:
			_stuck_timer += delta
			if _stuck_timer >= STUCK_LIMIT:
				_force_unstick()
				_stuck_timer = 0.0
				_stuck_anchor = global_position
	else:
		_stuck_anchor = global_position
		_stuck_timer = 0.0

	# Bong flight: hold jump/up to rise, otherwise sink slowly. Overrides all
	# normal gravity/wall/jump vertical logic for the duration. Trippy green
	# smoke trail sells the "lifted" fantasy.
	if GameManager.has_power_up("fly"):
		_update_fly(delta, movement_direction)
		return

	if _climbing:
		_update_climb(delta, movement_direction)
		return
	if _ladder_zones > 0 and (Input.is_action_pressed("move_up") or Input.is_action_pressed("move_down")):
		_climbing = true
		# A ladder is footing, like the ground: leaving it allows one air jump.
		input_handler.refresh_air_moves()
		velocity = Vector2.ZERO
		_last_fall_speed = 0.0  # else a stale pre-climb value can false-trigger a stomp mid-climb
		input_handler.is_wall_sliding = false
		wall_sparks.emitting = false
		return

	# Gravity — wall slide uses reduced gravity while pressing into the wall
	if not is_on_floor():
		var pressing_wall := is_on_wall() and movement_direction != 0
		if pressing_wall and velocity.y > 0:
			input_handler.is_wall_sliding = true
			velocity.y = minf(velocity.y + InputHandler.WALL_SLIDE_GRAVITY * delta,
					InputHandler.WALL_SLIDE_MAX_SPEED)
			wall_sparks.emitting = true
		else:
			input_handler.is_wall_sliding = false
			var g := gravity * level_gravity_scale * (fall_gravity_mult if velocity.y > 0.0 else 1.0)
			velocity.y = minf(velocity.y + g * delta, max_fall_speed)
			wall_sparks.emitting = false
		_last_fall_speed = velocity.y
	else:
		input_handler.is_wall_sliding = false
		wall_sparks.emitting = false
		if velocity.y >= 0.0:
			velocity.y = FLOOR_PROBE_SPEED
		var had_buffer := input_handler.jump_buffer_timer > 0
		# First frame back on the ground after a hard fall → landing squash.
		if input_handler.coyote_timer <= 0 and _last_fall_speed > 380.0 and not had_buffer:
			_play_land_squash()
		_last_fall_speed = 0.0
		input_handler.on_landed()
		if had_buffer:
			velocity.y = jump_force * jump_mult * level_jump_scale
			input_handler.reset_coyote()
			_play_jump_stretch()
			AudioManager.play_sfx("jump")

	# Variable jump height — release early to cut arc (Skill 3)
	if input_handler.is_jump_released() and velocity.y < 0:
		velocity.y *= 0.5

	# Movement + sprint — accelerate toward input speed instead of snapping.
	# Excess same-direction momentum (dash, knockback, wall jump) bleeds off
	# through gentler friction so those moves keep their punch.
	var direction := movement_direction
	if direction != 0:
		input_handler.handle_facing_direction(direction)
		var target_speed := direction * walk_speed * speed_mult * sprint_mult * level_speed_scale
		if signf(velocity.x) == signf(target_speed) and absf(velocity.x) > absf(target_speed):
			var friction := momentum_friction_floor if is_on_floor() else momentum_friction_air
			velocity.x = move_toward(velocity.x, target_speed, friction * delta)
		else:
			var accel := ground_accel if is_on_floor() else air_accel
			velocity.x = move_toward(velocity.x, target_speed, accel * delta)
	else:
		var decel := ground_decel if is_on_floor() else air_decel
		velocity.x = move_toward(velocity.x, 0.0, decel * delta)

	# Sprint dust — only when running fast on ground
	sprint_dust.emitting = is_on_floor() and direction != 0 and sprint_mult > 1.0

	# Jump — floor/coyote, wall jump, double jump
	if input_handler.is_jump_pressed():
		if is_on_floor() or input_handler.coyote_timer > 0:
			velocity.y = jump_force * jump_mult * level_jump_scale
			input_handler.reset_coyote()
			input_handler.refresh_air_moves()
			_play_jump_stretch()
			AudioManager.play_sfx("jump")
		elif input_handler.can_wall_jump():
			var wall_dir := -1.0 if input_handler.facing_right else 1.0
			velocity.x = wall_dir * input_handler.wall_jump_force.x * 1.2
			velocity.y = input_handler.wall_jump_force.y
			input_handler.is_wall_sliding = false
			input_handler.last_wall = -wall_dir
			_play_jump_stretch()
			AudioManager.play_sfx("jump")
		elif input_handler.consume_double_jump():
			# Big Mode KEEPS its double jump now (brief correction F) — it was
			# a pure downgrade before. Slightly heavier arc while big to sell
			# the mass without removing the ability.
			var dj := double_jump_force * jump_mult
			if GameManager.has_power_up("big"):
				dj *= 0.9
			velocity.y = dj * jump_mult * level_jump_scale
			input_handler.can_air_dash = true
			_play_jump_stretch()
			AudioManager.play_sfx("double_jump")
		else:
			input_handler.buffer_jump()

	if GameManager.has_power_up("big") and not is_on_floor() \
			and Input.is_action_just_pressed("move_down") and not _ground_pounding:
		_start_ground_pound()

	# Air dash (Tier 2 Skill 1) — horizontal dash in mid-air
	if Input.is_action_just_pressed("dash"):
		_try_air_dash()

	if _ground_pounding:
		velocity.y = ground_pound_speed
		_ground_pound_t += delta
		if is_on_floor() or _ground_pound_t >= GROUND_POUND_MAX_SEC:
			_resolve_ground_pound()

	_update_sprite_color()
	_update_tool_visual()
	sprite.facing_right = input_handler.facing_right
	sprite.moving = is_on_floor() and absf(velocity.x) > 10.0
	sprite.play_animation(_pick_animation())
	move_and_slide()
	# Torch heat shares the diamond damage aura — both burn enemies on contact.
	aura.monitoring = GameManager.has_power_up("diamond") or GameManager.has_power_up("torch")
	_check_pickaxe_breaks()
	GameManager.player_position = global_position

## Bong flight physics: hold jump/up to ascend, otherwise a slow chill sink.
## Horizontal control stays normal so you can steer to hard-to-reach places.
func _update_fly(delta: float, direction: float) -> void:
	var rising := Input.is_action_pressed("jump") or input_handler.jump_buffer_timer > 0.0
	if MobileInputHandler and MobileInputHandler.get_movement_input() == 0.0:
		pass  # movement handled below; jump comes through the buffer/signal
	if rising:
		velocity.y = -fly_rise_speed
	else:
		velocity.y = fly_sink_speed
	# Horizontal: same accel model as normal air control.
	if direction != 0:
		input_handler.handle_facing_direction(direction)
		var target := direction * walk_speed * power_up_handler.speed_multiplier * level_speed_scale
		velocity.x = move_toward(velocity.x, target, air_accel * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, air_decel * delta)
	# Puff a smoke trail every few frames for the lifted look.
	if Engine.get_physics_frames() % 8 == 0:
		emit_blaze_smoke()
	sprite.facing_right = input_handler.facing_right
	sprite.moving = absf(velocity.x) > 10.0
	move_and_slide()
	GameManager.player_position = global_position

func _check_pickaxe_breaks() -> void:
	if not GameManager.has_power_up("pickaxe"):
		return
	for i in range(get_slide_collision_count()):
		var contact := get_slide_collision(i)
		var collider := contact.get_collider()
		if collider == null or not collider.is_in_group("breakable") \
				or not collider.has_method("break_block"):
			continue
		# A floor contact's normal points along up_direction (0,-1 by default).
		if contact.get_normal().dot(up_direction) > 0.5:
			continue
		collider.break_block()

# ---- Big Mode ground pound (brief correction F) ---------------------------
var _ground_pounding: bool = false
@export var ground_pound_speed: float = 900.0
## Seconds the current pound has been running — drives the watchdog in
## _physics_process so a pound can never hang when the floor it shattered stops
## reporting is_on_floor(). A real slam resolves in well under half a second.
var _ground_pound_t: float = 0.0
const GROUND_POUND_MAX_SEC: float = 1.5

## Slam straight down fast; on landing, break breakables below and stun nearby
## enemies. Cancels horizontal control for the slam so it reads as committed.
func _start_ground_pound() -> void:
	_ground_pounding = true
	_ground_pound_t = 0.0
	velocity.y = ground_pound_speed
	velocity.x = 0.0
	_play_land_squash()
	AudioManager.play_sfx("jump")

## Called on landing: shatter breakable blocks touching us, stun enemies in a
## radius, shake the screen. Big Mode's payoff.
func _resolve_ground_pound() -> void:
	_ground_pounding = false
	ScreenShake.shake(0.3, 7.0)
	AudioManager.play_sfx("damage")
	# Break any breakable/secret wall we're standing on or beside.
	for i in range(get_slide_collision_count()):
		var collider := get_slide_collision(i).get_collider()
		if collider and collider.is_in_group("breakable") and collider.has_method("break_block"):
			collider.break_block()
	# Stun (damage) enemies within a short radius of the impact. Bosses keep
	# their own VULNERABLE-window contract (same reason _try_stomp excludes
	# them) -- a free AoE pound would otherwise bypass it.
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy is Node2D and is_instance_valid(enemy) \
				and not enemy.is_in_group("boss") \
				and global_position.distance_to(enemy.global_position) < 120.0 \
				and enemy.has_method("take_damage"):
			enemy.take_damage(1)

## Show the held tool sprite while a tool power-up is active.
func _update_tool_visual() -> void:
	if GameManager.has_power_up("bigaxe"):
		var axe_script: GDScript = load("res://src/combat/axe.gd")
		var consts: Dictionary = axe_script.get_script_constant_map()
		sprite.set_tool(str(consts["BIG_ART"]), float(consts["BIG_SCALE"]))
	elif GameManager.has_power_up("pickaxe"):
		sprite.set_tool("res://src/assets/sprites/sprite_item_pickaxe.png")
	elif GameManager.has_power_up("torch"):
		sprite.set_tool("res://src/assets/sprites/sprite_item_torch.png")
	elif GameManager.current_level == 3:
		sprite.set_tool("res://src/assets/sprites/sprite_item_golden_revolver.png", 0.9)
	else:
		sprite.set_tool("")

func _update_sprite_color() -> void:
	# Tints over the real sprite art; WHITE = untinted.
	if GameManager.has_power_up("diamond"):
		sprite.color = Color(0.55, 1.0, 1.0, 0.95)
	elif GameManager.has_power_up("purple"):
		sprite.color = Color(0.85, 0.6, 1.0, 0.95)
	elif GameManager.has_power_up("blaze"):
		sprite.color = Color(0.7, 1.0, 0.6, 0.95)
	elif GameManager.has_power_up("big"):
		sprite.color = Color(1.0, 0.7, 0.7, 0.95)
	elif GameManager.has_power_up("torch"):
		sprite.color = Color(1.0, 0.85, 0.65, 1.0)
	elif GameManager.has_power_up("fly"):
		sprite.color = Color(0.6, 1.0, 0.75, 0.95)
	else:
		sprite.color = Color.WHITE

## Movement-state → animation name; one-shots (attack/hurt/death) are played
## directly at their trigger sites and hold via LilBluntVisual.
func _pick_animation() -> String:
	if not is_on_floor():
		return "jump_up" if velocity.y < 0.0 else "jump_down"
	return "run" if absf(velocity.x) > 10.0 else "idle"

## Stretch on launch, snap back — skipped in big mode to avoid fighting PowerUpHandler.
func _play_jump_stretch() -> void:
	if GameManager.has_power_up("big"):
		return
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(0.7, 1.4), 0.06)
	tween.tween_property(self, "scale", Vector2.ONE, 0.14)

## Squash on land.
func _play_land_squash() -> void:
	if GameManager.has_power_up("big"):
		return
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.4, 0.7), 0.05)
	tween.tween_property(self, "scale", Vector2.ONE, 0.12)

func emit_blaze_smoke() -> void:
	var puff := preload("res://src/effects/smoke_puff.tscn").instantiate()
	puff.global_position = smoke_spawn.global_position
	var base_dir := Vector2.RIGHT if input_handler.facing_right else Vector2.LEFT
	puff.direction = base_dir + Vector2(velocity.x * 0.3 / walk_speed, 0.0)
	get_tree().current_scene.add_child(puff)

func _on_blaze_celebration() -> void:
	if not is_instance_valid(sprite):
		return
	# Ring of smoke — 8 puffs thrown outward, not the usual single trail puff.
	for i in range(8):
		var puff := preload("res://src/effects/smoke_puff.tscn").instantiate()
		puff.global_position = smoke_spawn.global_position
		var ang := TAU * float(i) / 8.0
		puff.direction = Vector2(cos(ang), sin(ang))
		get_tree().current_scene.add_child.call_deferred(puff)

	# 360 spin + squash/stretch pop, then settle back exactly where it started
	# (base_scale captured live so a Mushroom-grown Lil Blunt doesn't shrink).
	var base_scale: Vector2 = sprite.scale
	var tw := create_tween()
	tw.tween_property(sprite, "rotation", sprite.rotation + TAU, 0.45) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(sprite, "scale", base_scale * 1.35, 0.12) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(sprite, "scale", base_scale, 0.18) \
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.finished.connect(func() -> void:
		if is_instance_valid(sprite):
			sprite.rotation = 0.0
			sprite.scale = base_scale)

	_pop_celebration_word()

## Floating hype word over Lil Blunt's head. Node2D-parented to the scene (not
## the player) so it doesn't inherit the spin we just started.
func _pop_celebration_word() -> void:
	var words := ["BLAAAZE!", "SO CHILL", "LEVITATIN'", "PUFF PUFF!", "VIBES!"]
	var label := Label.new()
	label.text = words[randi() % words.size()]
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", Color(0.55, 1.0, 0.45))
	label.add_theme_constant_override("outline_size", 7)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.z_index = 100
	label.global_position = global_position + Vector2(-60, -90)
	get_tree().current_scene.add_child(label)
	var t := create_tween()
	t.tween_property(label, "global_position:y", label.global_position.y - 60, 0.9) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(label, "modulate:a", 0.0, 0.9)
	t.finished.connect(label.queue_free)

func take_damage(amount: int) -> void:
	if not StateMachine.is_playing() or power_up_handler.invincible_timer > 0:
		return
	GameManager.take_damage(amount)
	ComboSystem.break_combo()
	ScreenShake.shake(0.2, 5.0)
	if GameManager.player_health <= 0:
		# Bark here (not in die()) so it fires exactly once on the killing blow.
		AudioManager.play_bark("vo_death", 5.0)
		die()
	else:
		_hitstop()
		sprite.play_animation("hurt")
		velocity.y = -260.0
		velocity.x = -240.0 if input_handler.facing_right else 240.0
		power_up_handler.activate_invincibility(1.0)
		AudioManager.play_sfx("damage")
		# Lil Blunt's own voice. Safe in this branch only: the fatal case took
		# the die() path above, so vo_hurt can never double up with vo_death.
		AudioManager.play_bark("vo_hurt", 4.0)

var _hitstop_token: int = 0
func _hitstop(duration: float = 0.07) -> void:
	_hitstop_token += 1
	var my_token := _hitstop_token
	Engine.time_scale = 0.05
	var t := get_tree().create_timer(duration, true, false, true)
	t.timeout.connect(func() -> void:
		if my_token == _hitstop_token:
			Engine.time_scale = 1.0)

## Ladder zone refcount — called by ladder.gd on Area2D enter/exit. Tracks the
## active ladder node so top-out has geometry to target (brief correction E).
func enter_ladder_zone(ladder: Node2D = null) -> void:
	_ladder_zones += 1
	if ladder != null:
		_active_ladder = ladder

func exit_ladder_zone(ladder: Node2D = null) -> void:
	_ladder_zones = maxi(0, _ladder_zones - 1)
	if _ladder_zones == 0:
		_climbing = false
		_active_ladder = null

func _update_climb(delta: float, movement_direction: float) -> void:
	var vertical := Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	# Top-out: at/above the ladder top and still pushing up → stand on top.
	if vertical < 0.0 and _active_ladder != null and is_instance_valid(_active_ladder) \
			and _active_ladder.has_method("top_y") \
			and global_position.y <= _active_ladder.top_y() + LADDER_TOP_OUT_MARGIN:
		_top_out_ladder()
		return
	velocity.y = vertical * climb_speed
	velocity.x = movement_direction * climb_speed * 0.6
	# Hands on the rungs draw him to the middle of the ladder unless he steers.
	if is_zero_approx(movement_direction) and is_instance_valid(_active_ladder):
		velocity.x = clampf((_active_ladder.global_position.x - collision.global_position.x) / delta, -climb_speed, climb_speed)
	if input_handler.is_jump_pressed():
		_climbing = false
		velocity.y = jump_force * power_up_handler.jump_multiplier
		_play_jump_stretch()
		AudioManager.play_sfx("jump")
		move_and_slide()
		return
	move_and_slide()
	if is_on_floor() and vertical > 0.0:
		_climbing = false

## Place the player at the ladder's top-exit position, then push out of any
## overlap so they land on the surface with clearance instead of inside it.
func _top_out_ladder() -> void:
	_climbing = false
	velocity = Vector2.ZERO
	var target: Vector2 = _active_ladder.top_exit_position()
	_ladder_zones = 0
	_active_ladder = null
	global_position = Vector2(target.x, target.y)
	resolve_grow_overlap()
	AudioManager.play_sfx("jump")
	_play_jump_stretch()

func resolve_grow_overlap() -> void:
	var anchor: Vector2 = global_position
	for _i in range(24):
		# recovery_as_collision=true (4th arg) is REQUIRED to detect a body that
		# is already overlapping with zero motion — a plain move_and_collide(ZERO)
		# reports nothing at rest, which would make this a silent no-op.
		var col := move_and_collide(Vector2.ZERO, true, 0.08, true)
		if col == null:
			return  # free
		var depth: float = col.get_depth()
		if depth <= 0.0:
			depth = 4.0  # fallback if a driver reports 0 depth
		# Slide out along the contact normal by the penetration depth (+epsilon so
		# the next probe doesn't re-detect the same skin-thin overlap).
		global_position += col.get_normal() * (depth + 0.5)
	# Could not converge (impossible pocket — not a real level case): don't leave
	# him buried; put him back where he was and let normal physics take over.
	if move_and_collide(Vector2.ZERO, true, 0.08, true) != null:
		global_position = anchor

func _force_unstick() -> void:
	_climbing = false
	_ladder_zones = 0
	_dying = false
	_ground_pounding = false
	velocity = Vector2.ZERO
	resolve_grow_overlap()
	if not _heartbeat_fired:
		_heartbeat_fired = true
		push_warning("[HEARTBEAT] player stuck > %.1fs while trying to move — force-unstuck at %s (root cause still under investigation)" % [STUCK_LIMIT, str(global_position)])

## Falling into a pit — a HARD fail. Plays a devastating sound, costs a LIFE
## (not just health), and respawns at the last checkpoint if lives remain;
## out of lives ends the run to the main menu. Called by the level kill zone.
func pit_death() -> void:
	if StateMachine.is_dead() or _dying:
		return
	_dying = true
	AudioManager.play_sfx("fall")
	# "fall" is environmental; the bark is Lil Blunt's own reaction, so they
	# complement rather than duplicate. The 5s per-id cooldown covers the
	# pit-death-then-real-die() sequence when this was the last life.
	AudioManager.play_bark("vo_death", 5.0)
	ScreenShake.shake(0.5, 10.0)
	# Heatmap: pits are obstacle deaths; surviving ones count as a retry.
	Web3Bridge.report_metric("death", {"obstacle": "pit"})
	# Unified with the enemy/boss death path (R2): one respawn/game-over helper
	# so pit and combat deaths can never diverge again.
	_respawn_or_game_over()

func die() -> void:
	if _dying:
		return
	_dying = true
	# Take the death state ourselves. From LEVEL_COMPLETE (boss just won) this
	# is refused, which is correct: abort the death rather than wedge the SM.
	if not StateMachine.is_dead():
		if not StateMachine.change_state(StateMachine.State.GAME_OVER):
			_dying = false
			return
	# AgentMail digest hook: attribute the death to the active boss (if any)
	# so the weekly email can say "you died to the Tax Collector N times".
	if BossVoiceSystem._active_boss_id != "":
		Web3Bridge.report_event("death", {"boss": BossVoiceSystem._active_boss_id})
	var src := BossVoiceSystem._active_boss_id
	if src == "":
		src = GameManager.last_damage_source
	if src != "":
		Web3Bridge.report_metric("death", {"enemy": src})
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ZERO, 0.5)
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	tween.finished.connect(_on_death_anim_done)

func _on_death_anim_done() -> void:
	died.emit()
	_respawn_or_game_over()

func _respawn_or_game_over() -> void:
	if GameManager.lose_life():
		# Out of lives — real game over, fade to menu. GAME_OVER is already the
		# current state on the die() path; assert it on the pit path too.
		if not StateMachine.is_dead():
			StateMachine.change_state(StateMachine.State.GAME_OVER)
		var wipe_level := GameManager.current_level
		GameManager.clear_checkpoint(wipe_level)
		GameManager.refill_run()
		var t := create_tween()
		t.tween_property(self, "modulate:a", 0.0, 0.5)
		await get_tree().create_timer(1.2).timeout
		SceneRouter.load_scene(GameManager.level_scene(wipe_level), SceneRouter.Transition.FADE)
		return
	Web3Bridge.report_metric("retry", {})
	var checkpoint := GameManager.get_checkpoint(GameManager.current_level)
	if checkpoint != Vector2.ZERO:
		global_position = checkpoint + Vector2(0, -50)
		GameManager.rollback_to_checkpoint()
	elif _prev_safe_position != Vector2.ZERO:
		global_position = _prev_safe_position + Vector2(0, -10)
	elif _last_safe_position != Vector2.ZERO:
		global_position = _last_safe_position + Vector2(0, -10)
	else:
		global_position = GameManager.player_position + Vector2(0, -260)
	GameManager.player_health = GameManager.max_health
	GameManager.health_changed.emit(GameManager.player_health)
	scale = Vector2.ONE
	modulate.a = 1.0
	velocity = Vector2.ZERO
	power_up_handler.activate_invincibility(1.5)
	if not StateMachine.is_playing():
		StateMachine.change_state(StateMachine.State.PLAYING)
	_dying = false

func _on_hurtbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("collectible") and area.has_method("collect"):
		area.collect()
	elif area.is_in_group("powerup") and area.has_method("collect"):
		area.collect()

func _on_hurtbox_body_entered(body: Node2D) -> void:
	# Pickaxe shatters boulders instead of them hurting us.
	if GameManager.has_power_up("pickaxe") and body.has_method("smash"):
		body.smash()
		return
	if body.is_in_group("enemy"):
		if _try_stomp(body):
			return
		if body.has_method("deal_damage"):
			body.deal_damage(self)
	elif body.is_in_group("hazard"):
		take_damage(1)

func _try_stomp(body: Node2D) -> bool:
	if _climbing:
		return false  # ladder contact uses the enemy's normal deal_damage path
	if body.is_in_group("boss"):
		return false
	if not body.has_method("take_damage"):
		return false
	if body.get("is_dead") == true:
		return false  # don't re-stomp a corpse mid-death-tween
	var falling: bool = velocity.y > stomp_min_fall_speed \
			or _last_fall_speed > stomp_min_fall_speed
	if not falling:
		return false
	if global_position.y >= body.global_position.y - STOMP_Y_MARGIN:
		return false
	body.take_damage(1)
	_ground_pounding = false  # a pound resolves as a stomp, doesn't fight the bounce
	velocity.y = stomp_bounce_force
	input_handler.refresh_air_moves()
	_play_jump_stretch()
	AudioManager.play_sfx("jump")
	ComboSystem.add_score(20)
	return true

func _on_aura_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy") and body.has_method("take_damage"):
		body.take_damage(1)

## Switch player visual outfit by level theme.
func set_outfit(outfit: Outfit) -> void:
	current_outfit = outfit
	sprite.set_outfit(outfit)

func _on_mobile_jump() -> void:
	input_handler.buffer_jump()

func _on_mobile_dash() -> void:
	_try_air_dash()

## Shared keyboard/mobile air dash: flat horizontal burst — zeroing vertical
## speed is what makes it read as a punch instead of a nudge mid-fall.
func _try_air_dash() -> void:
	if not input_handler.is_air_dash_available():
		return
	# The axis can be ANALOG (touch stick, gamepad): a light tilt must still dash
	# at full punch, so only its sign picks the direction.
	var dash_dir := signf(input_handler.get_movement_direction())
	if dash_dir == 0:
		dash_dir = 1.0 if input_handler.facing_right else -1.0
	velocity.x = dash_dir * InputHandler.AIR_DASH_SPEED
	velocity.y = 0.0
	input_handler.consume_air_dash()
	EffectSpawner.burst("dash_trail", global_position)
	AudioManager.play_sfx("dash")
