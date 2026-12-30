class_name Ep2MuzzleBlast
extends Node3D
## A rifle going off as seen from across a wood: a burst of fire at the muzzle that lights what is round it, and powder smoke that
## rolls out along the barrel, rises and hangs. Both grow with the distance to the viewer, so the blast stands out round the shooter's own
## body and across a clearing, and does not blind a passenger beside the muzzle. It keeps its own time and never ages before it was drawn once, so no slow frame can swallow it.

const FLASH_S := 0.16
const SMOKE_S := 1.8
const FULL_SIZE_AT := 6.0          # m from the viewer at which it is drawn at its own size
const LIGHT := 9.0

static var _soft: ImageTexture = null

var _age: float = -1.0
var _fire: Node3D = null
var _light: OmniLight3D = null
var _size: float = 1.0


## Fire a blast at `muzzle` (world) along `axis`.
static func fire(parent: Node3D, muzzle: Vector3, axis: Vector3) -> Ep2MuzzleBlast:
	var b := Ep2MuzzleBlast.new()
	b.name = "MuzzleBlast"
	parent.add_child(b, true)
	var side: Vector3 = axis.cross(Vector3.UP if absf(axis.y) < 0.95 else Vector3.RIGHT).normalized()
	b.global_transform = Transform3D(Basis(side, side.cross(axis).normalized(), -axis), muzzle)
	var eye: Camera3D = b.get_viewport().get_camera_3d() if b.is_inside_tree() else null
	if eye != null:
		b._size = clampf(eye.global_position.distance_to(muzzle) / FULL_SIZE_AT, 0.4, 2.2)
	b._build()
	return b


func _build() -> void:
	_fire = Node3D.new()
	_fire.name = "MuzzleFlash"
	_fire.scale = Vector3.ONE * _size
	add_child(_fire)
	_quad(_fire, Vector2(3.4, 3.4), Vector3.ZERO, Color(1.0, 0.62, 0.22, 0.75), true)
	_quad(_fire, Vector2(1.5, 1.5), Vector3.ZERO, Color(1.0, 0.84, 0.45), true)
	_quad(_fire, Vector2(0.8, 0.8), Vector3.ZERO, Color(1.0, 0.98, 0.88), true)
	for turn in [0.0, PI * 0.5]:
		var tongue: MeshInstance3D = _quad(_fire, Vector2(2.4, 0.7), Vector3(0.0, 0.0, -0.8), Color(1.0, 0.80, 0.42), false)
		tongue.basis = Basis(Vector3.BACK, turn) * Basis(Vector3.UP, PI * 0.5)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.8, 0.45)
	_light.light_energy = LIGHT
	_light.omni_range = 12.0
	_fire.add_child(_light)
	var smoke := CPUParticles3D.new()
	smoke.name = "MuzzleSmoke"
	smoke.one_shot = true
	smoke.explosiveness = 0.9
	smoke.amount = 26
	smoke.lifetime = SMOKE_S
	smoke.local_coords = false
	smoke.direction = Vector3.FORWARD
	smoke.spread = 24.0
	smoke.initial_velocity_min = 0.6
	smoke.initial_velocity_max = 4.2
	smoke.damping_min = 3.0
	smoke.damping_max = 4.0
	smoke.gravity = Vector3(0.2, 1.1, 0.0)
	smoke.scale_amount_min = 0.8 * _size
	smoke.scale_amount_max = 1.6 * _size
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.35))
	grow.add_point(Vector2(1.0, 1.0))
	smoke.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(0.95, 0.94, 0.90, 0.8))
	fade.set_color(1, Color(0.85, 0.85, 0.83, 0.0))
	smoke.color_ramp = fade
	var puff := QuadMesh.new()
	puff.material = _material(Color.WHITE, BaseMaterial3D.BILLBOARD_PARTICLES, false)
	smoke.mesh = puff
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smoke)
	smoke.emitting = true


func _process(delta: float) -> void:
	_age = 0.0 if _age < 0.0 else _age + delta
	var k: float = clampf(1.0 - _age / FLASH_S, 0.0, 1.0)
	_fire.visible = k > 0.0
	_fire.scale = Vector3.ONE * _size * lerpf(0.6, 1.0, k)
	_light.light_energy = LIGHT * k
	if _age > SMOKE_S + 0.2:
		queue_free()


func _quad(parent: Node3D, size: Vector2, at: Vector3, colour: Color, to_viewer: bool) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	q.material = _material(colour, BaseMaterial3D.BILLBOARD_ENABLED if to_viewer else BaseMaterial3D.BILLBOARD_DISABLED, true)
	var n := MeshInstance3D.new()
	n.mesh = q
	n.position = at
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n


static func _material(colour: Color, billboard: BaseMaterial3D.BillboardMode, glow: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if glow else BaseMaterial3D.BLEND_MODE_MIX
	m.vertex_color_use_as_albedo = not glow
	m.albedo_color = colour
	m.albedo_texture = _soft_dot()
	m.billboard_mode = billboard
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	return m


static func _soft_dot() -> ImageTexture:
	if _soft == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var d: float = Vector2(x - 31.5, y - 31.5).length() / 31.5
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, pow(clampf(1.0 - d, 0.0, 1.0), 1.4)))
		_soft = ImageTexture.create_from_image(img)
	return _soft
