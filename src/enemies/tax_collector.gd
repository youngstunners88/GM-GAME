extends EnemyBase

enum State { PATROL, ALERT, PURSUE }

@export var patrol_speed: float = 60.0
@export var patrol_distance: float = 200.0
## Pursuit must outpace patrol or closing distance reads as "nothing changed".
@export var pursue_speed: float = 105.0
@export var detect_x: float = 520.0
@export var detect_y: float = 220.0
@export var pursue_keep_x: float = 1600.0
@export var pursue_keep_y: float = 600.0
## Telegraph before the chase starts. Deliberately generous.
@export var alert_time: float = 0.5
## Give up only after the player has been clear this long. Without this
## hysteresis the enemy oscillates between PURSUE and PATROL on the boundary.
@export var lose_interest_time: float = 3.0
@export var jump_force: float = -430.0
@export var max_jump_gap: float = 80.0

const GRAVITY: float = 980.0

var start_x: float = 0.0
var moving_right: bool = true
var state: State = State.PATROL

var _alert_timer: float = 0.0
var _out_of_range_timer: float = 0.0
var _jump_cooldown: float = 0.0
## Re-target on a timer rather than every frame — see _physics_process.
var _retarget_timer: float = 0.0
var _player: Node2D = null

func _ready() -> void:
    super._ready()
    start_x = global_position.x
    analytics_id = "tax"
    patrol_speed *= DifficultyManager.tax_speed_scale
    pursue_speed *= DifficultyManager.tax_speed_scale
    if sprite:
        sprite.z_index = -1

func _physics_process(delta: float) -> void:
    if is_on_floor() and velocity.y > 0.0:
        velocity.y = 0.0
    if is_dead:
        return

    _jump_cooldown -= delta
    _arrow_cd -= delta
    # Player lookup is a scene-tree group search. Doing it every frame for
    # every Tax Collector in the level is wasted work; 0.2s is far finer than
    # human reaction time, so the AI loses nothing perceptible.
    _retarget_timer -= delta
    if _retarget_timer <= 0.0:
        _retarget_timer = 0.2
        _player = get_tree().get_first_node_in_group("player")

    velocity.y += GRAVITY * delta

    # Loose an arrow the moment the player is in the detection box and the bow
    # is off cooldown — aimed at wherever the player actually is.
    if _arrow_cd <= 0.0 and state != State.PATROL and _player_in_range():
        _fire_arrow()
    # The bow is aimed at a moving target, so it has to be re-drawn every
    # frame rather than once on spawn.
    queue_redraw()

    match state:
        State.PATROL:
            _do_patrol()
            if _player_in_range():
                state = State.ALERT
                _alert_timer = alert_time
                velocity.x = 0.0
                _face_player()
                AudioManager.play_sfx_at("tax_alert", global_position)
        State.ALERT:
            velocity.x = 0.0
            _alert_timer -= delta
            if _alert_timer <= 0.0:
                state = State.PURSUE
                _out_of_range_timer = 0.0
        State.PURSUE:
            _do_pursue(delta)

    move_and_slide()

const ARROW := preload("res://src/enemies/gnome_arrow.gd")
@export var arrow_cooldown: float = 2.2
@export var arrow_speed: float = 330.0
var _arrow_cd: float = 0.0

## Loose one arrow at the player's current position.
func _fire_arrow() -> void:
    if _player == null or not is_instance_valid(_player):
        return
    _arrow_cd = arrow_cooldown
    var to: Vector2 = _player.global_position - global_position
    var arrow: Area2D = ARROW.new()
    arrow.direction = to.normalized()
    arrow.speed = arrow_speed
    arrow.lifetime = 3.0
    get_parent().add_child(arrow)
    # Offset out of his own body so the arrow never spawns inside him.
    arrow.global_position = global_position + Vector2(16.0, 12.0) + to.normalized() * 22.0
    AudioManager.play_sfx_at("throw", global_position)

