class_name Ep2Wolf
extends Node3D
## One wolf of the pack, timber, gray, white or black: a body that runs (speed, turn limits, banking, gait matched to the ground it covers), plus its health and pose.
## Ep2WolfPack decides where it wants to go; the wolf decides how a wolf gets there.

enum Mode { HIDDEN, PACE, CIRCLE, CHARGE, LUNGE, RECOVER, FLEE, DEAD, APPROACH }

const MODEL := "res://src/episode2/extras/wolves/timber_wolf.glb"
## Every coat has the same skeleton and clips. `shade`: how much of the strong low sun the fur takes; `glow`: its own colour in the shade;
## `eyes`: where they sit on the rest pose (half the distance between them, height, forward).
const COATS := {
	"timber": {"model": MODEL, "shade": 0.42, "glow": 0.4, "eyes": Vector3(0.047, 0.940, 0.815)},
	"gray": {"model": "res://src/episode2/extras/wolves/gray_wolf.glb", "shade": 0.46, "glow": 0.55, "eyes": Vector3(0.047, 0.930, 0.735)},
	"white": {"model": "res://src/episode2/extras/wolves/white_wolf.glb", "shade": 0.40, "glow": 0.46, "eyes": Vector3(0.047, 0.940, 0.740)},
	"shadow": {"model": "res://src/episode2/extras/wolves/shadow_wolf.glb", "shade": 0.42, "glow": 0.4, "eyes": Vector3(0.050, 0.897, 0.692)},
}
## Ground speed each gait was authored at (m/s): playback is scaled to the real speed, so the paws hold the ground.
const GAIT := {"walk": 1.35, "trot": 3.4, "gallop": 9.0}
const TOP_SPEED := 9.2
const ACCEL := 13.0
const BRAKE := 16.0
const LUNGE_TIME := 0.52
const BITE_AT := 0.24                     # seconds into the leap the jaws meet him
const BITE_REACH := 1.45
## How the eyes shine back at him: first seen at EYES_FAR metres, full at EYES_NEAR, gone when it is close enough to see the eyes themselves.
const EYES_FAR := 46.0
const EYES_NEAR := 28.0
const EYES_GONE := 7.0
const HEAD_TURN := 0.95                   # radians the neck can bring the eyes round

var mode: int = Mode.HIDDEN
var mode_t: float = 0.0
var hp: int = 1
var alpha: bool = false
var speed: float = 0.0
var pace: float = 1.0                     # this animal's share of TOP_SPEED
var facing: float = 0.0
var goal := Vector3.ZERO
var goal_speed: float = 0.0
var look_at_point := Vector3.INF
var circle_dir: float = 1.0
var bit: bool = false
var voice_cd: float = 0.0
var detour_t: float = 0.0                 # seconds left of going round what stopped it
var detour_side: float = 1.0
var open_turn: float = 0.0                # the pack's choice of an open line to him, and seconds until it looks again
var open_cd: float = 0.0
var _held_t: float = 0.0                  # how long something in the way has been holding it
var stance: String = "alert"              # what it does with its feet still: alert, bark, howl, idle

static var _coats: Dictionary = {}         # coat + tone -> the lit material all of that kind share
static var _shine: Array = []              # the glint's mesh and material, shared
var coat: String = "timber"
var _eyes: Array = []
var anim: AnimationPlayer = null
var skeleton: Skeleton3D = null
var _head: int = -1
var _neck: int = -1
var _bank: float = 0.0
var _turn: float = 0.0
var _leap_v := Vector3.ZERO
var _hold: float = 0.0                    # a one-shot clip (hit) owns the body this long
var _head_yaw: float = 0.0
var _head_pitch: float = 0.0


## `tone` tints the coat: no two of a pack look alike.
func build(scene: PackedScene, scale_k: float, coat_name: String = "timber", tone: Color = Color.WHITE) -> void:
	coat = coat_name
	var m: Node3D = scene.instantiate()
	m.scale = Vector3.ONE * scale_k
	add_child(m)
	anim = m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	skeleton = m.find_child("Skeleton3D", true, false) as Skeleton3D
	if anim != null:
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		for c in ["idle", "alert", "walk", "trot", "gallop"]:
			if anim.has_animation(c):
				anim.get_animation(c).loop_mode = Animation.LOOP_LINEAR
	if skeleton != null:
		_head = skeleton.find_bone("Head")
		_neck = skeleton.find_bone("Neck")
		_put_eyes(COATS[coat]["eyes"])
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).extra_cull_margin = 1.0
		_light_coat(mi as MeshInstance3D, tone)
	visible = false


