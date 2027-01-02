extends RefCounted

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


const CHIP_SIZE := {"round": Vector2(0.11, 0.17), "heavy": Vector2(0.17, 0.26), "arrow": Vector2(0.06, 0.10), "axe": Vector2(0.30, 0.17)}
const CHIP_KINDS := 3                # drawn shapes of each chip, so two never look the same
const CHIPS_FLY := {"round": 9, "heavy": 15, "arrow": 4, "axe": 16}

## Timber (a trunk, a wall) chipped at `point`: the fresh wood shows where the round or the pick went in, bark or paint is torn round it and
## the splinters fly. `cut` is the way the blow travelled (the pick's cut lies along it); `bend` is the trunk's radius, 0 for a flat wall.
static func chip(parent: Node3D, point: Vector3, normal: Vector3, kind: String = "round", cut: Vector3 = Vector3.ZERO, bend: float = 0.0) -> MeshInstance3D:
	if parent == null:
		return null
	var n: Vector3 = normal.normalized() if normal.length_squared() > 1e-6 else Vector3.BACK
	var axe: bool = kind == "axe"
	var size: Vector2 = (CHIP_SIZE.get(kind, CHIP_SIZE["round"]) as Vector2) * randf_range(0.85, 1.2)
	var turn: float = randf_range(-0.16, 0.16)
	var face: Basis = _facing(n)
	if axe and cut.length_squared() > 1e-6:
		var flat: Vector2 = Vector2(cut.dot(face.x), cut.dot(face.y))
		if flat.length() > 0.15:
			turn += flat.angle() if absf(flat.angle()) < PI * 0.5 else flat.angle() - PI
	var mark := MeshInstance3D.new()
	mark.name = "Impact"
	mark.set_meta("chip", kind)
	mark.mesh = _bent_patch(size, turn, bend)
	mark.material_override = _chip_material("axe" if axe else "round", randi() % CHIP_KINDS)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mark)
	mark.global_transform = Transform3D(face, point + n * MARK_LIFT)
	_keep(parent, mark)
	_splinters(parent, point + n * 0.03, n, int(CHIPS_FLY.get(kind, 9)), 1.5 if axe else 1.0)
	return mark


## A patch `size` across, turned by `turn` in its plane and wrapped round an upright trunk of radius `bend` (0: flat).
static func _bent_patch(size: Vector2, turn: float, bend: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps: int = 6 if bend > 0.0 else 1
	for j in steps:
		for i in steps:
			for c in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var uv := Vector2(float(i + c[0]) / steps, float(j + c[1]) / steps)
				var p: Vector2 = ((uv - Vector2(0.5, 0.5)) * Vector2(size.x, -size.y)).rotated(turn)
				var a: float = p.x / bend if bend > 0.0 else 0.0
				st.set_uv(uv)
				st.set_normal(Vector3(sin(a), 0.0, cos(a)))
				st.add_vertex(Vector3(sin(a) * bend, p.y, (cos(a) - 1.0) * bend) if bend > 0.0 else Vector3(p.x, p.y, 0.0))
	return st.commit()


## Draws the chips ahead of the first blow on timber, one a slice, while a room is being built.
static func warm() -> void:
	for kind in ["round", "axe"]:
		for shape in CHIP_KINDS:
			if Ep2Slice.due(): await Ep2Slice.next()
			_chip_material(kind, shape)


static func _chip_material(kind: String, shape: int) -> StandardMaterial3D:
	var key: String = "chip_%s_%d" % [kind, shape]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = _chip_texture(kind == "axe", shape)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.95
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.texture_repeat = false
		_mats[key] = m
	return _mats[key]


## A round's chip: a dark bore in a torn upright sliver of pale wood. The pick's: a wedge, its deep side dark, its cut face pale and grained.
static func _chip_texture(axe: bool, shape: int) -> ImageTexture:
	var w: int = 72 if axe else 44
	var h: int = 44 if axe else 68
	var img := Image.create(w, h, true, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 41 + shape * 17 + (7 if axe else 0)
	noise.frequency = 0.092
	for y in h:
		for x in w:
			var p := Vector2((float(x) + 0.5) / w * 2.0 - 1.0, (float(y) + 0.5) / h * 2.0 - 1.0)
			var torn: float = noise.get_noise_2d(x * 2.2, y * 0.7) * 0.55 + noise.get_noise_2d(x * 6.0, y * 1.6) * 0.25
			var r: float = Vector2(p.x, p.y * (1.25 if axe else 1.0)).length() + torn
			var grain: float = 0.86 + 0.20 * noise.get_noise_2d(x * 5.0, y * 0.45) + 0.05 * sin(float(x) * 1.9)
			var wood := Color(0.84, 0.64, 0.40) * grain
			if axe:
				var deep: float = clampf(1.0 - absf(p.y + 0.16 + torn * 0.3) * 5.0, 0.0, 1.0) * clampf(1.25 - absf(p.x) * 1.35, 0.0, 1.0)
				wood = wood.lerp(Color(0.16, 0.09, 0.05), deep * 0.92)
				wood = wood.lerp(Color(0.97, 0.80, 0.55), clampf(p.y, 0.0, 1.0) * 0.45)
			else:
				var bore: float = clampf((0.30 - Vector2(p.x, p.y * 1.55).length()) * 9.0, 0.0, 1.0)
				wood = wood.lerp(Color(0.06, 0.035, 0.02), bore)
			var edge: float = clampf((r - 0.62) * 6.0, 0.0, 1.0)          # the torn rim, in shadow under the lifted bark
			wood = wood.lerp(Color(0.20, 0.12, 0.07), edge * 0.85)
			wood.a = clampf((0.86 - r) * 9.0, 0.0, 1.0)
			img.set_pixel(x, y, wood)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _splinters(parent: Node3D, at: Vector3, n: Vector3, count: int, size: float) -> void:
	var p := CPUParticles3D.new()
	p.name = "Splinters"
	p.one_shot = true
	p.emitting = false
	p.amount = count
	p.lifetime = PUFF_LIFE
	p.explosiveness = 0.96
	p.direction = (n + Vector3.UP * 0.35).normalized()
	p.spread = 42.0
	p.initial_velocity_min = 1.4
	p.initial_velocity_max = 3.6
	p.gravity = Vector3(0, -8.5, 0)
	p.scale_amount_min = 0.5 * size
	p.scale_amount_max = 1.5 * size
	p.particle_flag_align_y = true                  # each flies end first
	var box := BoxMesh.new()
	box.size = Vector3(0.008, 0.034, 0.005)
	if not _mats.has("splinter"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.72, 0.52, 0.31)
		m.roughness = 0.95
		_mats["splinter"] = m
	box.material = _mats["splinter"]
	p.mesh = box
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	if p.is_inside_tree():
		p.get_tree().create_timer(PUFF_LIFE + 0.4, false).timeout.connect(func() -> void:
			if is_instance_valid(p):
				p.queue_free())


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
