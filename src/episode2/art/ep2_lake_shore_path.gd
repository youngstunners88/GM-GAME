class_name Ep2LakeShorePath
extends RefCounted
## THE SHORE TRAIL, WORN INTO THE GROUND (New Fixes C6, founder 2026-11-29, images 15-16: "Follow the shore trail to the river overlook"
## but no trail can be seen on the grass - asked for "many times"). The walkable corridor and its six-metre climb always existed
## (Ep2LakeLandform: x -14 .. -0.5, path_height(z)); the only mark on it was the terrain shader's dark band, which vanishes in the trees'
## shade at the trail head (image15) and reads as a muddy rut on the climb (image16). This lays a trodden-earth ribbon down the corridor from where Logan stands to the top of the overlook (WALK_ON_Z),
## on the ground's own height (2-3 cm proud, no z-fight), soft at its edges, with a darker tamped centre and a scatter of stones, so a
## player can follow it with the HUD hidden. Main-pack textures only (the lake's own gravel), no streamed bytes.

const Z_FROM := -2.0                  # beside Logan's mark (LogansLakeChamber.LOGAN_MARK z 8): where the objective is given
const Z_TO := 64.0                    # just past WALK_ON_Z 63.4, the overlook's top
const HALF := 0.95                    # half width of the trodden earth (the soft verge adds 0.45 each side)
const VERGE := 0.45
const LIFT := 0.025
const EARTH := "res://src/episode2/assets/woods/tex_woods_floor.jpg"   # the lake's own forest-floor earth (main pack)


## The path's centre line x at z: down the middle of the walkable corridor, with a gentle meander, ending on the overlook (x -8).
static func center_x(z: float) -> float:
	return -7.6 + 0.7 * sin(z * 0.11) * (1.0 - smoothstep(48.0, 61.0, z)) - 0.4 * smoothstep(48.0, 61.0, z)


## The ground height under the path (the corridor is level across, Ep2LakeLandform._natural_height).
static func ground_y(z: float) -> float:
	return Ep2LakeLandform.path_height(z)


static func build(parent: Node3D) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: Array = [-HALF - VERGE, -HALF, -HALF * 0.35, HALF * 0.35, HALF, HALF + VERGE]
	var alpha: Array = [0.0, 0.9, 1.0, 1.0, 0.9, 0.0]
	var shade: Array = [1.0, 1.0, 0.82, 0.82, 1.0, 1.0]          # the tamped centre is darker
	var rows: Array = []
	var z: float = Z_FROM
	while z <= Z_TO + 0.01:
		var dx: float = center_x(z + 0.5) - center_x(z - 0.5)
		var side := Vector2(1.0, -dx).normalized()                 # across the path, in x / z
		var row: Array = []
		for c in cols.size():
			var off: float = float(cols[c])
			var vz: float = z + side.y * off
			row.append(Vector3(center_x(z) + side.x * off, ground_y(vz) + LIFT, vz))     # the ground's height where the vertex is
		rows.append(row)
		z += 1.0
	for r in rows.size() - 1:
		for c in cols.size() - 1:
			var quad: Array = [[r, c], [r, c + 1], [r + 1, c + 1], [r + 1, c]]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				for k in tri:
					var rc: Array = quad[k]
					var v: Vector3 = rows[rc[0]][rc[1]]
					var s: float = float(shade[rc[1]])
					st.set_color(Color(s, s, s, float(alpha[rc[1]])))
					st.set_uv(Vector2(v.x * 0.21 + v.z * 0.07, v.z * 0.21 - v.x * 0.07))   # a turned, larger tiling: no visible grid
					st.set_normal(Vector3.UP)
					st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.name = "ShoreTrail"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(EARTH) if ResourceLoader.exists(EARTH) else null
	m.albedo_color = Color(0.86, 0.68, 0.48)                     # trodden earth: warm, a step lighter than the grass so it reads in shade
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.95
	m.render_priority = 1
	mi.material_override = m
	parent.add_child(mi)
	_stones(parent)
	return mi


## A scatter of small stones along the verges (one MultiMesh): the edges of a path people walk.
static func _stones(parent: Node3D) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var sm := SphereMesh.new()
	sm.radius = 0.09
	sm.height = 0.1
	sm.radial_segments = 6
	sm.rings = 3
	mm.mesh = sm
	var rng := RandomNumberGenerator.new()
	rng.seed = 6131
	var xfs: Array = []
	var z: float = Z_FROM + 1.0
	while z < Z_TO - 1.0:
		for side in [-1.0, 1.0]:
			if rng.randf() < 0.55:
				var s: float = rng.randf_range(0.6, 1.5)
				var p := Vector3(center_x(z) + side * (HALF + rng.randf_range(0.05, 0.4)), ground_y(z) + 0.02, z + rng.randf_range(-0.4, 0.4))
				xfs.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s * 0.7, s * 1.2)), p))
		z += 1.5
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "ShoreTrailStones"
	mmi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.52, 0.47)
	m.roughness = 0.9
	mmi.material_override = m
	parent.add_child(mmi)