func _put_eyes(at: Vector3) -> void:
	if _head < 0:
		return
	if _shine.is_empty():
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.28, 1.0])
		fade.colors = PackedColorArray([Color(1.0, 0.95, 0.72), Color(1.0, 0.70, 0.22, 0.85), Color(1.0, 0.5, 0.1, 0.0)])
		var disc := GradientTexture2D.new()
		disc.gradient = fade
		disc.fill = GradientTexture2D.FILL_RADIAL
		disc.fill_from = Vector2(0.5, 0.5)
		disc.fill_to = Vector2(0.5, 0.0)
		disc.width = 32
		disc.height = 32
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.disable_fog = true
		m.albedo_texture = disc
		m.albedo_color = Color(1.9, 1.7, 1.3)
		quad.material = m
		_shine = [quad, m]
	var rest: Transform3D = skeleton.get_bone_global_rest(_head).affine_inverse()
	for side in [-1.0, 1.0]:
		var e := MeshInstance3D.new()
		e.mesh = _shine[0]
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		e.set_meta("at", rest * Vector3(at.x * side, at.y, at.z))        # in the head bone's own frame
		e.top_level = true
		e.visible = false
		add_child(e)
		_eyes.append(e)


## The glint as a man at `eye` gets it: only from a living wolf that is looking his way.
func shine_at(eye: Vector3) -> void:
	var to := Vector3(eye.x - position.x, 0.0, eye.z - position.z)
	var d: float = to.length()
	var k: float = smoothstep(EYES_FAR, EYES_NEAR, d) * smoothstep(EYES_GONE, EYES_GONE + 5.0, d)
	var looks: float = wrapf(atan2(to.x, to.z) - facing - _head_yaw, -PI, PI)
	k *= smoothstep(1.0, 0.6, absf(looks)) if is_alive() else 0.0
	for e: MeshInstance3D in _eyes:
		e.visible = k > 0.02
		if e.visible:                                  # just out of the fur, turned to him
			var from: Vector3 = skeleton.global_transform * (skeleton.get_bone_global_pose(_head) * (e.get_meta("at") as Vector3))
			var way: Vector3 = (eye + Vector3(0.0, 1.5, 0.0) - from).normalized()
			e.global_transform = Transform3D(Basis.looking_at(-way).scaled(Vector3.ONE * k * clampf(d * 0.0046, 0.02, 0.14)), from + way * 0.07)


## Fur scatters light: a little of the coat's own colour back in the shade, and a pale edge, or he is a hole in the dark wood.
func _light_coat(mi: MeshInstance3D, tone: Color) -> void:
	var key: String = coat + tone.to_html()
	for i in mi.mesh.get_surface_count():
		var src := mi.mesh.surface_get_material(i) as BaseMaterial3D
		if src == null or src.albedo_texture == null:
			continue
		if not _coats.has(key):
			var k: float = COATS[coat]["shade"]
			var m: BaseMaterial3D = src.duplicate()
			m.emission_enabled = true
			m.emission = Color.BLACK
			m.emission_texture = src.albedo_texture
			m.emission_energy_multiplier = COATS[coat]["glow"]
			m.albedo_color = Color(k, k, k) * tone
			m.rim_enabled = true
			m.rim = 0.15
			m.rim_tint = 0.6
			_coats[key] = m
		mi.set_surface_override_material(i, _coats[key])


func is_alive() -> bool:
	return mode != Mode.DEAD and mode != Mode.HIDDEN


func set_mode(m: int) -> void:
	mode = m
	mode_t = 0.0
	bit = false


## Put it into the wood at `at`, already on the move at `moving` m/s. The pack only does this where he cannot see it.
func appear(at: Vector3, face: float, health: int, moving: float = 0.0) -> void:
	position = Vector3(at.x, 0.0, at.z)
	facing = face
	rotation = Vector3(0.0, face, 0.0)
	speed = moving
	hp = health
	_turn = 0.0
	_bank = 0.0
	_hold = 0.0
	_held_t = 0.0
	detour_t = 0.0
	visible = true
	stance = "alert"
	set_mode(Mode.APPROACH if moving > 0.0 else Mode.PACE)
	_play("trot" if moving > 0.0 else "alert", 1.0, 0.0)
	if anim != null:
		anim.seek(randf() * 1.5, true)


