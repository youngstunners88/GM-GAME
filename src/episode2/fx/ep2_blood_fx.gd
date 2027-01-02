class_name Ep2BloodFx
extends RefCounted
## Restrained blood for the Compatibility renderer: short particle spurts, surface-following
## stains, and flat drying pools. All positions and directions passed to these helpers are
## world-space. No decals, shaders, image files, autoloads, or per-frame manager are needed.

const FRESH: Color = Color(0.68, 0.018, 0.024, 1.0)
const STAIN_WET: Color = Color(0.48, 0.012, 0.016, 0.88)
const STAIN_DRY: Color = Color(0.30, 0.006, 0.009, 0.94)
const POOL_WET: Color = Color(0.44, 0.009, 0.013, 0.90)
const POOL_DRY: Color = Color(0.26, 0.005, 0.008, 0.96)
const DRY_SECONDS: float = 20.0

const BODY := preload("res://src/episode2/fx/ep2_body_strike.gd")
const IMPACT := preload("res://src/episode2/actors/ep2_impact_pose.gd")
## kind -> [bend it gives the trunk (radians), the wound's width and height against a round's stain].
const BLOWS: Dictionary = {
	"round": [0.46, Vector2(1.0, 1.0)],
	"heavy": [0.68, Vector2(1.35, 1.35)],
	"arrow": [0.28, Vector2(0.75, 0.75)],
	"axe": [0.80, Vector2(1.05, 1.55)],
}
const STAIN := 0.21                           # metres across at size 1
const LIMB_STAIN := 0.15                      # the widest a stain is on a limb, so it stays on the skin
const MAX_WOUNDS := 8                         # stains one body wears

static var _splat: ImageTexture = null


## One blow landing on a body: blood leaves the skin where it was struck, the wound stays there and moves with that bone, and the body
## gives way along `dir`. `at` may be anywhere on the line; `mark` false leaves the skin to whoever draws this body's wounds. Returns {"point", "normal", "bone", "skel"}, or {} for a rigid figure.
static func wound(fx: Node3D, body: Node3D, at: Vector3, dir: Vector3, size: float = 1.0, kind: String = "round", react: bool = true,
		mark: bool = true) -> Dictionary:
	var blow: Array = BLOWS.get(kind, BLOWS["round"])
	var line: Vector3 = dir.normalized() if dir.length_squared() > 1e-8 else Vector3.FORWARD
	var hit: Dictionary = BODY.find(body, at, line)
	var folk: Ep2TownFolk = _folk_of(body)
	if folk != null:
		folk.struck(line)
	if hit.is_empty():
		spurt(fx, at, (-line + Vector3.UP * 0.3), size)
		if is_instance_valid(body):
			stain(body, at, -line, size)
		if react and folk != null and not folk.dead:
			folk.reel()
		return {}
	var point: Vector3 = hit["point"]
	var normal: Vector3 = hit["normal"]
	var skel: Skeleton3D = hit["skel"]
	spurt(fx, point + normal * 0.01, normal * 0.8 - line * 0.4 + Vector3.UP * 0.15, size)
	if react:
		IMPACT.strike(skel, int(hit["bone"]), point, line, float(blow[0]))
	if not mark:
		return hit
	var worn: Array = skel.get_meta("wounds", []).filter(func(w: Variant) -> bool: return is_instance_valid(w))
	var trunk: bool = IMPACT._is(skel, int(hit["bone"]), IMPACT.TRUNK) or IMPACT._is(skel, int(hit["bone"]), IMPACT.ROOTS)
	var across: float = STAIN * maxf(size, 0.1)
	var shape: Vector2 = (blow[1] as Vector2) * (across if trunk else minf(across, LIMB_STAIN))
	var hold: Node3D = _wound_mark(skel, int(hit["bone"]), point, normal, shape, kind == "axe")
	worn.append(hold)
	_spatter(hold, body, hit, line, shape.y)
	while worn.size() > MAX_WOUNDS:
		(worn.pop_front() as Node).queue_free()
	skel.set_meta("wounds", worn)
	return hit


## Takes the marks of `wound` off a body whose wounds somebody else draws from now on.
static func clear_marks(body: Node3D) -> void:
	for hold in body.find_children("StruckWound*", "BoneAttachment3D", true, false):
		hold.get_parent().remove_child(hold)
		hold.queue_free()


