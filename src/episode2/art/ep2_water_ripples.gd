class_name Ep2WaterRipples
extends Node3D
## Rings spreading on still water where something touches it (founder 2026-11-29 B8: the horse walks INTO the lake to drink - "add ripples
## where the hooves and muzzle meet the water"). Separate flat ring cards a hair above the surface, alpha-faded: the lake's own water shader
## and its reflections are untouched (skill ep2-lake-water-build). A small fixed pool, no allocation per ring.

const POOL := 10
const LIFE := 1.8            # seconds a ring lives
const GROW := 0.9            # m of radius it reaches
const LIFT := 0.012          # above the water plane: never z-fights the surface

var water_y: float = 0.0
var _rings: Array = []       # [MeshInstance3D, age (s), max radius]
var _next: int = 0
var _mat: StandardMaterial3D = null


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_texture = _ring_tex()
	_mat.albedo_color = Color(0.86, 0.92, 0.95, 0.0)
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.render_priority = 1
	for i in POOL:
		var mi := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(2.0, 2.0)
		mi.mesh = q
		mi.material_override = _mat.duplicate()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		mi.name = "Ripple%d" % i
		add_child(mi)
		_rings.append([mi, LIFE, GROW])


## Start a ring at `p` (world x/z; y snaps to the water). `size` scales its final radius (a muzzle sip is small, a hoof step bigger).
func touch(p: Vector3, size: float = 1.0) -> void:
	if _rings.is_empty():
		return
	var r: Array = _rings[_next]
	_next = (_next + 1) % _rings.size()
	var mi: MeshInstance3D = r[0]
	mi.global_position = Vector3(p.x, water_y + LIFT, p.z)
	mi.visible = true
	r[1] = 0.0
	r[2] = GROW * size


func live_count() -> int:
	var n: int = 0
	for r in _rings:
		if float(r[1]) < LIFE:
			n += 1
	return n


func _process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	for r in _rings:
		if float(r[1]) >= LIFE:
			continue
		r[1] = float(r[1]) + delta
		var k: float = clampf(float(r[1]) / LIFE, 0.0, 1.0)
		var mi: MeshInstance3D = r[0]
		var rad: float = lerpf(0.08, float(r[2]), 1.0 - pow(1.0 - k, 2.0))
		mi.scale = Vector3(rad, 1.0, rad)
		(mi.material_override as StandardMaterial3D).albedo_color.a = 0.55 * (1.0 - k) * smoothstep(0.0, 0.08, k)
		if k >= 1.0:
			mi.visible = false


## A thin bright ring with a soft inner trail (64 px, no file).
static func _ring_tex() -> ImageTexture:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d: float = Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5).length() / (n * 0.5)
			var ring: float = exp(-pow((d - 0.86) / 0.06, 2.0)) + 0.35 * exp(-pow((d - 0.66) / 0.05, 2.0))
			img.set_pixel(x, y, Color(1, 1, 1, clampf(ring, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)
