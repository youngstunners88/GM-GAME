class_name Ep2LakeFishGag
extends Node3D
## The huge bass that leaps over Logan's hat: the water swells, it bursts out thrashing with water pouring off it, clears his head and
## belly-flops on the other side. Everything is in boat space and advanced by the lake's own delta.

signal landed

const MODEL := "res://src/episode2/extras/lake/fish/huge_fish.glb"
const SHADER := "res://src/episode2/art/lake_fish.gdshader"
const LEAD := 0.7                   # seconds the water swells and rings before it breaks the surface
const DURATION := 1.75              # seconds in the air: long enough to read, short enough to be a gag
const LENGTH := 2.9                 # metres, nose to tail: oversized on purpose
const SPLASH_PATH := "res://src/episode2/extras/audio/river/body_splash.wav"

var fish: Node3D
var _skin: ShaderMaterial
var _stream: CPUParticles3D
var _t: float = 0.0
var _playing: bool = false
var _broke: bool = false
var _swells: int = 0
var _from: Vector3
var _to: Vector3
var _peak: float = 0.0
var _water_y: float = 0.0
var _entered: bool = false
var _rings: Array[MeshInstance3D] = []
var _drops: Array[Node3D] = []
var splashes: int = 0               # how many splashes it has thrown (the gate reads it: exit + landing = 2)
var peak_reached: Vector3 = Vector3(0, -INF, 0)


func _init() -> void:
	name = "HugeFishGag"
	fish = Node3D.new()
	fish.name = "HugeFish"
	add_child(fish)
	var body: MeshInstance3D = make_body(LENGTH)
	if body != null:
		fish.add_child(body)
		_skin = body.material_override as ShaderMaterial
	_stream = _drip()
	fish.add_child(_stream)
	fish.hide()


## The bass at `length` metres with its own swimming skin, nose at +Z. Null until the streamed pack holds the model.
static func make_body(length: float) -> MeshInstance3D:
	if not ResourceLoader.exists(MODEL):
		return null
	var scene := (load(MODEL) as PackedScene).instantiate()
	var found: Array = scene.find_children("*", "MeshInstance3D", true, false)
	if scene is MeshInstance3D: found.append(scene)
	if found.is_empty():
		scene.free()
		return null
	var mesh: Mesh = (found[0] as MeshInstance3D).mesh
	scene.free()
	var mi := MeshInstance3D.new()
	mi.name = "BassBody"
	mi.mesh = mesh
	var skin := ShaderMaterial.new()
	skin.shader = load(SHADER) as Shader
	var source := mesh.surface_get_material(0) as BaseMaterial3D
	if source != null: skin.set_shader_parameter("albedo_tex", source.albedo_texture)
	skin.set_shader_parameter("half_length", LENGTH * .5)
	mi.material_override = skin
	mi.extra_cull_margin = .8
	mi.scale = Vector3.ONE * (length / LENGTH)
	return mi


## Launch from `from` (below the water) to `to` (below the water) with the top of the arc at `peak_y`; all in boat space.
func play(from: Vector3, to: Vector3, peak_y: float, water_y: float) -> void:
	_from = from
	_to = to
	_peak = peak_y
	_water_y = water_y
	_t = -LEAD
	_playing = true
	_broke = false
	_entered = false
	_swells = 0
	splashes = 0
	peak_reached = Vector3(0, -INF, 0)
	fish.hide()


func is_playing() -> bool: return _playing


## Seconds until it is over the boat; negative once it has passed.
func until_overhead() -> float: return DURATION * .5 - _t


func advance(delta: float) -> void:
	_age_water(delta)
	if not _playing: return
	_t += delta
	if _t < 0.0:
		if _swells < int((_t + LEAD) / .22) + 1:           # it is coming up: rings spread over the place it will break
			_swells += 1
			_ring(Vector3(_from.x, _water_y, _from.z), .8 + .5 * _swells, .28)
		return
	if not _broke:
		_broke = true
		fish.show()
		_stream.emitting = true
		_splash(Vector3(_from.x, _water_y, _from.z), 1.0)
	var s: float = clampf(_t / DURATION, 0.0, 1.0)
	_place(s)
	if not _entered and s > .55 and fish.position.y < _water_y:
		_entered = true
		_stream.emitting = false
		_splash(Vector3(fish.position.x, _water_y, fish.position.z), 1.35)   # the belly-flop is the bigger one
	if s >= 1.0:
		_playing = false
		fish.hide()
		landed.emit()


func _place(s: float) -> void:
	var base: Vector3 = _from.lerp(_to, s)
	var h: float = _peak - maxf(_from.y, _to.y)
	var pos: Vector3 = base + Vector3(0, 4.0 * h * s * (1.0 - s), 0)
	fish.position = pos
	if pos.y > peak_reached.y: peak_reached = pos
	var tangent: Vector3 = (_to - _from) + Vector3(0, 4.0 * h * (1.0 - 2.0 * s), 0)
	var flat: float = Vector2(tangent.x, tangent.z).length()
	# nose along the leap, but it comes down on its belly: the dive never gets as steep as the climb
	var pitch: float = atan2(tangent.y, flat)
	if pitch < 0.0: pitch *= .55
	var fwd: Vector3 = Vector3(tangent.x / flat * cos(pitch), sin(pitch), tangent.z / flat * cos(pitch))
	var b := Basis.looking_at(-fwd, Vector3.UP if absf(fwd.y) < .98 else Vector3.BACK)     # looking_at points -Z; the nose is +Z
	fish.basis = b * Basis(Vector3.BACK, .42 * sin(PI * s) + .10 * sin(_t * 9.0))           # it rolls to show its flank, shaking
	if _skin != null:
		_skin.set_shader_parameter("beat", _t * 21.0)
		_skin.set_shader_parameter("swim", lerpf(.30, .16, sin(PI * s)))
		_skin.set_shader_parameter("bow", .20 * sin(PI * s))