const SOAKED: Color = Color(0.54, 0.014, 0.018, 0.96)
const SOAKED_DRY: Color = Color(0.40, 0.010, 0.014, 0.96)
const SPATTER := 5                            # small spots round a wound

## Spots of blood round the wound, each on the skin where it landed.
static func _spatter(hold: Node3D, body: Node3D, hit: Dictionary, line: Vector3, reach: float) -> void:
	var across: Vector3 = line.cross(Vector3.UP if absf(line.y) < 0.9 else Vector3.RIGHT).normalized()
	var up: Vector3 = across.cross(line)
	for k in SPATTER:
		var a: float = randf() * TAU
		var off: Vector3 = (across * cos(a) + up * sin(a)) * reach * randf_range(0.55, 1.15)
		var spot: Dictionary = BODY.find(body, (hit["point"] as Vector3) + off, line)
		if spot.is_empty() or int(spot["bone"]) != int(hit["bone"]) or (spot["point"] as Vector3).distance_to(hit["point"]) > reach * 1.6:
			continue
		var mark := MeshInstance3D.new()
		mark.name = "BloodSpot"
		var quad := QuadMesh.new()
		quad.size = Vector2(1.0, randf_range(1.0, 1.7)) * reach * randf_range(0.10, 0.26)
		mark.mesh = quad
		mark.material_override = _wound_material(SOAKED, k % WOUND_SHAPES)
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hold.add_child(mark)
		mark.transform = _bone_world(hit["skel"], int(hit["bone"])).affine_inverse() \
			* Transform3D(_quad_basis(spot["normal"]), (spot["point"] as Vector3) + (spot["normal"] as Vector3) * 0.005)


const WOUND_SHAPES := 3
static var _wound_tex: Array = []

static func _wound_material(color: Color, shape: int) -> StandardMaterial3D:
	while _wound_tex.size() < WOUND_SHAPES:
		_wound_tex.append(_wound_texture(_wound_tex.size()))
	var mat: StandardMaterial3D = _splat_material(color, 0.5)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.metallic_specular = 0.25
	mat.emission_enabled = true                   # reads as red in the shade of the woods
	mat.emission = Color(0.10, 0.0, 0.0)
	mat.albedo_texture = _wound_tex[shape]
	return mat


static var _hole_mat: StandardMaterial3D = null

static func _hole_material() -> StandardMaterial3D:
	if _hole_mat == null:
		var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
		for y in 24:
			for x in 24:
				img.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - Vector2(x - 11.5, y - 11.5).length() / 11.5) * 3.0, 0.0, 1.0)))
		_hole_mat = _splat_material(Color(0.07, 0.004, 0.006, 0.96), 0.9)
		_hole_mat.albedo_texture = ImageTexture.create_from_image(img)
		_hole_mat.render_priority = 1
	return _hole_mat


## Draws the pictures a first wound needs, one a slice, while a room is being built.
static func warm() -> void:
	while _wound_tex.size() < WOUND_SHAPES:
		if Ep2Slice.due(): await Ep2Slice.next()
		_wound_tex.append(_wound_texture(_wound_tex.size()))
	_hole_material()


