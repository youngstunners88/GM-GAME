class_name Ep2Meadow
extends RefCounted
## A wildflower meadow patch: ragged grass ground and alpha-cut clumps of grass and flowers.

const DIR := "res://src/episode2/extras/ufo/"
## [card, share of the clumps, height min, height max] (m). Plain grass dominates; flowers drift in patches.
const CARDS: Array = [["meadow_grass", 0.55, 0.34, 0.66], ["meadow_buttercup", 0.19, 0.38, 0.6],
	["meadow_poppy", 0.14, 0.36, 0.56], ["meadow_vetch", 0.12, 0.34, 0.54]]
const CLUMPS_PER_M2 := 5.0
const FLOWER_CELL := 2.6                 # m: flower kinds gather in drifts of about this size

const CARD_SHADER := """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D card : source_color, filter_linear_mipmap, repeat_disable;
void vertex() {
	vec3 root = (MODEL_MATRIX * INSTANCE_CUSTOM).xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = (1.0 - UV.y) * (1.0 - UV.y);
	VERTEX.x += sin(TIME * 1.7 + w.x * 0.6 + w.z * 0.4 + root.x) * 0.06 * sway;
}
void fragment() {
	vec4 c = texture(card, UV);
	ALBEDO = c.rgb * COLOR.rgb * mix(0.62, 1.0, 1.0 - UV.y);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.32;
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
"""


## A meadow texture from the streamed pack, or null while the pack is missing.
static func texture(card: String) -> Texture2D:
	var path: String = DIR + card + ".png"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Builds the patch under `parent`: `lobes` = [[centre, radius], ...] in the parent's frame, on flat ground at y 0.
static func build(parent: Node3D, lobes: Array, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in lobes.size():
		_ground(parent, lobes[i][0], float(lobes[i][1]), 0.015 + 0.004 * float(i), rng, i)
	var placed: Array = []
	for c in CARDS:
		placed.append([])
	for i in lobes.size():
		var centre: Vector3 = lobes[i][0]
		var radius: float = lobes[i][1]
		for n in int(PI * radius * radius * CLUMPS_PER_M2):
			var a: float = rng.randf() * TAU
			var r: float = radius * sqrt(rng.randf()) * 1.06
			var at: Vector3 = centre + Vector3(cos(a) * r, 0.0, sin(a) * r)
			if _covered(at, lobes, i):
				continue
			var kind: int = _kind(at, rng, seed)
			var edge: float = 1.0 - 0.45 * smoothstep(0.75, 1.06, r / radius)       # shorter at the rim
			var h: float = rng.randf_range(float(CARDS[kind][2]), float(CARDS[kind][3])) * edge
			(placed[kind] as Array).append([at, h, rng.randf() * PI])
			var low: Vector3 = at + Vector3(rng.randf_range(-0.3, 0.3), 0.0, rng.randf_range(-0.3, 0.3))
			(placed[0] as Array).append([low, rng.randf_range(0.17, 0.27) * edge, rng.randf() * PI])      # low growth over the bare gaps
	for k in CARDS.size():
		_clumps(parent, CARDS[k][0], placed[k], rng)


static func _covered(at: Vector3, lobes: Array, mine: int) -> bool:
	for j in mine:
		if Vector2(at.x - (lobes[j][0] as Vector3).x, at.z - (lobes[j][0] as Vector3).z).length() < float(lobes[j][1]) * 0.9:
			return true
	return false


static func _kind(at: Vector3, rng: RandomNumberGenerator, seed: int) -> int:
	if rng.randf() < 0.4:
		return 0
	var cell := Vector2i(int(floor(at.x / FLOWER_CELL)), int(floor(at.z / FLOWER_CELL)))
	var roll: float = float(absi(hash([cell, seed])) % 1000) / 1000.0
	var sum: float = 0.0
	for k in CARDS.size():
		sum += float(CARDS[k][1])
		if roll < sum:
			return k
	return 0


static func _clumps(parent: Node3D, card: String, rows: Array, rng: RandomNumberGenerator) -> void:
	if rows.is_empty():
		return
	var mat := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = CARD_SHADER
	mat.shader = shader
	mat.set_shader_parameter("card", texture(card))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _crossed_quads(mat)
	mm.instance_count = rows.size()
	for i in rows.size():
		var h: float = rows[i][1]
		var b := Basis(Vector3.UP, rows[i][2]) * Basis.from_scale(Vector3(h * 1.25, h, h * 1.25))
		mm.set_instance_transform(i, Transform3D(b, rows[i][0]))
		var v: float = rng.randf_range(0.82, 1.05)
		mm.set_instance_color(i, Color(v, v, v * rng.randf_range(0.85, 1.0)))
	var node := MultiMeshInstance3D.new()
	node.name = "Grass" if card == "meadow_grass" else "Flowers_" + card.trim_prefix("meadow_")
	node.multimesh = mm
	node.visible = mat.get_shader_parameter("card") != null      # no cut-out, no white squares
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


## Three quads at 60 degrees, 1 x 1 m, rooted at the origin.
static func _crossed_quads(mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in 3:
		var side: Vector3 = Basis(Vector3.UP, PI * float(q) / 3.0) * Vector3(0.5, 0.0, 0.0)
		var corners: Array = [[-side, Vector2(0, 1)], [-side + Vector3.UP, Vector2(0, 0)],
			[side + Vector3.UP, Vector2(1, 0)], [side, Vector2(1, 1)]]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_uv(corners[i][1])
			st.set_normal(Vector3.UP)
			st.add_vertex(corners[i][0])
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


## A lobe of grassed ground with an uneven rim that fades into the sand.
static func _ground(parent: Node3D, centre: Vector3, radius: float, y: float, rng: RandomNumberGenerator, index: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 40
	var inner: Array = []
	var outer: Array = []
	for i in segments:
		var a: float = TAU * float(i) / float(segments)
		var r: float = radius * rng.randf_range(0.82, 1.0)
		inner.append(Vector3(cos(a) * r, 0.0, sin(a) * r))
		outer.append(Vector3(cos(a), 0.0, sin(a)) * (r + rng.randf_range(0.7, 1.6)))
	var point := func(p: Vector3, alpha: float) -> void:
		st.set_color(Color(1, 1, 1, alpha))
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(centre.x + p.x, centre.z + p.z) / 2.2)
		st.add_vertex(p)
	for i in segments:
		var j: int = (i + 1) % segments
		point.call(Vector3.ZERO, 1.0)
		point.call(inner[i], 1.0)
		point.call(inner[j], 1.0)
		point.call(inner[i], 1.0)
		point.call(outer[i], 0.0)
		point.call(outer[j], 0.0)
		point.call(inner[i], 1.0)
		point.call(outer[j], 0.0)
		point.call(inner[j], 1.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = texture("meadow_ground")
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	var node := MeshInstance3D.new()
	node.name = "Turf%d" % index
	node.mesh = st.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = centre + Vector3(0.0, y, 0.0)
	parent.add_child(node)
