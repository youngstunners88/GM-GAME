extends RefCounted
## The barrow man's smoke. While the barrow stands he draws on it, lets the smoke go and wants to be left alone: he waves Lil Blunt off and
## turns his back on him. With the shafts in his hands it stays between his lips.

const DRAW_EVERY := 7.4
const UP_AT := 1.0                       # s into a round: his hand is at his mouth
const DOWN_AT := 2.3
const OUT := [2.7, 4.3]                  # ...and the smoke leaves him
const CLOSE_BY := 2.7                    # m: Lil Blunt is bothering him
const LET_BE := 4.0
const SAYS_AGAIN := 13.0
const TOLD_FOR := 2.6                    # s his free hand waves
const LINES := 4
const FLICKS := [5.1, 5.9]               # s into a round: he taps the ash off
const LONG := 0.095
const THICK := 0.0068
const AT_LIPS := Vector3(-0.085, -0.10, 0.085)      # his palm from his lips when he draws, in his frame
const EMBER := Color(1.0, 0.42, 0.12)

var stick: Node3D = null
var m: Node3D = null                     # the man it belongs to now
var t: float = 0.0
var bothered: bool = false
var draws: int = 0
var waved: int = 0                       # times he has seen Lil Blunt off
var in_lips: bool = false
var _hand: BoneAttachment3D = null
var _head: BoneAttachment3D = null
var _ember: StandardMaterial3D = null
var _curl: CPUParticles3D = null
var _breath: CPUParticles3D = null
var _wave_t: float = 0.0
var _said_t: float = 0.0
var _line: int = 0


func setup(parent: Node3D) -> void:
	stick = Node3D.new()
	stick.name = "Smoke"
	parent.add_child(stick)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.86, 0.82, 0.72)
	paper.roughness = 1.0
	_ember = StandardMaterial3D.new()
	_ember.albedo_color = Color(0.16, 0.06, 0.03)
	_ember.emission_enabled = true
	_ember.emission = EMBER
	_tube("Paper", LONG, THICK, 0.0, paper)
	_tube("Ember", 0.007, THICK * 1.03, LONG * 0.5 + 0.0035, _ember)
	_curl = _wisp("Curl", 60, 2.6, 0.13, 0.42, 9.0, Vector2(0.08, 0.15))
	_curl.position = Vector3(0.0, 0.0, LONG * 0.5 + 0.006)
	stick.add_child(_curl)
	_curl.emitting = true
	_breath = _wisp("Breath", 60, 2.1, 0.46, 0.34, 11.0, Vector2(0.45, 0.80))
	_breath.top_level = true
	parent.add_child(_breath)


## He takes it up: the attachments go on his own hand and head.
func give(to: Node3D) -> void:
	if m == to:
		return
	for a in [_hand, _head]:
		if a != null and is_instance_valid(a):
			a.queue_free()
	if m != null and is_instance_valid(m):
		m.life = 1.0
	m = to
	_hand = _hook("RightHand", "SmokeHand")
	_head = _hook("Head", "SmokeLips")
	t = 0.0


func reset() -> void:
	t = 0.0
	bothered = false
	in_lips = false
	_wave_t = 0.0
	stick.visible = true


func _hook(bone: String, called: String) -> BoneAttachment3D:
	var a := BoneAttachment3D.new()
	a.name = called
	m.skel.add_child(a)
	a.bone_name = bone
	return a


## Between his lips, in the skeleton's rest frame.
func _lips_rest() -> Vector3:
	var top: int = m.skel.find_bone("LipTop")
	if top >= 0:
		return m.skel.get_bone_global_rest(top).origin
	var head: Vector3 = m.skel.get_bone_global_rest(m.skel.find_bone("Head")).origin
	return head + Vector3(0.0, 0.055, 0.11) / m.body.scale.x


## Between his lips now, in the world.
func lips() -> Vector3:
	var h: int = m.skel.find_bone("Head")
	return m.skel.global_transform * (m.skel.get_bone_global_pose(h) * (m.skel.get_bone_global_rest(h).affine_inverse() * _lips_rest()))