## A soaked patch: thick in the middle, its edge broken by noise, with two or three runs going down from it.
static func _wound_texture(shape: int) -> ImageTexture:
	var n: int = 64
	var img := Image.create(n, n, true, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 311 + shape * 37
	noise.frequency = 0.052
	noise.fractal_octaves = 3
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + shape
	var runs: Array = []
	for i in 2 + shape % 2:
		runs.append([rng.randf_range(-0.30, 0.30), rng.randf_range(0.45, 0.92), rng.randf_range(0.035, 0.065)])
	for y in n:
		for x in n:
			var p := Vector2((x + 0.5) / n * 2.0 - 1.0, (y + 0.5) / n * 2.0 - 1.0)
			var c: Vector2 = p + Vector2(0.0, 0.18)
			var body: float = 0.60 + 0.42 * noise.get_noise_2d(x, y) - c.length()
			var wet: float = clampf(body * 7.0, 0.0, 1.0)
			for r in runs:
				var along: float = clampf((p.y + 0.15) / (float(r[1]) + 0.15), 0.0, 1.0)
				if p.y > -0.15 and p.y < float(r[1]):
					var wide: float = float(r[2]) * (1.25 - 0.75 * along) + 0.012 * noise.get_noise_2d(x * 3.0, y)
					wet = maxf(wet, clampf((wide - absf(p.x - float(r[0]) - 0.03 * sin(p.y * 7.0))) * 40.0, 0.0, 1.0))
				var drop: float = p.distance_to(Vector2(float(r[0]) + 0.03 * sin(float(r[1]) * 7.0), float(r[1])))
				wet = maxf(wet, clampf((float(r[2]) * 0.8 - drop) * 30.0, 0.0, 1.0))
			var dark: float = lerpf(1.0, 0.68, clampf(body * 2.2, 0.0, 1.0)) + 0.18 * noise.get_noise_2d(x * 2.0 + 90.0, y * 2.0)
			img.set_pixel(x, y, Color(dark, dark, dark, wet * 0.95))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _folk_of(body: Node) -> Ep2TownFolk:
	while body != null and not body is Ep2TownFolk:
		body = body.get_parent()
	return body as Ep2TownFolk


## The stain and, in the middle of it, the hole of a round or the cut of the axe, fixed to the struck bone.
static func _wound_mark(skel: Skeleton3D, bone: int, at: Vector3, n: Vector3, shape: Vector2, cut: bool) -> Node3D:
	var hold := BoneAttachment3D.new()
	hold.name = "StruckWound"
	skel.add_child(hold)
	hold.bone_name = skel.get_bone_name(bone)
	var into: Transform3D = _bone_world(skel, bone).affine_inverse()
	for layer in 2:
		var mark := MeshInstance3D.new()
		mark.name = "BloodStain" if layer == 0 else "WoundHole"
		var quad := QuadMesh.new()
		quad.size = shape if layer == 0 else (Vector2(shape.x * 0.22, shape.y * 0.72) if cut else Vector2.ONE * shape.x * 0.24)
		mark.mesh = quad
		mark.material_override = _wound_material(SOAKED, randi() % WOUND_SHAPES) if layer == 0 else _hole_material()
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hold.add_child(mark)
		mark.transform = into * Transform3D(_quad_basis(n) * Basis(Vector3.BACK, 0.45 if cut and layer == 1 else 0.0), at + n * 0.006)
		if layer == 1:
			mark.translate_object_local(Vector3(0.0, 0.0, 0.002))
		elif mark.is_inside_tree():
			mark.create_tween().tween_property(mark.material_override, "albedo_color", SOAKED_DRY, DRY_SECONDS)
	return hold


## A one-shot spurt of small dark-red droplets and a faint mist. The root frees itself
## after 1.2 seconds; at man size the droplets travel less than half a metre forward.
static func spurt(parent: Node3D, at: Vector3, dir: Vector3, size: float = 1.0) -> Node3D:
	var s: float = maxf(size, 0.1)
	var d: Vector3 = dir.normalized() if dir.length_squared() > 0.000001 else Vector3.FORWARD
	var root := Node3D.new()
	root.name = "BloodSpurt"
	parent.add_child(root)
	if root.is_inside_tree():
		root.global_transform = Transform3D(Basis.IDENTITY, at)
	else:
		root.position = at

	var drop_mesh := SphereMesh.new()
	drop_mesh.radius = 0.006 * s
	drop_mesh.height = 0.012 * s
	drop_mesh.radial_segments = 6
	drop_mesh.rings = 3
	var drop_mat := StandardMaterial3D.new()
	drop_mat.albedo_color = FRESH
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mat.roughness = 0.34
	var drops := CPUParticles3D.new()
	drops.name = "Droplets"
	drops.amount = 16
	drops.lifetime = 0.52
	drops.lifetime_randomness = 0.22
	drops.one_shot = true
	drops.explosiveness = 1.0
	drops.randomness = 0.3
	drops.local_coords = false
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	drops.emission_sphere_radius = 0.008 * s
	drops.direction = d
	drops.spread = 16.0
	drops.gravity = Vector3(0.0, -4.0, 0.0)
	drops.initial_velocity_min = 0.32 * sqrt(s)
	drops.initial_velocity_max = 0.68 * sqrt(s)
	drops.scale_amount_min = 0.7
	drops.scale_amount_max = 1.25
	drops.mesh = drop_mesh
	drops.material_override = drop_mat
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(drops)

	var mist_mesh := QuadMesh.new()
	mist_mesh.size = Vector2.ONE * (0.065 * s)
	var mist_mat := StandardMaterial3D.new()
	mist_mat.albedo_color = Color(0.25, 0.012, 0.017, 0.16)
	mist_mat.albedo_texture = _splat_texture()
	mist_mat.roughness = 1.0
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mist_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mist_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var mist := CPUParticles3D.new()
	mist.name = "Mist"
	mist.amount = 4
	mist.lifetime = 0.26
	mist.one_shot = true
	mist.explosiveness = 1.0
	mist.local_coords = false
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	mist.emission_sphere_radius = 0.012 * s
	mist.direction = d
	mist.spread = 24.0
	mist.gravity = Vector3.ZERO
	mist.initial_velocity_min = 0.08 * sqrt(s)
	mist.initial_velocity_max = 0.20 * sqrt(s)
	mist.scale_amount_min = 0.7
	mist.scale_amount_max = 1.4
	mist.mesh = mist_mesh
	mist.material_override = mist_mat
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mist)
	drops.emitting = true
	mist.emitting = true
	if root.is_inside_tree():
		var cleanup: Tween = root.create_tween()
		cleanup.tween_interval(1.2)
		cleanup.tween_callback(root.queue_free)
	return root


