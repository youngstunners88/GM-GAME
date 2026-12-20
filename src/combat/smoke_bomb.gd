extends Area2D

var direction: float = 1.0        ## -1 = left, +1 = right
var speed: float = 640.0          ## matches/beats the axe's 620 — a shot, not a lob
var vertical: float = 0.0         ## px/s constant vertical drift (fan spread only)
var damage: int = 1               ## same as the base axe — balance unchanged
var lifetime: float = 1.2         ## same as the axe's — no arc to compensate for

var _spin: float = 0.0

@onready var _body: ColorRect = $Body
@onready var _fuse: ColorRect = $Fuse


func _ready() -> void:
	add_to_group("projectile")
	body_entered.connect(_on_body_entered)
	# Some enemies (e.g. HostileVine) are a Node2D with an Area2D hitbox rather
	# than a physics body — those only surface through area_entered. Same
	# reasoning as axe.gd; dropping this would make vines immune in Stage 1.
	area_entered.connect(_on_area_entered)
	var t := get_tree().create_timer(lifetime)
	t.timeout.connect(_fizzle)


## Straight-line travel — identical shape to axe.gd's flat trajectory.
## `vertical` is a constant (not accumulated) so Y velocity never grows after
## spawn: no gravity term exists here at all.
func _physics_process(delta: float) -> void:
	position.x += direction * speed * delta
	position.y += vertical * delta
	_spin += delta * 5.0 * signf(direction)
	rotation = _spin


func _on_body_entered(body: Node2D) -> void:
	if _hit(body):
		_burst()
	elif body.has_method("smash"):        # rolling boulder
		body.smash()
		_burst()
	elif _try_break_block(body):
		_burst()


func _on_area_entered(area: Area2D) -> void:
	# The hitbox Area2D itself usually isn't the enemy — the enemy is its owner.
	if _hit(area) or _hit(area.get_parent()):
		_burst()
	elif _try_break_block(area) or _try_break_block(area.get_parent()):
		_burst()


## Break a `breakable`-group block. Same narrow scope as the axe's version: it
## never touches take_structural_damage props (ladders), which stay big-axe
## only so a starter weapon cannot shear a vault/escape ladder.
func _try_break_block(node: Node) -> bool:
	if node != null and node.is_in_group("breakable") and node.has_method("break_block"):
		node.break_block()
		AudioManager.play_sfx_at("hit", global_position)
		return true
	return false


func _hit(node: Node) -> bool:
	if node and node.is_in_group("enemy") and node.has_method("take_damage"):
		node.take_damage(damage)
		# Shared "vo_attack" id and 3.0s cooldown, matching every other hit path
		# (axe / flame / fire-breath), so one cooldown absorbs fan multi-hits
		# collectively rather than per-weapon.
		AudioManager.play_bark("vo_attack", 3.0)
		return true
	return false


func _burst() -> void:
	_spawn_explosion()
	AudioManager.play_sfx_at("hit", global_position)
	ScreenShake.light()
	_despawn()


## Ran out of air without hitting anything — it still puffs, because a thrown
## smoke bomb that silently vanishes looks like a bug.
func _fizzle() -> void:
	if not is_instance_valid(self):
		return
	_spawn_explosion()
	_despawn()


func _spawn_explosion() -> void:
	EffectSpawner.burst("smoke_explosion", global_position)


func _despawn() -> void:
	if is_instance_valid(self):
		queue_free()