## At rest by the barrow, one step: `home_yaw` is the way he stands when nobody is near, `him` where Lil Blunt is. Returns true while he
## is being bothered.
func idle(home_yaw: float, him: Vector3, calls: RefCounted, delta: float) -> bool:
	var d: float = Vector2(him.x - m.global_position.x, him.z - m.global_position.z).length()
	bothered = d < (LET_BE if bothered else CLOSE_BY)
	_said_t = maxf(0.0, _said_t - delta)
	if bothered and _said_t <= 0.0:
		_said_t = SAYS_AGAIN
		_wave_t = TOLD_FOR
		waved += 1
		if calls != null:
			calls.tell(m, "yard_smoke_%d" % (_line % LINES))
			if _line == 0 and calls.hands != null:
				Ep2LbSays.say(calls.hands.town, "yard_lb_smoke", 2.6)
		_line += 1
	var away: float = home_yaw
	if bothered:                                                      # a shoulder and most of his back
		away = m.yaw_to(him) + (1.0 if wrapf(home_yaw - m.yaw_to(him), -PI, PI) >= 0.0 else -1.0) * 2.0
	if m.turn_to(away, delta, 1.7) > 0.12:
		m.stride(0.0)
	else:
		m.play("Rest")
	_wave(him, delta)
	_draw(delta)
	return bothered


## His free hand sends `at` away, and he looks at it over his shoulder.
func _wave(at: Vector3, delta: float) -> void:
	_wave_t = maxf(0.0, _wave_t - delta)
	if _wave_t <= 0.0:
		m.look = move_toward(m.look, 0.42 * sin(float(draws) * 2.4) * smoothstep(OUT[1], OUT[1] + 1.0, t), delta * 0.9)      # watching the others work
		_idle_hand()
		return
	m.look = move_toward(m.look, clampf(wrapf(m.yaw_to(at) - m.rotation.y, -PI, PI), -1.0, 1.0), delta * 3.0)
	m.reach("Left", m.global_transform * Vector3(0.42 + 0.15 * sin(_wave_t * 7.0), 1.26, 0.26), 1.0, 0.1, Vector3.ZERO, m.global_basis.z)


## His free hand between draws: on his hip, a thumb behind his braces, scratching his beard.
func _idle_hand() -> void:
	match draws % 3:
		0: m.reach("Left", m.global_transform * Vector3(0.21, 0.97, 0.05), 1.0, 0.35)
		1: m.reach("Left", m.global_transform * Vector3(0.13, 1.22, 0.19), 1.0, 0.55, Vector3.UP, -m.global_basis.z)
		2:
			var on: float = smoothstep(4.6, 5.2, t) - smoothstep(6.4, 7.0, t)
			var hip := Vector3(0.21, 0.97, 0.05)
			var beard: Vector3 = m.to_local(lips()) + Vector3(0.05, -0.12 + 0.012 * sin(t * 17.0), 0.05)
			m.reach("Left", m.global_transform * hip.lerp(beard, on), 1.0, 0.45)


## `at` has asked him to work.
func refuse(at: Vector3, seconds: float) -> void:
	_wave_t = seconds
	m.look = clampf(wrapf(m.yaw_to(at) - m.rotation.y, -PI, PI), -1.0, 1.0)


## The last of the talk before he works: no turning, the arm goes on waving and the smoke goes on burning.
func sulk(at: Vector3, delta: float) -> void:
	m.play("Rest")
	_wave(at, delta)
	_draw(delta)


func _draw(delta: float) -> void:
	in_lips = false
	var was: float = t
	t += delta
	if t >= DRAW_EVERY:
		t -= DRAW_EVERY
		draws += 1
	var up: float = smoothstep(0.0, UP_AT, t) - smoothstep(DOWN_AT, DOWN_AT + 1.1, t)
	var mouth: Vector3 = m.to_local(lips())
	var p: Vector3 = Vector3(-0.25, 1.03, 0.29).lerp(mouth + AT_LIPS, up) + Vector3(-0.05, 0.0, 0.06) * sin(up * PI)
	for at in FLICKS:                                                 # two short taps of the wrist
		p.y += 0.035 * sin(clampf((t - at) / 0.16, 0.0, 1.0) * PI)
	m.life = 1.45                                                      # a heavy man with nowhere to be
	var breath_: float = smoothstep(UP_AT, DOWN_AT, t) - smoothstep(OUT[0], OUT[1], t)
	var face: Vector3 = Vector3(0.75, 0.15, -0.65).lerp(Vector3(0.25, 0.05, -1.0), up)
	var thumb: Vector3 = Vector3(0.1, 1.0, -0.1).lerp(Vector3(-0.62, 0.78, 0.05), up)
	m.reach("Right", m.to_global(p), 1.0, lerpf(0.30, 0.22, up), (m.global_basis * thumb).normalized(), (m.global_basis * face).normalized())
	m.nod = 0.05 * breath_ - 0.24 * smoothstep(OUT[0] - 0.4, OUT[0], t) * (1.0 - smoothstep(OUT[1], OUT[1] + 0.6, t))
	_ember.emission_energy_multiplier = 1.2 + 3.0 * smoothstep(UP_AT, UP_AT + 0.4, t) * (1.0 - smoothstep(DOWN_AT - 0.1, DOWN_AT + 0.3, t))
	if was < OUT[0] and t >= OUT[0]:
		_breath.restart()
	_breath.emitting = t >= OUT[0] and t < OUT[1]


