extends Area2D

var direction: float = 1.0        ## -1 = left, +1 = right
var speed: float = 620.0
var vertical: float = 0.0         ## px/s vertical drift (fan spread)
var damage: int = 1
var lifetime: float = 1.2
var _spin: float = 0.0

var big: bool = false
const BIG_DAMAGE := 8
const BIG_BOSS_DAMAGE := 4
const BIG_SCALE := 2.6
const BIG_SPEED_MULT := 1.15
const BIG_ART := "res://src/assets/sprites/sprite_item_bigaxe.png"

var heavy: bool = false
const PICK_DAMAGE := 6
const PICK_BOSS_DAMAGE := 2
const PICK_SCALE := 1.5
const PICK_SPEED_MULT := 1.08

@onready var sprite: Sprite2D = $Sprite

func _ready() -> void:
	add_to_group("projectile")
	# `big` wins if both are somehow set — it is the strictly stronger tier.
	if heavy and not big:
		damage = PICK_DAMAGE
		speed *= PICK_SPEED_MULT
		scale = Vector2(PICK_SCALE, PICK_SCALE)
	if big:
		damage = BIG_DAMAGE
		speed *= BIG_SPEED_MULT
		scale = Vector2(BIG_SCALE, BIG_SCALE)
		if sprite:
			sprite.texture = load(BIG_ART)
		# No gold tint any more — the art carries its own gold collar, and
		# tinting on top of it washed the steel out.
		modulate = Color(1.0, 1.0, 1.0, 1.0)
	body_entered.connect(_on_body_entered)
	# Some enemies (e.g. HostileVine) are a Node2D with an Area2D hitbox rather
	# than a physics body — those only surface through area_entered.
	area_entered.connect(_on_area_entered)
	var t := get_tree().create_timer(lifetime)
	t.timeout.connect(_despawn)

func _physics_process(delta: float) -> void:
	position.x += direction * speed * delta
	position.y += vertical * delta
	# Spin in the direction of travel so the blade reads as thrown, not sliding.
	_spin += delta * 20.0 * signf(direction)
	if sprite:
		sprite.rotation = _spin

func _on_body_entered(body: Node2D) -> void:
	if _hit(body):
		_impact()
	elif body.has_method("smash"):        # rolling boulder
		body.smash()
		_impact()
	elif _try_break_block(body):
		_impact()
	elif big and _smash_destructible(body):
		# Big axe ploughs through scenery ("damages the ladder and anything
		# that comes in its way") without stopping.
		pass

func _try_break_block(node: Node) -> bool:
	if node != null and node.is_in_group("breakable") and node.has_method("break_block"):
		node.break_block()
		AudioManager.play_sfx_at("hit", global_position)
		return true
	return false

func _on_area_entered(area: Area2D) -> void:
	# The hitbox Area2D itself usually isn't the enemy — the enemy is its owner.
	if _hit(area) or _hit(area.get_parent()):
		_impact()
	elif _try_break_block(area) or _try_break_block(area.get_parent()):
		_impact()
	elif big and (_smash_destructible(area) or _smash_destructible(area.get_parent())):
		pass

## Big-axe only: break scenery in the flight path. Returns true if something
## was actually destroyed. Never despawns the axe — piercing is the point.
func _smash_destructible(node: Node) -> bool:
	if node == null:
		return false
	if node.has_method("take_structural_damage"):
		node.take_structural_damage(1)
		AudioManager.play_sfx_at("hit", global_position)
		ScreenShake.light()
		return true
	if node.is_in_group("breakable") and node.has_method("break_block"):
		node.break_block()
		return true
	return false

## Damages `node` if it's a takeable enemy; returns whether a hit landed.
func _hit(node: Node) -> bool:
	if node and node.is_in_group("enemy") and node.has_method("take_damage"):
		var dmg := damage
		if big and node.is_in_group("boss"):
			dmg = BIG_BOSS_DAMAGE
			_boss_hitstop()
		elif heavy and node.is_in_group("boss"):
			# Pickaxe tier against a boss: more than the default 1, less than
			# the big axe's 4, and NO hitstop — the freeze-frame stays the big
			# axe's signature (see the `heavy` block at the top of this file).
			dmg = PICK_BOSS_DAMAGE
		node.take_damage(dmg)
		AudioManager.play_bark("vo_attack", 3.0)
		return true
	return false

func _impact() -> void:
	if big:
		AudioManager.play_sfx_at("bigaxe_impact", global_position)
		ScreenShake.heavy()
		# The big axe PIERCES — it keeps flying through whatever it just killed,
		# which is what makes "anything that comes in its way" true rather than
		# "the first thing in its way".
		return
	if heavy:
		AudioManager.play_sfx_at("bigaxe_impact", global_position)
		ScreenShake.medium()
		_despawn()
		return
	AudioManager.play_sfx_at("hit", global_position)
	_despawn()

## Momentary freeze so a heavy connect reads as impact rather than a graze.
## Boss hits only — a hitstop on every trash-mob kill would make the stage
## feel laggy rather than weighty.
func _boss_hitstop() -> void:
	Engine.time_scale = 0.05
	get_tree().create_timer(0.06 * 0.05, true, false, true).timeout.connect(func() -> void:
		Engine.time_scale = 1.0)

func _despawn() -> void:
	if is_instance_valid(self):
		queue_free()