## A small irregular stain facing `normal`, four millimetres off the wound. On a rig it is
## attached to the closest torso-like bone (or the closest bone if the rig has unusual names),
## so it follows both the skeleton and the body's fall. Without a rig it follows the figure's model, or `body`.
static func stain(body: Node3D, at: Vector3, normal: Vector3, size: float = 1.0) -> Node3D:
	var n: Vector3 = normal.normalized() if normal.length_squared() > 0.000001 else Vector3.FORWARD
	var mark := MeshInstance3D.new()
	mark.name = "BloodStain"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * (0.15 * maxf(size, 0.1))
	mark.mesh = quad
	mark.material_override = _splat_material(STAIN_WET, 0.30)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var desired := Transform3D(_quad_basis(n), at + n * 0.004)
	var chosen: Array = _nearest_torso(body, at)
	if not chosen.is_empty():
		var skel: Skeleton3D = chosen[0]
		var bone_idx: int = int(chosen[1])
		var attachment := BoneAttachment3D.new()
		attachment.name = "StainBoneAttachment"
		skel.add_child(attachment)
		attachment.bone_name = skel.get_bone_name(bone_idx)
		attachment.add_child(mark)
		# BoneAttachment3D's world transform is the skeleton transform times this global pose.
		# Computing against it now also compensates for a scaled GLB without waiting a frame.
		mark.transform = _bone_world(skel, bone_idx).affine_inverse() * desired
	else:
		var figure: Variant = body.get("model")                  # an unrigged figure falls by turning its model: the stain turns with it
		(figure if figure is Node3D and is_instance_valid(figure) else body).add_child(mark)
		if mark.is_inside_tree():
			mark.global_transform = desired
		else:
			mark.transform = desired
	if mark.is_inside_tree():
		var dry: Tween = mark.create_tween()
		dry.tween_property(mark.material_override, "albedo_color", STAIN_DRY, DRY_SECONDS)
	return mark


