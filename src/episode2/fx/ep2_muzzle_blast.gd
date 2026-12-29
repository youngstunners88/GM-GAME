class_name Ep2MuzzleBlast
extends Node3D
## A rifle going off as seen from across a wood: a burst of fire at the muzzle that lights what is round it, and powder smoke that
## rolls out along the barrel and hangs. It keeps its own time and never ages before it was drawn once, so no slow frame can swallow it.

const FLASH_S := 0.16
const SMOKE_S := 1.5
const LIGHT := 9.0

static var _soft: ImageTexture = null

var _age: float = -1.0
var _fire: Node3D = null
var _light: OmniLight3D = null


## Fire a blast at `muzzle` (world) along `axis`.
static func fire(parent: Node3D, muzzle: Vector3, axis: Vector3) -> Ep2MuzzleBlast:
	var b := Ep2MuzzleBlast.new()
	b.name = "MuzzleBlast"
	parent.add_child(b, true)
	var side: Vector3 = axis.cross(Vector3.UP if absf(axis.y) < 0.95 else Vector3.RIGHT).normalized()
	b.global_transform = Transform3D(Basis(side, side.cross(axis).normalized(), -axis), muzzle)
	b._build()
	return b


func _build() -> void:
	_fire = Node3D.new()
	_fire.name = "MuzzleFlash"
	add_child(_fire)
	_quad(_fire, Vector2(0.85, 0.85), Vector3.ZERO, Color(1.0, 0.72, 0.30), true)
	_quad(_fire, Vector2(0.38, 0.38), Vector3.ZERO, Color(1.0, 0.97, 0.85), true)
	for turn in [0.0, PI * 0.5]:
		var tongue: MeshInstance3D = _quad(_fire, Vector2(1.5, 0.34), Vector3(0.0, 0.0, -0.55), Color(1.0, 0.80, 0.42), false)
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
	smoke.amount = 20
	smoke.lifetime = SMOKE_S
	smoke.local_coords = false
	smoke.direction = Vector3.FORWARD
	smoke.spread = 16.0
	smoke.initial_velocity_min = 0.6
	smoke.initial_velocity_max = 4.2
	smoke.damping_min = 3.0
	smoke.damping_max = 4.0
	smoke.gravity = Vector3(0.15, 0.35, 0.0)
	smoke.scale_amount_min = 0.45
	smoke.scale_amount_max = 0.85
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.35))
	grow.add_point(Vector2(1.0, 1.0))
	smoke.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(0.93, 0.92, 0.88, 0.55))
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
	_fire.scale = Vector3.ONE * lerpf(0.55, 1.0, k)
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
