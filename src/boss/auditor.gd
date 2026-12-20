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
## How long horizontal commit stays forced after a vault kicks off.
const VAULT_COMMIT_SEC: float = 0.8
const VAULT_WINDUP_SEC: float = 0.4
var _vault_timer: float = 0.0
var _vault_dir: float = 1.0
## Counts down the telegraph; > 0 means planted at the wall, about to vault.
var _vault_windup: float = 0.0
var _vault_launch_feet: float = 0.0

func _platform_rect(pl: Node) -> Rect2:
	for c in pl.get_children():
		if c is CollisionShape2D and (c as CollisionShape2D).shape is RectangleShape2D:
			var sz: Vector2 = ((c as CollisionShape2D).shape as RectangleShape2D).size
			var centre: Vector2 = (pl as Node2D).global_position + (c as CollisionShape2D).position
			return Rect2(centre - sz * 0.5, sz)
	return Rect2()