## A glossy, soft-edged pool lying horizontally 12 mm above `at_ground`. Its local X/Y
## scale is the current radius in the parent's units, growing with an ease-out from 0.08 m to `radius`. It is part of its parent: a room
## shown from another place, or a raft going down the river, takes its blood along.
static func pool(parent: Node3D, at_ground: Vector3, radius: float, grow_s: float = 6.0) -> Node3D:
	var r: float = maxf(radius, 0.01)
	var start: float = minf(0.08, r)
	var mark := MeshInstance3D.new()
	mark.name = "BloodPool"
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	mark.mesh = quad
	mark.material_override = _splat_material(POOL_WET, 0.18)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mark)
	var flat := Basis(Vector3.RIGHT, -PI * 0.5)
	var unit: float = 1.0
	if mark.is_inside_tree():
		mark.global_transform = Transform3D(flat, at_ground + Vector3(0.0, 0.012, 0.0))
	else:
		mark.transform = Transform3D(flat, at_ground + Vector3(0.0, 0.012, 0.0))
	if mark.is_inside_tree():
		unit = 1.0 / maxf(parent.global_basis.get_scale().x, 0.001)
	mark.scale = Vector3(start * unit, start * unit, 1.0)
	if mark.is_inside_tree():
		var grow: Tween = mark.create_tween()
		grow.tween_property(mark, "scale", Vector3(r * unit, r * unit, 1.0), maxf(grow_s, 0.01)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		var dry: Tween = mark.create_tween()
		dry.tween_property(mark.material_override, "albedo_color", POOL_DRY, DRY_SECONDS)
	return mark


const BLOOM_COLOR: Color = Color(0.46, 0.012, 0.018, 0.82)
const BLOOM_LIFE: float = 11.0

## Blood in moving water: a cloud on the surface that spreads to `radius`, is drawn out along `drift` (m/s, the current) as it is
## carried off, and thins to nothing. `at_surface` is in `parent`'s frame. Frees itself.
static func water_bloom(parent: Node3D, at_surface: Vector3, radius: float, drift: Vector3) -> Node3D:
	var mark := MeshInstance3D.new()
	mark.name = "BloodInWater"
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	quad.orientation = PlaneMesh.FACE_Y
	mark.mesh = quad
	var mat: StandardMaterial3D = _splat_material(BLOOM_COLOR, 0.3)
	mat.render_priority = 2                                       # over the river's own transparent surface
	mark.material_override = mat
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mark)
	mark.position = at_surface + Vector3(0.0, 0.04, 0.0)
	if drift.length_squared() > 0.0001:
		mark.rotation.y = atan2(drift.x, drift.z)
	mark.scale = Vector3(radius * 0.3, 1.0, radius * 0.3)
	if mark.is_inside_tree():
		var spread: Tween = mark.create_tween().set_parallel(true)
		spread.tween_property(mark, "scale", Vector3(radius, 1.0, radius * 1.7), BLOOM_LIFE * 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		spread.tween_property(mark, "position", mark.position + drift * BLOOM_LIFE, BLOOM_LIFE)
		spread.tween_property(mat, "albedo_color:a", 0.0, BLOOM_LIFE * 0.6).set_delay(BLOOM_LIFE * 0.4)
		spread.chain().tween_callback(mark.queue_free)
	return mark


static func _splat_material(color: Color, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = _splat_texture()
	mat.roughness = roughness
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return mat


static func _quad_basis(normal: Vector3) -> Basis:
	var up: Vector3 = Vector3.UP
	if absf(normal.dot(up)) > 0.96:
		up = Vector3.FORWARD
	# QuadMesh's front is +Z; Basis.looking_at aims -Z at its argument.
	return Basis.looking_at(-normal, up)


static func _bone_world(skel: Skeleton3D, bone_idx: int) -> Transform3D:
	var pose: Transform3D = skel.get_bone_global_pose(bone_idx)
	return skel.global_transform * pose if skel.is_inside_tree() else skel.transform * pose


static func _nearest_torso(body: Node3D, at: Vector3) -> Array:
	var best_skel: Skeleton3D = null
	var best_bone: int = -1
	var best_d: float = INF
	var any_skel: Skeleton3D = null
	var any_bone: int = -1
	var any_d: float = INF
	for node in body.find_children("*", "Skeleton3D", true, false):
		var skel: Skeleton3D = node as Skeleton3D
		for i in skel.get_bone_count():
			var d: float = _bone_world(skel, i).origin.distance_squared_to(at)
			if d < any_d:
				any_d = d
				any_skel = skel
				any_bone = i
			var key: String = str(skel.get_bone_name(i)).to_lower()
			if ("spine" in key or "chest" in key or "torso" in key) and d < best_d:
				best_d = d
				best_skel = skel
				best_bone = i
	if best_skel != null:
		return [best_skel, best_bone]
	if any_skel != null:
		return [any_skel, any_bone]
	return []


static func _splat_texture() -> ImageTexture:
	if _splat != null:
		return _splat
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var nx: float = (float(x) + 0.5) / 32.0 - 1.0
			var ny: float = (float(y) + 0.5) / 32.0 - 1.0
			var radius: float = sqrt(nx * nx + ny * ny)
			var angle: float = atan2(ny, nx)
			var edge: float = 0.82 + 0.09 * sin(angle * 5.0 + 0.7) + 0.055 * sin(angle * 9.0 - 1.3) + 0.03 * sin(angle * 17.0 + 2.1)
			var alpha: float = clampf((edge - radius) / 0.18, 0.0, 1.0)
			alpha = alpha * alpha * (3.0 - 2.0 * alpha)
			var grain: float = 0.92 + 0.08 * sin(nx * 37.0 + sin(ny * 21.0)) * sin(ny * 31.0 - nx * 8.0)
			image.set_pixel(x, y, Color(grain, grain, grain, alpha))
	_splat = ImageTexture.create_from_image(image)
	return _splat