func forward() -> Vector3:
	return Vector3(sin(facing), 0.0, cos(facing))


## Off the ground at him: the leap carries the speed it arrived with.
## The leap goes for him past one shoulder: the jaws reach him, the body does not go through him.
func lunge(man: Vector3) -> void:
	set_mode(Mode.LUNGE)
	var line := Vector3(man.x - position.x, 0.0, man.z - position.z)
	var at: Vector3 = man + (line.normalized().rotated(Vector3.UP, PI * 0.5) * 0.8 * circle_dir if line.length() > 0.8 else Vector3.ZERO)
	var to := Vector3(at.x - position.x, 0.0, at.z - position.z)
	var d: float = to.length()
	facing = atan2(to.x, to.z) if d > 0.05 else facing
	_leap_v = forward() * clampf((d + 0.9) / LUNGE_TIME, 4.5, 10.5)
	_play("lunge", 1.0, 0.06)


## A round, an arrow or the pick. True when it kills.
func take_hit(from: Vector3) -> bool:
	if mode == Mode.DEAD:
		return false
	hp -= 1
	if hp <= 0:
		var side: float = signf(forward().cross(from - position).y)
		set_mode(Mode.DEAD)
		look_at_point = Vector3.INF
		_play("death", 1.0, 0.07)
		_bank = 0.0
		_turn = side * 0.6
		return true
	_hold = 0.45
	speed *= 0.35
	_play("hit", 1.0, 0.05)
	return false


## Advance the body. `keep_out` moves a wanted position to where a wolf can stand (trees, rocks, walls, the cliff).
func step(delta: float, keep_out: Callable) -> void:
	mode_t += delta
	detour_t = maxf(0.0, detour_t - delta)
	open_cd = maxf(0.0, open_cd - delta)
	voice_cd = maxf(0.0, voice_cd - delta)
	match mode:
		Mode.HIDDEN:
			return
		Mode.DEAD:
			speed = move_toward(speed, 0.0, 11.0 * delta)
			facing += _turn * delta * clampf(speed / 4.0, 0.0, 1.0)
			_place(position + forward() * speed * delta, keep_out)
			position.y = 0.0
			_pose(delta)
			return
		Mode.LUNGE:
			_place(position + _leap_v * delta, keep_out)
			var k: float = clampf(mode_t / LUNGE_TIME, 0.0, 1.0)
			position.y = 0.42 * sin(PI * k)
			speed = _leap_v.length()
			_bank = lerpf(_bank, 0.0, 10.0 * delta)
			_pose(delta)
			return
	position.y = move_toward(position.y, 0.0, 3.0 * delta)
	_hold = maxf(0.0, _hold - delta)
	var to := Vector3(goal.x - position.x, 0.0, goal.z - position.z)
	var want: float = goal_speed if to.length() > 0.35 and _hold <= 0.0 else 0.0
	var was: float = facing
	if want > 0.0:
		var err: float = wrapf(atan2(to.x, to.z) - facing, -PI, PI)
		if absf(err) > 1.2:
			want = minf(want, 3.6)                       # it gathers itself to come round, it does not skid sideways
		var rate: float = lerpf(5.2, 2.9, clampf(speed / TOP_SPEED, 0.0, 1.0))
		_turn = lerpf(_turn, clampf(err * 5.0, -rate, rate), clampf(9.0 * delta, 0.0, 1.0))
	elif look_at_point.is_finite() and _hold <= 0.0:
		var f := look_at_point - position
		var e2: float = wrapf(atan2(f.x, f.z) - facing, -PI, PI)
		_turn = clampf(e2 * 3.0, -2.2, 2.2) if absf(e2) > 0.55 else move_toward(_turn, 0.0, 8.0 * delta)
	else:
		_turn = move_toward(_turn, 0.0, 8.0 * delta)
	facing = wrapf(facing + _turn * delta, -PI, PI)
	speed = move_toward(speed, want, (ACCEL if want > speed else BRAKE) * delta)
	var from := position
	_place(position + forward() * speed * delta, keep_out)
	if want > 0.0 and Vector2(position.x - from.x, position.z - from.z).length() < want * delta * 0.25 and speed > 0.4:
		_held_t += delta
		if _held_t > 0.3:
			_held_t = 0.0
			detour_t = 0.9
			detour_side = -detour_side
	else:
		_held_t = maxf(0.0, _held_t - delta * 2.0)
	var rate_now: float = wrapf(facing - was, -PI, PI) / maxf(delta, 0.0001)
	_bank = lerpf(_bank, clampf(-rate_now * speed * 0.012, -0.30, 0.30), clampf(7.0 * delta, 0.0, 1.0))
	if _hold <= 0.0:
		_gait(absf(_turn))
	_pose(delta)