## Both hands are wanted: it goes to his lips and stays there.
func to_lips() -> void:
	in_lips = true
	_breath.emitting = false
	_ember.emission_energy_multiplier = 1.4


## The smoke where his fingers or his lips are, after he is posed. The attachments follow the drawn pose.
func follow() -> void:
	if m == null:
		return
	stick.visible = m.down == ""
	_curl.emitting = stick.visible
	if not stick.visible:
		_breath.emitting = false
		return
	var out: Vector3 = m.skel.global_basis.orthonormalized() * (m.skel.get_bone_global_pose(m.skel.find_bone("Head")).basis.orthonormalized()
		* m.skel.get_bone_global_rest(m.skel.find_bone("Head")).basis.orthonormalized().inverse() * Vector3(-0.22, -0.12, 1.0))
	if in_lips or t > UP_AT * 0.93 and t < DOWN_AT + 0.05:
		stick.global_transform = _along(lips() + out.normalized() * LONG * 0.40, out)
	else:
		var h: Transform3D = _hand.global_transform
		var palm: Vector3 = m.skel.get_bone_rest(m.skel.find_bone("RightHandIndex1")).origin if m.skel.find_bone("RightHandIndex1") >= 0 else Vector3.ZERO
		var tip: Vector3 = m.skel.get_bone_rest(m.skel.find_bone("RightHandIndex2")).origin if m.skel.find_bone("RightHandIndex2") >= 0 else Vector3.ZERO
		var ik: Ep2ArmIK = m.ik["Right"]
		var face: Vector3 = h.basis.orthonormalized() * ik.palm_normal
		var at: Vector3 = h * (palm + palm.normalized() * tip.length() * 1.1)
		stick.global_transform = _along(at - face * LONG * 0.28, -face + h.basis.orthonormalized() * ik.palm_thumb * 0.35)
	_breath.global_position = lips() + out.normalized() * 0.02
	_breath.direction = (out + Vector3.UP * 0.12).normalized()


static func _along(at: Vector3, z: Vector3) -> Transform3D:
	var f: Vector3 = z.normalized()
	var x: Vector3 = Vector3.UP.cross(f).normalized() if absf(f.y) < 0.95 else Vector3.RIGHT
	return Transform3D(Basis(x, f.cross(x), f), at)


func _tube(called: String, long: float, r: float, z: float, mat: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = long
	c.radial_segments = 10
	c.rings = 1
	c.material = mat
	var mi := MeshInstance3D.new()
	mi.name = called
	mi.mesh = c
	mi.rotation.x = PI * 0.5
	mi.position.z = z
	stick.add_child(mi)


static func _wisp(called: String, n: int, life: float, size: float, alpha: float, spread: float, v: Vector2) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = called
	p.emitting = false
	p.amount = n
	p.lifetime = life
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = spread
	p.gravity = Vector3(0.0, 0.07, 0.0)
	p.initial_velocity_min = v.x
	p.initial_velocity_max = v.y
	p.damping_min = 0.10
	p.damping_max = 0.32
	p.tangential_accel_min = 0.02
	p.tangential_accel_max = 0.10
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.2))
	grow.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(0.92, 0.92, 0.90, 0.0))
	fade.set_color(1, Color(0.92, 0.92, 0.90, 0.0))
	fade.add_point(0.12, Color(0.92, 0.92, 0.90, alpha))
	fade.add_point(0.55, Color(0.92, 0.92, 0.90, alpha * 0.5))
	p.color_ramp = fade
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true                                  # an unborn particle has no size, so it is not drawn
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(1, 1, 1, 0.9))
	g.gradient.set_color(1, Color(1, 1, 1, 0))
	mat.albedo_texture = g
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = mat
	p.mesh = q
	return p