func _draw() -> void:
    if is_dead or state == State.PATROL:
        return
    if _player == null or not is_instance_valid(_player):
        return
    # Body is 32x32 with the origin at the TOP-LEFT, so the centre is +16,+16.
    var hand: Vector2 = Vector2(16.0, 12.0)
    var aim: Vector2 = (_player.global_position - global_position).normalized()
    var grip: Vector2 = hand + aim * 12.0
    var ang: float = aim.angle()
    # Bow limb: an arc that opens toward the player.
    draw_arc(grip, 10.0, ang - 1.15, ang + 1.15, 12, Color(0.45, 0.28, 0.12, 1.0), 2.0)
    var tip_a: Vector2 = grip + Vector2(10.0, 0.0).rotated(ang - 1.15)
    var tip_b: Vector2 = grip + Vector2(10.0, 0.0).rotated(ang + 1.15)
    draw_line(tip_a, tip_b, Color(0.92, 0.90, 0.84, 1.0), 1.0)
    # A nocked arrow appears as the cooldown runs out, so each shot is
    # telegraphed for about a third of a second before it is loosed.
    if _arrow_cd < 0.35:
        draw_line(grip - aim * 7.0, grip + aim * 9.0, Color(0.55, 0.38, 0.2, 1.0), 2.0)
        draw_colored_polygon(PackedVector2Array([
            grip + aim * 13.0,
            grip + aim * 8.0 + aim.orthogonal() * 3.0,
            grip + aim * 8.0 - aim.orthogonal() * 3.0,
        ]), Color(0.86, 0.88, 0.92, 1.0))

## LEDGE SENSE — how far ahead he checks for solid ground, and how far down.
const LEDGE_PROBE_AHEAD: float = 26.0
const LEDGE_PROBE_DROP: float = 90.0

func _ledge_ahead(facing: float) -> bool:
    var space := get_world_2d().direct_space_state
    var foot_y: float = global_position.y + 32.0
    var from := Vector2(global_position.x + 16.0 + LEDGE_PROBE_AHEAD * facing, foot_y - 6.0)
    var params := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, LEDGE_PROBE_DROP))
    # World geometry only (layer 1) — never mistake the player or a pickup for floor.
    params.collision_mask = 1
    params.exclude = [get_rid()]
    return space.intersect_ray(params).is_empty()

func _do_patrol() -> void:
    velocity.x = patrol_speed if moving_right else -patrol_speed
    if global_position.x > start_x + patrol_distance:
        moving_right = false
    elif global_position.x < start_x - patrol_distance:
        moving_right = true
    # A wall OR a ledge turns him. Without the ledge half he walked off every
    # platform edge in the level.
    if is_on_wall():
        moving_right = not moving_right
    elif is_on_floor() and _ledge_ahead(1.0 if moving_right else -1.0):
        moving_right = not moving_right
    velocity.x = patrol_speed if moving_right else -patrol_speed
    _face(moving_right)

func _do_pursue(delta: float) -> void:
    if _player == null or not is_instance_valid(_player):
        state = State.PATROL
        start_x = global_position.x
        return

    if _player_in_pursue_range():
        _out_of_range_timer = 0.0
    else:
        _out_of_range_timer += delta
        if _out_of_range_timer >= lose_interest_time:
            state = State.PATROL
            # Re-anchor the patrol to wherever the chase ended. Otherwise the
            # enemy marches all the way back to its original spawn point and
            # looks like it forgot what it was doing.
            start_x = global_position.x
            return

    var dx := _player.global_position.x - global_position.x
    var toward := signf(dx)
    velocity.x = toward * pursue_speed
    _face(toward > 0.0)

    var at_ledge := false
    if is_on_floor() and not is_zero_approx(toward) and _ledge_ahead(toward):
        at_ledge = true
        velocity.x = 0.0

    # Jump when the player is meaningfully above us, or when a wall blocks the
    # chase. Gated on max_jump_gap so the enemy never commits to a leap it
    # cannot land — the "don't overshoot into the pit" requirement.
    var dy := _player.global_position.y - global_position.y
    if is_on_floor() and _jump_cooldown <= 0.0:
        var wants_up := dy < -40.0
        var blocked := is_on_wall()
        if blocked or ((wants_up or at_ledge) and absf(dx) <= max_jump_gap):
            velocity.y = jump_force
            _jump_cooldown = 0.8

func _player_in_range() -> bool:
    if _player == null or not is_instance_valid(_player):
        return false
    var d := _player.global_position - global_position
    return absf(d.x) <= detect_x and absf(d.y) <= detect_y

## Wider "stay locked on" box used only while already PURSUING.
func _player_in_pursue_range() -> bool:
    if _player == null or not is_instance_valid(_player):
        return false
    var d := _player.global_position - global_position
    return absf(d.x) <= pursue_keep_x and absf(d.y) <= pursue_keep_y

func _face_player() -> void:
    if _player != null and is_instance_valid(_player):
        _face(_player.global_position.x > global_position.x)

## Single flip owner. `sprite` is EnemyBase's CanvasItem; only scale.x is
## touched — deliberately NOT combined with flip_h, because two mirrors
## compose to identity (the bug that made the player always face right).
func _face(face_right: bool) -> void:
    if sprite:
        sprite.scale.x = 1.0 if face_right else -1.0