func _age_water(delta: float) -> void:
	for ring in _rings.duplicate():
		var age: float = float(ring.get_meta("age")) + delta
		ring.set_meta("age", age)
		var k: float = clampf(age / 1.6, 0.0, 1.0)
		var wide: float = lerpf(1.0, float(ring.get_meta("grow")), 1.0 - pow(1.0 - k, 2.0))
		ring.scale = Vector3(wide, .12, wide)
		(ring.material_override as StandardMaterial3D).albedo_color.a = float(ring.get_meta("ink")) * (1.0 - k)
		if k >= 1.0:
			_rings.erase(ring)
			ring.queue_free()
	for fx in _drops.duplicate():
		var fx_age: float = float(fx.get_meta("age")) + delta
		fx.set_meta("age", fx_age)
		if fx is CPUParticles3D and fx_age > (fx as CPUParticles3D).lifetime * .94: fx.hide()   # its last frame redraws one puff at full size
		if fx_age > 2.5:                                  # particle life plus a margin, then gone (no orphan nodes on the lake)
			_drops.erase(fx)
			fx.queue_free()


func _wet(alpha: float) -> StandardMaterial3D:
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(.93, .98, 1.0, alpha)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness = .08
	return wet


func _drop_mesh(radius: float) -> SphereMesh:
	var drop := SphereMesh.new()
	drop.radius = radius
	drop.height = radius * 2.0
	drop.radial_segments = 6
	drop.rings = 3
	drop.material = _wet(.9)
	return drop


## Water pouring off its back and tail the whole way over.
func _drip() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "WaterStream"
	p.emitting = false
	p.amount = 130
	p.lifetime = .75
	p.local_coords = false
	p.mesh = _drop_mesh(.018)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(.2, .25, LENGTH * .45)
	p.direction = Vector3.DOWN
	p.spread = 40.0
	p.initial_velocity_min = .2
	p.initial_velocity_max = 1.1
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = .5
	p.scale_amount_max = 1.5
	return p


func _burst(label: String, at: Vector3, count: int, radius: float, spread: float, speed: Vector2, mesh: Mesh, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = label
	p.amount = count
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = .94
	p.local_coords = false
	p.mesh = mesh
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3.UP
	p.spread = spread
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = .5
	p.scale_amount_max = 1.6
	p.emitting = false
	p.position = at                                       # placed before it bursts: the drops leave from where the fish is
	add_child(p)
	p.emitting = true
	p.set_meta("age", 0.0)
	_drops.append(p)
	return p


## White water: soft round puffs that swell and thin out as they fall.
func _foam(at: Vector3, size: float) -> void:
	var puff := QuadMesh.new()
	puff.size = Vector2(.42, .42)
	var white := StandardMaterial3D.new()
	white.albedo_texture = _soft()
	white.albedo_color = Color(.90, .96, 1.0, .55)
	white.vertex_color_use_as_albedo = true
	white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	puff.material = white
	var p: CPUParticles3D = _burst("FishSplashFoam", at, int(46 * size), .55 * size, 26.0, Vector2(1.6, 4.8) * size, puff, 1.0)
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, .9))
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	var swell := Curve.new()
	swell.max_value = 2.0
	swell.add_point(Vector2(0, .45))
	swell.add_point(Vector2(1, 1.8))
	p.scale_amount_curve = swell


static var _soft_tex: GradientTexture2D
static func _soft() -> GradientTexture2D:
	if _soft_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_soft_tex = GradientTexture2D.new()
		_soft_tex.gradient = g
		_soft_tex.width = 64
		_soft_tex.height = 64
		_soft_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_tex.fill_from = Vector2(.5, .5)
		_soft_tex.fill_to = Vector2(.5, 0)
	return _soft_tex


func _splash(at: Vector3, size: float) -> void:
	splashes += 1
	_burst("FishSplash", at, int(170 * size), .5 * size, 22.0, Vector2(3.0, 6.0) * size, _drop_mesh(.024), 1.15)    # the column
	_burst("FishSplashCrown", at, int(130 * size), .7 * size, 62.0, Vector2(2.4, 4.2) * size, _drop_mesh(.018), .9)  # the crown thrown outward
	_foam(at, size)
	_ring(at, 3.4 * size, .45)
	_ring(at, 5.6 * size, .24)
	if ResourceLoader.exists(SPLASH_PATH):
		var sfx := AudioStreamPlayer3D.new()
		sfx.stream = load(SPLASH_PATH) as AudioStream
		sfx.bus = "SFX"
		sfx.volume_db = 3.0 * size
		sfx.unit_size = 14.0
		sfx.pitch_scale = .82 if size > 1.0 else .95   # a big fish lands deep
		add_child(sfx)
		sfx.position = at
		if sfx.is_inside_tree(): sfx.play()
		sfx.set_meta("age", 0.0)
		_drops.append(sfx)


func _ring(at: Vector3, grow: float, ink: float) -> void:
	var ring := MeshInstance3D.new()
	ring.name = "FishSplashRing"
	var torus := TorusMesh.new()
	torus.inner_radius = .5
	torus.outer_radius = .57
	ring.mesh = torus
	var foam := StandardMaterial3D.new()
	foam.albedo_color = Color(.95, .98, 1.0, ink)
	foam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = foam
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.set_meta("age", 0.0)
	ring.set_meta("grow", grow)
	ring.set_meta("ink", ink)
	add_child(ring)
	ring.position = at + Vector3(0, .015, 0)
	ring.scale = Vector3(1, .12, 1)
	_rings.append(ring)
