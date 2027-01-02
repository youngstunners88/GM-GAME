class_name Ep2Raven
extends Node3D
## One raven of the woods: a feathered, jointed body with its own flight (beats, glides, banked turns) and its own fall when shot.
## The bill points along -Z. `step` moves it; `goal` is where it is heading.

const MODEL := "res://src/episode2/extras/wildlife/raven.glb"
const TURN_RATE := 1.5                    # rad/s of heading change at cruise: a bird carves a turn, it never snaps round
const MAX_BANK := 1.1                     # rad
const GRAVITY := 9.8
const FALL_SPEED := 18.0                  # m/s, where drag holds a limp bird
const BEAT := 21.0                        # rad/s of the cruising wingbeat (3.3 beats a second)
const LYING_Y := 0.06
const FEATHER_LIFT := 1.9                 # m/s a hard run of beats can climb above its glide

var velocity := Vector3.ZERO
var goal := Vector3.ZERO
var cruise: float = 9.0
var fallen: bool = false
var settled: bool = false

var _skeleton: Skeleton3D = null
var _bones: Dictionary = {}               # name -> bone index
var _frame := Basis.IDENTITY              # the rest frame every bone of the rig shares
var _model: Node3D = null
var _phase: float = 0.0
var _effort: float = 1.0                  # 0 = held wings, 1 = full beats
var _cycle: float = 0.0
var _bank: float = 0.0
var _pitch: float = 0.0
var _spin: float = 0.0
var _down: float = 0.0
var _startled: float = 0.0

static var _flight: StandardMaterial3D = null
static var _plumage: StandardMaterial3D = null


static func ready_to_build() -> bool:
	return Ep2Extras.has(MODEL)


static func build(at: Vector3, speed: float, offset: float) -> Ep2Raven:
	var raven := Ep2Raven.new()
	raven.position = at
	raven.cruise = speed
	raven.velocity = Vector3(0.0, 0.0, -speed)
	raven._phase = offset
	raven._cycle = offset * 1.7
	raven._dress()
	raven.pose()
	return raven


func _dress() -> void:
	_model = (load(MODEL) as PackedScene).instantiate() as Node3D
	add_child(_model)
	_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for i in _skeleton.get_bone_count():
		_bones[_skeleton.get_bone_name(i)] = i
	_frame = _skeleton.get_bone_global_rest(_bones["ArmR"]).basis.orthonormalized()
	for node in _model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var source := mi.mesh.surface_get_material(s) as StandardMaterial3D
			if source == null or source.albedo_texture == null:
				continue
			if _plumage == null:
				_plumage = _feathers(source, false)
				_flight = _feathers(source, true)
			mi.set_surface_override_material(s, _flight if source.resource_name == "RavenFlight" else _plumage)


