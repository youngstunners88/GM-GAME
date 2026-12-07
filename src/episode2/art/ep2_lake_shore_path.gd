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
const AHEAD_TO := 188.0               # F8: seen on past the top along the ridge's own course, to the lake's far hills (RiverCover LAKE_CLIP_Z)
const HALF := 1.6                     # half width of the worn road at the trail head (was 0.95: a footpath that vanished at 30 m)
const HALF_TOP := 2.6                 # ...widening up the climb to the ridge trail's own width, so the seam is the same road
const VERGE := 0.6
const LIFT := 0.025
const LIFT_AHEAD := 0.07              # the part only ever seen from the top: a little proud, over the hills' 2 m grid
const EARTH := "res://src/episode2/assets/woods/tex_woods_floor.jpg"   # the lake's own forest-floor earth (main pack)
const ROAD_SET := "trail_packed"      # the ridge's packed-gravel road (streamed pbr set): one road material for both rooms
const ROAD_TILE := 3.2
## Across the road, from the far verge to the near one: [offset as a fraction of the half width (verges in metres past it), alpha,
## shade]. Two cart ruts a little darker either side of a trampled centre; the verges fade into the grass.
const COLS: Array = [[-1.0, -1.0, 0.0, 1.0], [-1.0, 0.0, 0.95, 1.0], [-0.62, 0.0, 1.0, 1.0], [-0.42, 0.0, 1.0, 0.72], [-0.22, 0.0, 1.0, 1.0],
	[0.0, 0.0, 1.0, 0.9], [0.22, 0.0, 1.0, 1.0], [0.42, 0.0, 1.0, 0.72], [0.62, 0.0, 1.0, 1.0], [1.0, 0.0, 0.95, 1.0], [1.0, 1.0, 0.0, 1.0]]


## The worn road's half width at z (lake axes).
static func half_at(z: float) -> float:
	return lerpf(HALF, HALF_TOP, smoothstep(44.0, 62.0, z))


## The path's centre line x at z: down the middle of the walkable corridor, with a gentle meander, ending on the overlook (x -8); past
## the top (seen, not walked here) it follows the ridge path as the river room lays it (RiverCoverChamber.RIDGE_POINTS - LAKE_OFFSET).
static func center_x(z: float) -> float:
	var walked: float = -7.6 + 0.7 * sin(z * 0.11) * (1.0 - smoothstep(48.0, 61.0, z)) - 0.4 * smoothstep(48.0, 61.0, z)
	if z <= Z_TO:
		return walked
	return lerpf(walked, ridge_x(z), smoothstep(Z_TO, Z_TO + 12.0, z))


## The ridge path's x at lake z, from the river room's own points.
static func ridge_x(z: float) -> float:
	var pts: Array = RiverCoverChamber.RIDGE_POINTS
	var off: Vector3 = RiverCoverChamber.LAKE_OFFSET
	for i in pts.size() - 1:
		var a: Vector3 = (pts[i] as Vector3) - off
		var b: Vector3 = (pts[i + 1] as Vector3) - off
		if z >= a.z and z <= b.z:
			return lerpf(a.x, b.x, (z - a.z) / maxf(b.z - a.z, 0.01))
	return ((pts[0] as Vector3) - off).x if z < ((pts[0] as Vector3) - off).z else ((pts[-1] as Vector3) - off).x


## The ground height under the path (the corridor is level across, Ep2LakeLandform._natural_height).
static func ground_y(z: float) -> float:
	return Ep2LakeLandform.path_height(z)


## THE road material (F8: "the same material at the lake-to-ridge seam, with no visible break"): the ridge's packed gravel when the
## streamed pbr sets are mounted, else the lake's earth - the river room's trail calls this too. Object-space triplanar; `local_to_ridge`
## is what to add to this mesh's local coordinates to get the ridge room's, so the gravel's grain is continuous across the swap.
## Vertex colour: the ruts' shade and (soft) the verges' alpha.
static func road_material(local_to_ridge: Vector3, soft: bool) -> StandardMaterial3D:
	var m: StandardMaterial3D = Ep2Pbr.natural(ROAD_SET, ROAD_TILE, 0.78)
	if m != null:
		m = m.duplicate()
		m.metallic_specular = 0.08
	else:
		m = StandardMaterial3D.new()
		m.albedo_texture = load(EARTH) if ResourceLoader.exists(EARTH) else null
		m.albedo_color = Color(0.86, 0.68, 0.48)                 # trodden earth: warm, a step lighter than the grass so it reads in shade
		m.roughness = 0.95
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE / ROAD_TILE
	m.uv1_world_triplanar = false
	m.uv1_offset = local_to_ridge * m.uv1_scale
	m.set_meta("ep2_road", true)                                  # the road gate finds the road by this, whichever texture it wears
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if soft:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.render_priority = 1
	return m


## The walked road (Logan's mark to the overlook top) and, as its own node, the same road seen on past the top ("ShoreTrailAhead":
## the river room hides it when the lake moves in behind the ridge, whose own road takes over there).
static func build(parent: Node3D) -> MeshInstance3D:
	var mi := _ribbon(parent, "ShoreTrail", Z_FROM, Z_TO, false)
	_ribbon(parent, "ShoreTrailAhead", Z_TO - 1.0, AHEAD_TO, true)
	_stones(parent)
	return mi


static func _ribbon(parent: Node3D, label: String, z0: float, z1: float, ahead: bool) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	var z: float = z0
	while z <= z1 + 0.01:
		var dx: float = center_x(z + 0.5) - center_x(z - 0.5)
		var side := Vector2(1.0, -dx).normalized()                 # across the path, in x / z
		var h: float = half_at(z) if not ahead else lerpf(HALF_TOP, 3.0, smoothstep(Z_TO, Z_TO + 30.0, z))
		var row: Array = []
		for col in COLS:
			var off: float = float(col[0]) * h + float(col[1]) * VERGE
			var vx: float = center_x(z) + side.x * off
			var vz: float = z + side.y * off
			# on whatever is drawn there: the terrain's 2 m triangles rise a few cm over the corridor's level in places (z 32-34) and
			# poked grass up through the road
			var drawn: float = Ep2LakeLandform.drawn_height(vx, vz)
			var gy: float = maxf(ground_y(vz), drawn) + LIFT if (not ahead or vz <= Z_TO) else drawn + LIFT_AHEAD
			row.append(Vector3(vx, gy, vz))
		rows.append(row)
		z += 1.0
	for r in rows.size() - 1:
		for c in COLS.size() - 1:
			var quad: Array = [[r, c], [r, c + 1], [r + 1, c + 1], [r + 1, c]]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				for k in tri:
					var rc: Array = quad[k]
					var v: Vector3 = rows[rc[0]][rc[1]]
					var shade: float = float(COLS[rc[1]][3])
					st.set_color(Color(shade, shade, shade, float(COLS[rc[1]][2])))
					st.set_normal(Vector3.UP)
					st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = road_material(RiverCoverChamber.LAKE_OFFSET, true)
	parent.add_child(mi)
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
				var p := Vector3(center_x(z) + side * (half_at(z) + VERGE * 0.6 + rng.randf_range(0.0, 0.4)), ground_y(z) + 0.02, z + rng.randf_range(-0.4, 0.4))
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
