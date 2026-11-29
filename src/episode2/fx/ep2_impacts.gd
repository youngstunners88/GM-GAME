extends RefCounted
## Untyped (no class_name, no class-cache step): preload it - `const IMPACTS := preload("res://src/episode2/fx/ep2_impacts.gd")`.
## WHERE A ROUND OR A SWING LANDS, THE WORLD SHOWS IT (founder 2026-11-29: "the ground needs to reflect damage when shot period no
## matter the weapon especially the gatling and this is the case for any weapon or item that is shot in episode 2").
##
## One call per landed round or swing: a short puff of what was struck (sand, dirt, grass, wood splinters, stone chips) and a lasting
## mark on it (a scuffed crater in the ground, a gouge in timber, a pale chip in stone). Marks stand MARK_LIFT off the surface so they
## never z-fight with it, and each parent keeps at most MAX_MARKS (the oldest goes) so a Gatling drum cannot cost the web build a frame.
## Parent them to the room's attempt_fx_root() so a death retry clears them with the attempt (skill checkpoint-rollback).
## Which surface reacts how lives in the hit-reaction table: .claude/skills/ep2-hit-reaction-logic/SKILL.md.

const MAX_MARKS := 64
const MARK_LIFT := 0.012            # metres off the struck surface: clear of depth precision at street distances
const PUFF_LIFE := 0.7

## surface -> [mark colour, puff colour, mark size (m), puff count, puff speed]
const SURFACES := {
	"sand": [Color(0.36, 0.27, 0.17, 0.78), Color(0.82, 0.70, 0.52, 0.85), 0.16, 14, 2.4],
	"dirt": [Color(0.17, 0.12, 0.08, 0.82), Color(0.46, 0.36, 0.26, 0.85), 0.14, 12, 2.2],
	"grass": [Color(0.20, 0.15, 0.09, 0.80), Color(0.40, 0.44, 0.24, 0.80), 0.13, 10, 2.0],
	"wood": [Color(0.16, 0.10, 0.05, 0.92), Color(0.70, 0.54, 0.34, 0.95), 0.07, 9, 3.2],
	"stone": [Color(0.82, 0.80, 0.74, 0.70), Color(0.66, 0.64, 0.60, 0.90), 0.08, 8, 3.6],
	"metal": [Color(0.55, 0.52, 0.48, 0.85), Color(1.00, 0.82, 0.45, 1.00), 0.05, 6, 4.5],
}

static var _tex: ImageTexture = null
static var _mats: Dictionary = {}


## Mark `point` on a surface facing `normal` and puff it. Returns the mark (null for an unknown surface or a null parent).
static func hit(parent: Node3D, point: Vector3, normal: Vector3, surface: String = "dirt", scale: float = 1.0) -> MeshInstance3D:
	if parent == null or not SURFACES.has(surface):
		return null
	var row: Array = SURFACES[surface]
	var n: Vector3 = normal.normalized() if normal.length_squared() > 1e-6 else Vector3.UP
	var mark := MeshInstance3D.new()
	mark.name = "Impact"
	var q := QuadMesh.new()
	var size: float = float(row[2]) * scale
	q.size = Vector2(size, size)
	mark.mesh = q
	mark.material_override = _mark_material(surface)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mark)
	mark.global_transform = Transform3D(_facing(n), point + n * MARK_LIFT)
	mark.rotate_object_local(Vector3.FORWARD, randf() * TAU)
	_keep(parent, mark)
	_puff(parent, point + n * 0.03, n, row)
	return mark


## The ground under a round: where the ray from `eye` along `dir` meets the plane y = `floor_y` within `reach`, or null.
static func ground_point(eye: Vector3, dir: Vector3, floor_y: float, reach: float) -> Variant:
	if dir.y > -1e-4:
		return null
	var t: float = (floor_y - eye.y) / dir.y
	if t <= 0.05 or t > reach:
		return null
	return eye + dir * t


## Count of marks under `parent` (evidence for tests).
static func marks(parent: Node3D) -> int:
	if parent == null or not parent.has_meta("impact_marks"):
		return 0
	var n: int = 0
	for w in parent.get_meta("impact_marks"):
		if (w as WeakRef).get_ref() != null:
			n += 1
	return n


static func _keep(parent: Node3D, mark: MeshInstance3D) -> void:
	var list: Array = parent.get_meta("impact_marks") if parent.has_meta("impact_marks") else []
	list.append(weakref(mark))
	while list.size() > MAX_MARKS:
		var old: Node = (list.pop_front() as WeakRef).get_ref()
		if old != null:
			old.queue_free()
	parent.set_meta("impact_marks", list)


static func _puff(parent: Node3D, at: Vector3, n: Vector3, row: Array) -> void:
	var p := CPUParticles3D.new()
	p.name = "ImpactPuff"
	p.one_shot = true
	p.emitting = false
	p.amount = int(row[3])
	p.lifetime = PUFF_LIFE
	p.explosiveness = 0.95
	p.direction = n
	p.spread = 38.0
	p.initial_velocity_min = float(row[4]) * 0.5
	p.initial_velocity_max = float(row[4])
	p.gravity = Vector3(0, -6.0, 0)
	p.scale_amount_min = 0.03
	p.scale_amount_max = 0.07
	p.color = row[1]
	var dot := QuadMesh.new()
	dot.size = Vector2(1, 1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = _radial()
	dot.material = m
	p.mesh = dot
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	var tree: SceneTree = parent.get_tree()
	if tree != null:
		tree.create_timer(PUFF_LIFE + 0.4, false).timeout.connect(func() -> void:
			if is_instance_valid(p):
				p.queue_free())


static func _mark_material(surface: String) -> StandardMaterial3D:
	if _mats.has(surface):
		return _mats[surface]
	var m := StandardMaterial3D.new()
	m.albedo_color = (SURFACES[surface] as Array)[0]
	m.albedo_texture = _radial()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[surface] = m
	return m


## A soft-edged disc: dense in the middle, ragged at the rim (one 32 px texture for every mark and puff).
static func _radial() -> ImageTexture:
	if _tex != null:
		return _tex
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1886
	for y in 32:
		for x in 32:
			var d: float = Vector2(x - 15.5, y - 15.5).length() / 15.5
			var a: float = clampf(1.15 - d * d * (1.0 + rng.randf() * 0.35), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_tex = ImageTexture.create_from_image(img)
	return _tex


## A basis whose +Z points along `n` (a QuadMesh faces +Z).
static func _facing(n: Vector3) -> Basis:
	var up: Vector3 = Vector3.UP if absf(n.dot(Vector3.UP)) < 0.98 else Vector3.FORWARD
	var x: Vector3 = up.cross(n).normalized()
	var y: Vector3 = n.cross(x).normalized()
	return Basis(x, y, n)