## Glossy black plumage. `cut` trims the sheet to its feathers.
static func _feathers(source: StandardMaterial3D, cut: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = source.albedo_texture
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.78
	m.metallic_specular = 0.16              # a soft sheen: a flat wing in low sun must not flash white
	if cut:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.35
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Turn a bone by `turn`, given in the bird's own frame (X right, Y up, -Z ahead).
func _bend(bone: String, turn: Basis) -> void:
	var i: int = _bones[bone]
	var local: Basis = _skeleton.get_bone_rest(i).basis.orthonormalized() * (_frame.inverse() * turn * _frame)
	_skeleton.set_bone_pose_rotation(i, local.get_rotation_quaternion())


## Put it on the wing at `at`, already flying and facing along `way`.
func launch(at: Vector3, way: Vector3) -> void:
	position = at
	velocity = way
	_bank = 0.0
	_pitch = 0.0
	rotation = Vector3(0.0, atan2(-way.x, -way.z), 0.0)


## Burst away from a fright: it climbs hard and beats fast until the scare is over.
func startle(from: Vector3) -> void:
	var away := Vector3(global_position.x - from.x, 0.0, global_position.z - from.z)
	away = away.normalized() if away.length() > 0.01 else Vector3.RIGHT
	velocity.y = maxf(velocity.y, 1.5)
	goal = position + away * 45.0 + Vector3(0.0, 12.0, 0.0)
	_startled = 2.5


## Shot out of the air: it keeps part of its way, the round shoves it, and gravity has the rest.
func fall(push: Vector3) -> void:
	fallen = true
	velocity = velocity * 0.45 + push
	_spin = 5.0 if _phase - floorf(_phase / TAU) * TAU > PI else -5.0


func step(delta: float) -> void:
	if fallen:
		_step_fall(delta)
		return
	_startled = maxf(0.0, _startled - delta)
	var to: Vector3 = goal - position
	var speed: float = cruise * (1.35 if _startled > 0.0 else 1.0)
	var want: Vector3 = to.normalized() * speed
	want.y = clampf(want.y, -3.2, 4.5 if _startled > 0.0 else FEATHER_LIFT)
	var heading: float = atan2(-velocity.x, -velocity.z)
	var level: float = lerpf(Vector2(velocity.x, velocity.z).length(), speed, 1.0 - exp(-delta * 1.4))
	var climb: float = lerpf(velocity.y, want.y, 1.0 - exp(-delta * 1.6))
	# it leans first and the lean carries it round: the sideways pull of a banked wing is what turns a bird
	var off: float = wrapf(atan2(-want.x, -want.z) - heading, -PI, PI)
	var rate: float = clampf(off * 1.8, -TURN_RATE, TURN_RATE) * (1.5 if _startled > 0.0 else 1.0)
	_bank = lerpf(_bank, clampf(atan(level * rate / GRAVITY), -MAX_BANK, MAX_BANK), 1.0 - exp(-delta * 6.0))
	var turn: float = GRAVITY * tan(_bank) / maxf(level, 3.0) * delta
	heading += turn
	velocity = Vector3(-sin(heading) * level, climb, -cos(heading) * level)
	position += velocity * delta
	_pitch = lerpf(_pitch, clampf(atan2(climb, level) * 0.8, -0.45, 0.6), 1.0 - exp(-delta * 4.0))
	rotation = Vector3(_pitch, heading, _bank)
	_cycle += delta
	var beating: bool = _startled > 0.0 or climb > 0.5 or (climb > -1.2 and fposmod(_cycle, 4.6) < 2.9)
	_effort = move_toward(_effort, 1.0 if beating else 0.0, delta * 3.0)
	_phase += delta * BEAT * (1.35 if _startled > 0.0 else 1.0) * lerpf(0.35, 1.0, _effort)
	pose(turn / maxf(delta, 0.0001))


## Wings, tail and head for this instant. `turning` is the heading rate, for the tail and the eye that leads the turn.
func pose(turning: float = 0.0) -> void:
	var down: float = sin(_phase)                       # +1 wings high, -1 at the bottom of the stroke
	var rising: float = maxf(0.0, cos(_phase)) * _effort
	var teeter: float = sin(_cycle * 2.3) * 0.05 * (1.0 - _effort)
	for side: float in [-1.0, 1.0]:
		var tag: String = "L" if side < 0.0 else "R"
		var lift: float = 0.14 + (0.06 + down * 0.72) * _effort + teeter * side
		var twist: float = (rising * 0.34 - maxf(0.0, -cos(_phase)) * 0.20 * _effort)
		_bend("Arm" + tag, Basis(Vector3.UP, side * rising * 0.16) * Basis(Vector3.BACK, side * lift) * Basis(Vector3.RIGHT, twist))
		# the hand trails the arm and half closes on the way up
		var hand: float = sin(_phase - 1.05) * 0.46 * _effort - rising * 0.30 + 0.05
		_bend("Hand" + tag, Basis(Vector3.UP, -side * rising * 0.55) * Basis(Vector3.BACK, side * hand))
	_bend("Tail", Basis(Vector3.BACK, clampf(-turning * 0.28, -0.5, 0.5)) * Basis(Vector3.RIGHT, 0.06 - _pitch * 0.3))
	_bend("Head", Basis(Vector3.UP, clampf(turning * 0.22, -0.4, 0.4)) * Basis(Vector3.BACK, -_bank * 0.7) * Basis(Vector3.RIGHT, -_pitch * 0.6))
	_model.position.y = -down * 0.035 * _effort         # each downstroke carries the body up


func _step_fall(delta: float) -> void:
	if settled:
		return
	if position.y > LYING_Y:
		velocity.y = move_toward(velocity.y, -FALL_SPEED, GRAVITY * delta * (1.0 - 0.75 * clampf(-velocity.y / FALL_SPEED, 0.0, 1.0)))
		velocity.x *= exp(-delta * 0.7)
		velocity.z *= exp(-delta * 0.7)
		position += velocity * delta
		rotation.z += _spin * delta
		rotation.x = lerpf(rotation.x, -0.9, 1.0 - exp(-delta * 2.0))
		_phase += delta * 9.0
		_limp(0.75 + sin(_phase) * 0.18, 0.35)          # the air holds the slack wings up behind it
		position.y = maxf(position.y, LYING_Y)
		return
	_down += delta
	var k: float = 1.0 - exp(-delta * 9.0)
	rotation.x = lerp_angle(rotation.x, 0.0, k)
	rotation.z = lerp_angle(rotation.z, PI, k)           # it comes to rest on its back among the needles
	_limp(lerpf(0.75, 0.10, minf(_down * 4.0, 1.0)), 0.5)
	settled = _down > 0.8


func _limp(lift: float, fold: float) -> void:
	_bend("ArmR", Basis(Vector3.UP, -fold * 0.5) * Basis(Vector3.BACK, lift))
	_bend("ArmL", Basis(Vector3.UP, fold) * Basis(Vector3.BACK, -lift * 0.8))
	_bend("HandR", Basis(Vector3.UP, -fold * 1.5))
	_bend("HandL", Basis(Vector3.UP, fold * 0.8))
	_bend("Head", Basis(Vector3.RIGHT, 0.55))