func _place(to: Vector3, keep_out: Callable) -> void:
	var was := position
	var y: float = position.y
	position = keep_out.call(position, Vector3(to.x, 0.0, to.z))
	position.y = y
	var moved := Vector2(position.x - was.x, position.z - was.z).length()
	var asked := Vector2(to.x - was.x, to.z - was.z).length()
	if asked > 0.001 and moved < asked * 0.5:
		speed *= 0.86                                    # shouldering along a trunk costs it its stride


func _gait(turning: float) -> void:
	if speed > 5.6 or (speed > 4.8 and anim != null and anim.current_animation == "gallop"):
		_play("gallop", speed / GAIT["gallop"], 0.16)
	elif speed > 2.2:
		_play("trot", speed / GAIT["trot"], 0.18)
	elif speed > 0.15:
		_play("walk", speed / GAIT["walk"], 0.2)
	elif turning > 0.35:
		_play("walk", 0.75, 0.2)
	elif stance in ["bark", "howl"]:
		_play(stance, 1.0, 0.18)
		if anim != null and not anim.is_playing():
			stance = "alert"
	else:
		_play(stance, 1.0, 0.25)


func _play(clip: String, rate: float, blend: float) -> void:
	if anim == null or not anim.has_animation(clip):
		return
	if anim.current_animation != clip and not (anim.assigned_animation == clip and clip in ["bark", "howl", "death", "lunge", "hit"]):
		anim.play(clip, blend)
	anim.speed_scale = clampf(rate, 0.3, 1.6)


func call_out(what: String) -> void:
	if speed < 0.4 and anim != null:
		stance = what
		if anim.assigned_animation == what:
			anim.stop(true)
			anim.play(what, 0.12)


func _pose(delta: float) -> void:
	rotation = Vector3(0.0, facing, _bank)
	if anim == null:
		return
	anim.advance(delta)
	if skeleton == null or _head < 0:
		return
	# the eyes stay on him: neck and head share the turn on top of the clip
	var yaw: float = 0.0
	var pitch: float = 0.0
	if look_at_point.is_finite() and mode != Mode.LUNGE and stance != "howl":
		var l: Vector3 = look_at_point - (position + Vector3(0.0, 0.85, 0.0))
		yaw = wrapf(atan2(l.x, l.z) - facing, -PI, PI)
		yaw = clampf(yaw, -HEAD_TURN, HEAD_TURN) if absf(yaw) < 2.4 else 0.0
		pitch = clampf(-atan2(l.y, Vector2(l.x, l.z).length()), -0.35, 0.2)
	_head_yaw = lerpf(_head_yaw, yaw, clampf(6.0 * delta, 0.0, 1.0))
	_head_pitch = lerpf(_head_pitch, pitch, clampf(6.0 * delta, 0.0, 1.0))
	for b in [_neck, _head]:
		if b < 0:
			continue
		var g: Transform3D = skeleton.get_bone_global_pose(b)
		var turn := Basis(Vector3.UP, _head_yaw * 0.5) * Basis(Vector3.RIGHT, _head_pitch * 0.5)
		var parent: int = skeleton.get_bone_parent(b)
		var pg: Transform3D = skeleton.get_bone_global_pose(parent) if parent >= 0 else Transform3D.IDENTITY
		skeleton.set_bone_pose_rotation(b, (pg.basis.orthonormalized().inverse() * (turn * g.basis.orthonormalized())).get_rotation_quaternion())


## Its body as capsules for a round: [a, b, radius].
func shapes() -> Array:
	var f := forward()
	var up := Vector3.UP
	if mode == Mode.DEAD and mode_t > 0.5:
		return [[position + up * 0.17 + f * 0.6, position + up * 0.17 - f * 0.6, 0.26]]
	return [[position + up * 0.66 + f * 0.42, position + up * 0.68 - f * 0.45, 0.25],
		[position + up * 0.80 + f * 0.55, position + up * 0.88 + f * 0.95, 0.19]]
