extends Node
## FIX THE SHIT F9 (founder 2026-12-06, image6): the road to the auction grounds.
##   "the trees ... half appear"            -> the landmark oaks are one tree at every distance (no 60 m swap to flat cards, no fade the
##                                             web renderer cannot do) and their leaf cards keep their alpha down the mip chain.
##   "going through mountains to get there" -> the mountain was the copy of Logan's Lake's own terrain (ActualLogansLake/ShoreAndMountain)
##                                             the trail and the road carry: misplaced in the open desert - its heightfield stopped in
##                                             22-46 m cut walls beside the grounds, and the trail's last 90 m ran through its flank,
##                                             up to 0.77 m under it. The hills now have a foot down to the desert and the trail its cut.
##   "the road ... is a complete fuck up"   -> one road (the branch's own dirt track to the gate, not a gravel plank over it), the trail's
##                                             light carried across the fork, the signpost off the road, the wagon solid, the dust soft.
## Headless: tests placement functions and plain meshes, never MultiMesh instance transforms (the dummy renderer has none).
##   godot --headless --path . res://tests/ep2_auction_road_f9_test.tscn      ->  EP2_AUCTION_ROAD_F9: N checks, 0 FAIL
const ROAD := preload("res://src/episode2/chamber/auction_road.tscn")
const FAKE_TRAIL := preload("res://tests/ep2_f9_fake_trail.gd")
const OAK := "res://src/episode2/extras/auction/oak/auction_oak.gd"
var checks: int = 0
var failures: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	print("EP2_AUCTION_ROAD_F9 gate")
	_mountain()
	_foot()
	_oaks()
	_signpost()
	await _road()
	print("EP2_AUCTION_ROAD_F9: %d checks, %d FAIL" % [checks, failures])
	if failures == 0:
		print("ALL PASS")
	get_tree().quit(1 if failures > 0 else 0)


## A generated mesh (a tree's limbs and leaves) is judged by its own vertices, not its box: true when any lies over the strip at a
## rider's head or chest height. Primitive meshes keep their box.
func _verts_in_way(m: MeshInstance3D, road: AuctionRoadChamber) -> bool:
	if not (m.mesh is ArrayMesh):
		return true
	var right: Vector3 = road.get("_right")
	for si in m.mesh.get_surface_count():
		for v in (m.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			var w: Vector3 = m.global_transform * v
			if absf(w.dot(right)) <= AuctionRoadChamber.ROAD_HALF and w.y > 1.2 and w.y < AuctionRoadChamber.MOUNTED_EYE + 0.8:
				return true
	return false


# --- the mountain: the trail through the lake's ground -------------------------------------------------------------------

func _mountain() -> void:
	check("one place for the lake: Ep2LakeRoad.LAKE_SPAWN is Logan's Lake's SPAWN", Ep2LakeRoad.LAKE_SPAWN == LogansLakeChamber.SPAWN)
	var pts: PackedVector3Array = Ep2LakeRoad.smooth(Ep2LakeRoad.POINTS, 1.5)
	var mouth: Vector3 = Ep2LakeRoad.lake_xform() * LogansLakeChamber.SPAWN
	check("the lake's trail mouth stands on the trail's last point", mouth.distance_to(pts[pts.size() - 1]) < 0.01, str(mouth))
	# the trail's whole centre line, in the lake's frame: wherever it crosses the lake's terrain grid the ground is at or under the trail
	var inv: Transform3D = Ep2LakeRoad.lake_xform().affine_inverse()
	var worst: float = -INF
	var worst_at := Vector3.ZERO
	var on_grid: int = 0
	for i in range(1, pts.size()):
		var t: Vector3 = (pts[i] - pts[i - 1]).normalized()
		var side := Vector3(t.z, 0, -t.x)
		for off in [-4.0, 0.0, 4.0]:
			var q: Vector3 = inv * (pts[i] + side * off)
			if q.x < -130.0 or q.x > 170.0 or q.z < -100.0 or q.z > 210.0:
				continue
			on_grid += 1
			var h: float = Ep2LakeLandform.drawn_height(q.x, q.z) - q.y
			if h > worst:
				worst = h
				worst_at = q
	check("the trail never runs under the lake's ground (centre and 4 m either side, %d samples on the lake's grid): worst %.2f m at %s" % [
		on_grid, worst, worst_at], on_grid > 60 and worst <= 0.06)
	# the hills are still there beside the cut (the fix opened a trail, it did not flatten the lake's land)
	var hill: float = 0.0
	for z in range(-60, -20, 2):
		var cx: float = Ep2LakeLandform.trail_centre_x(float(z))
		hill = maxf(hill, Ep2LakeLandform.terrain_height(cx + 24.0, float(z)))
	check("the lake's hills still rise beside the trail's cut (%.2f m, 24 m east of it)" % hill, hill > 1.0)
	var north_same := true
	for x in range(-130, 171, 10):
		for z in range(-12, 211, 10):
			north_same = north_same and Ep2LakeLandform.trail_cut(float(x), float(z)) == 0.0
	check("north of the trail mouth the lake's ground is untouched (no cut)", north_same)


# --- the mountain: the hills' foot ---------------------------------------------------------------------------------------

func _foot() -> void:
	var holder := Node3D.new()
	add_child(holder)
	var land := Ep2LakeLandscape.new()
	land.build_ground(holder)
	var mi := holder.get_node_or_null("ShoreAndMountain") as MeshInstance3D
	check("the lake's ground is built", mi != null and mi.mesh != null)
	if mi == null or mi.mesh == null:
		return
	var arrays: Array = mi.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		idx.resize(verts.size())
		for i in verts.size(): idx[i] = i
	# west edge (22-46 m of hill at the grid edge): beside every sampled point a foot reaches the desert floor outside the grid
	var cliffs: Array = []
	for z in [-50.0, 0.0, 50.0, 100.0, 150.0, 200.0]:
		var h: float = Ep2LakeLandform.terrain_height(-130.0, z)
		var low: float = INF
		var reach: float = 0.0
		for v in verts:
			if v.x < -130.5 and absf(v.z - z) < 3.0:
				low = minf(low, v.y)
				reach = maxf(reach, -130.0 - v.x)
		if h > 0.4 and (low > 0.0 or reach < h * 1.5):
			cliffs.append("z %.0f: edge %.1f m, foot down to %.2f over %.0f m" % [z, h, low, reach])
	check("no cut wall on the lake's west edge: the hill falls to the desert floor (y <= 0) over at least 1.5 m per metre of height",
		cliffs.is_empty(), str(cliffs))
	var north_low: float = INF
	for v in verts:
		if v.z > 210.5:
			north_low = minf(north_low, v.y)
	check("and on its north edge (down to %.2f m)" % north_low, north_low <= 0.0)
	# the foot lies outside the grid, where the samplers above cannot see it: no foot triangle may rise over the trail (centre and 4 m
	# either side) or the road to the grounds (its whole strip), all in the lake's own frame
	var inv: Transform3D = Ep2LakeRoad.lake_xform().affine_inverse()
	var probes: Array = []                                   # [Vector2 in the lake frame, label]
	var tp: PackedVector3Array = Ep2LakeRoad.smooth(Ep2LakeRoad.POINTS, 1.5)
	for i in range(1, tp.size()):
		var t: Vector3 = (tp[i] - tp[i - 1]).normalized()
		for off in [-4.0, 0.0, 4.0]:
			var q: Vector3 = inv * (tp[i] + Vector3(t.z, 0, -t.x) * off)
			probes.append([Vector2(q.x, q.z), "trail"])
	var fwd := Vector3(sin(AuctionRoadChamber.ROAD_YAW), 0, cos(AuctionRoadChamber.ROAD_YAW))
	var rgt := Vector3(cos(AuctionRoadChamber.ROAD_YAW), 0, -sin(AuctionRoadChamber.ROAD_YAW))
	var rs: float = AuctionRoadChamber.START_S
	while rs <= AuctionRoadChamber.PORCH_S:
		for off in [-AuctionRoadChamber.ROAD_HALF, 0.0, AuctionRoadChamber.ROAD_HALF]:
			var q: Vector3 = inv * (fwd * rs + rgt * off + Ep2LakeRoad.fork_point())
			probes.append([Vector2(q.x, q.z), "road"])
		rs += 4.0
	var over: Array = []
	var foot_tris: int = 0
	for i in range(0, idx.size() - 2, 3):
		var a: Vector3 = verts[idx[i]]
		var b: Vector3 = verts[idx[i + 1]]
		var c: Vector3 = verts[idx[i + 2]]
		var inside_grid := func(v: Vector3) -> bool: return v.x > -130.01 and v.x < 170.01 and v.z > -100.01 and v.z < 210.01
		if inside_grid.call(a) and inside_grid.call(b) and inside_grid.call(c):
			continue
		foot_tris += 1
		var lo := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.z, minf(b.z, c.z)))
		var hi := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.z, maxf(b.z, c.z)))
		for pr in probes:
			var q: Vector2 = pr[0]
			if q.x < lo.x or q.x > hi.x or q.y < lo.y or q.y > hi.y:
				continue
			var bc: Vector3 = _bary(q, a, b, c)
			if bc.x < -0.001 or bc.y < -0.001 or bc.z < -0.001:
				continue
			var y: float = a.y * bc.x + b.y * bc.y + c.y * bc.z
			if y > 0.06:
				over.append("%s at %s: %.2f m" % [pr[1], q, y])
	check("the hills' foot (%d triangles) never rises over the trail or the road to the grounds" % foot_tris, foot_tris > 100 and over.is_empty(),
		str(over.slice(0, 6)))
	# no grid vertex moved: inside the grid the mesh is exactly the landform (the lake seen from inside is unchanged)
	var moved: int = 0
	var n: int = 0
	for v in verts:
		if v.x > -129.9 and v.x < 169.9 and v.z > -99.9 and v.z < 209.9:
			n += 1
			if n % 97 == 0 and absf(v.y - (Ep2LakeLandform.terrain_height(v.x, v.z) - 0.012)) > 0.001:
				moved += 1
	check("inside the grid the ground is the landform itself (%d sampled, %d off)" % [n / 97, moved], moved == 0 and n > 1000)
	holder.queue_free()


# --- the trees -----------------------------------------------------------------------------------------------------------

func _oaks() -> void:
	if not ResourceLoader.exists(OAK):
		check("the landmark oak script is in the pack", false)
		return
	var shader: Shader = load("res://src/episode2/art/lake_foliage.gdshader")
	check("the foliage shader's mip alpha keep defaults to 0 (the lake's trees unchanged)", shader.code.contains("uniform float mip_alpha_keep=0.0"))
	for row in Ep2AuctionHouse.OAKS:
		var o: Node3D = (load(OAK) as GDScript).new()
		add_child(o)
		o.call("build", int(row[1]), float(row[2]))
		var crown := o.get_node_or_null("OakCrown") as MeshInstance3D
		var wood := o.get_node_or_null("OakWood") as MeshInstance3D
		var far_parts: int = o.find_children("*Far", "", true, false).size()
		var ranged: bool = false
		for part in [crown, wood]:
			if part != null:
				ranged = ranged or part.visibility_range_end > 0.0 or part.visibility_range_begin > 0.0
		check("oak %d: one tree at every distance (no far stand-in, no draw range)" % int(row[1]), crown != null and wood != null and far_parts == 0
			and not ranged, "far parts %d" % far_parts)
		var keep: Variant = (crown.material_override as ShaderMaterial).get_shader_parameter("mip_alpha_keep") if crown != null \
			and crown.material_override is ShaderMaterial else null
		check("oak %d: its leaves keep their alpha with distance (mip_alpha_keep %s)" % [int(row[1]), str(keep)], keep != null and float(keep) >= 0.3)
		check("oak %d: within budget (%d triangles)" % [int(row[1]), int(o.get("triangles"))], int(o.get("triangles")) <= 6000)
		o.queue_free()


# --- the signpost --------------------------------------------------------------------------------------------------------

func _signpost() -> void:
	var foot: Vector3 = Ep2LakeRoad.sign_foot()
	var d := Vector3(sin(Ep2LakeRoad.FORK_YAW), 0, cos(Ep2LakeRoad.FORK_YAW))
	var across := Vector3(d.z, 0, -d.x)
	var a: Vector3 = foot - across * Ep2LakeRoad.SIGN_W * 0.5
	var b: Vector3 = foot + across * Ep2LakeRoad.SIGN_W * 0.5
	var road_gap: float = minf(Ep2LakeRoad.branch_dist(a), Ep2LakeRoad.branch_dist(b))
	var trail_gap: float = minf(Ep2LakeRoad.trail_dist(a), Ep2LakeRoad.trail_dist(b))
	check("the fork's signpost board stands off the road (%.2f m from the branch's centre, %.2f m from the trail's)" % [road_gap, trail_gap],
		road_gap >= AuctionRoadChamber.ROAD_HALF + 0.4 and trail_gap >= 3.5)


# --- the road room -------------------------------------------------------------------------------------------------------

func _road() -> void:
	var road: AuctionRoadChamber = ROAD.instantiate() as AuctionRoadChamber
	add_child(road)
	road.set_physics_process(false)
	road.setup(0, [], 0)
	road.set_process(false)
	await get_tree().process_frame
	var strip := road.get("_visuals").get_node_or_null("AuctionRoad") as MeshInstance3D
	var shader_ok: bool = strip != null and strip.material_override is ShaderMaterial \
		and (strip.material_override as ShaderMaterial).shader.resource_path.ends_with("lake_road.gdshader")
	var span_ok: bool = false
	if strip != null:
		var box: AABB = strip.global_transform * strip.mesh.get_aabb()
		var lo: float = INF
		var hi: float = -INF
		for i in 8:
			var s: float = road.road_s(box.get_endpoint(i))
			lo = minf(lo, s)
			hi = maxf(hi, s)
		span_ok = lo <= AuctionRoadChamber.START_S and hi >= AuctionRoadChamber.ARRIVE_S
	check("one road: the branch's own dirt track (lake_road.gdshader), unbroken from the fork to the gate", shader_ok and span_ok)
	var tint: Variant = (strip.material_override as ShaderMaterial).get_shader_parameter("dust_tint") if shader_ok else null
	var lum := func(v: Vector3) -> float: return v.x * 0.299 + v.y * 0.587 + v.z * 0.114
	var desert: float = lum.call(Vector3(0.80, 0.59, 0.36))
	check("the road reads against the desert: packed earth at least 15% darker than the desert's dust, with ruts", tint is Vector3
		and lum.call(tint) <= desert * 0.85 and float((strip.material_override as ShaderMaterial).get_shader_parameter("rut_dark")) >= 0.15,
		"tint %s" % str(tint))
	# the trail's drawn branch goes when the road room adopts the trail, and comes back with it
	var trail: Node3D = FAKE_TRAIL.new()
	add_child(trail)
	trail.call("build")
	var fork_node := trail.get("_visuals").find_child("AuctionFork", true, false) as Node3D
	road.adopt_trail(trail)
	check("adopted at the fork, the trail's drawn branch is put away (no second road under this one)", fork_node != null and not fork_node.visible)
	# the light: the hand-over frame is the trail's own, and it walks to the dusk at the gate
	var env: Environment = road.get("_env")
	var t_env: Environment = (trail.get("_env_node") as WorldEnvironment).environment
	var t_sky := t_env.sky.sky_material as ProceduralSkyMaterial
	var r_sky := env.sky.sky_material as ProceduralSkyMaterial
	var sun: DirectionalLight3D = road.get("_sun")
	var t_sun: DirectionalLight3D = trail.get("_sun")
	var same: bool = r_sky.sky_top_color.is_equal_approx(t_sky.sky_top_color) and r_sky.sky_horizon_color.is_equal_approx(t_sky.sky_horizon_color) \
		and is_equal_approx(env.tonemap_white, t_env.tonemap_white) and is_equal_approx(sun.light_energy, t_sun.light_energy) \
		and sun.global_transform.basis.z.dot(t_sun.global_transform.basis.z) > 0.999
	check("at the fork the road's light IS the trail's (sky, grade, sun energy and direction)", same,
		"sky %s/%s white %.2f/%.2f sun %.2f/%.2f" % [r_sky.sky_top_color, t_sky.sky_top_color, env.tonemap_white, t_env.tonemap_white, sun.light_energy, t_sun.light_energy])
	road.set("_light_s", -999.0)
	road.call("_tick_light", AuctionRoadChamber.ARRIVE_S)
	var dusk: bool = r_sky.sky_top_color.is_equal_approx(AuctionRoadChamber.DUSK_SKY_TOP) and is_equal_approx(env.tonemap_white, 1.0) \
		and not env.glow_enabled and is_equal_approx(sun.light_energy, 0.62) and is_equal_approx(env.adjustment_contrast, 1.0)
	check("at the gate it is the hall's own dusk again (the grade the hall was signed off under)", dusk,
		"white %.2f glow %s contrast %.2f" % [env.tonemap_white, env.glow_enabled, env.adjustment_contrast])
	road.return_lake()
	check("handed back, the trail draws its branch again", fork_node != null and fork_node.visible)
	# the cart is a solid thing once it has driven off the road and parked (M6: its footprint follows its own pose)
	road.set("_claim_done", true)
	road.set("_cart_path", road.cart_path_length())
	road.set("cart_move", AuctionRoadChamber.CartMove.PARKED)
	road.call("_place_cart")
	var park: Array = road.cart_pose(road.cart_path_length())
	var mid: Vector3 = (park[0] as Vector3) + (park[1] as Vector3) * AuctionRoadChamber.CART_MID_Z
	road.set("_player_pos", mid - (park[1] as Vector3) * 6.0)
	var into: Vector3 = road.call("_collide", mid + Vector3(0.0, 0.0, 0.0) + (park[1] as Vector3) * 0.3)
	var rel: Vector3 = into - mid
	var side := Vector3((park[1] as Vector3).z, 0.0, -(park[1] as Vector3).x)
	var in_a: float = absf(rel.dot(park[1] as Vector3))
	var in_b: float = absf(rel.dot(side))
	check("parked off the road, the claim cart is solid: the horse goes round it, not through",
		in_a >= AuctionRoadChamber.CART_HALF.x + AuctionRoadChamber.CART_HORSE_PAD - 0.01
		or in_b >= AuctionRoadChamber.CART_HALF.y + AuctionRoadChamber.CART_HORSE_PAD - 0.01, "along %.2f across %.2f" % [in_a, in_b])
	var free: Vector3 = road.call("_collide", road.at(AuctionRoadChamber.CLAIM_S, 0.0))
	check("and the road itself is open past it", free.distance_to(road.at(AuctionRoadChamber.CLAIM_S, 0.0)) < 0.01)
	# the dust gust is soft puffs, not bare squares
	var dust := road.get("_dust") as CPUParticles3D
	var puff: bool = dust != null and dust.mesh is QuadMesh and (dust.mesh as QuadMesh).material is StandardMaterial3D \
		and ((dust.mesh as QuadMesh).material as StandardMaterial3D).albedo_texture != null and dust.color_ramp != null
	check("the spook's dust gust is soft round puffs that thin out (not flat pale squares)", puff)
	# nothing a rider hits stands on the road (plain meshes in this room and the trail's survey: head and chest height over the strip)
	var hits: Array = []
	var survey := Node3D.new()
	survey.transform = AuctionRoadChamber.trail_xform()
	road.get("_visuals").add_child(survey)
	Ep2LakeRoad.build(survey)
	for mi in road.get("_visuals").find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree() or _skip(m, road):
			continue
		var box: AABB = m.global_transform * m.mesh.get_aabb()
		var s0: float = INF
		var s1: float = -INF
		var d0: float = INF
		var d1: float = -INF
		for i in 8:
			var c: Vector3 = box.get_endpoint(i)
			var s: float = road.road_s(c)
			var dd: float = c.dot(road.get("_right"))
			s0 = minf(s0, s); s1 = maxf(s1, s); d0 = minf(d0, dd); d1 = maxf(d1, dd)
		if s1 < AuctionRoadChamber.START_S or s0 > AuctionRoadChamber.ARRIVE_S - 2.0:
			continue
		if d1 < -AuctionRoadChamber.ROAD_HALF or d0 > AuctionRoadChamber.ROAD_HALF:
			continue
		if box.end.y > 1.2 and box.position.y < AuctionRoadChamber.MOUNTED_EYE + 0.8 and box.size.x < 60.0 and _verts_in_way(m, road):
			hits.append("%s s %.0f..%.0f d %.1f..%.1f y %.1f..%.1f" % [road.get_path_to(m), s0, s1, d0, d1, box.position.y, box.end.y])
	check("nothing at a rider's head or chest height stands on the road from the fork to the gate", hits.is_empty(), str(hits))
	road.queue_free()
	trail.queue_free()


## What may stand on the road by design: the claim checkpoint (the wagon across it until the papers, the clerk and the officer beside it),
## the rider and his horse, and the ground itself.
func _skip(m: Node, road: Node) -> bool:
	var path := str(road.get_path_to(m))
	for allowed in ["ClaimWagon", "ClaimClerk", "CertificateOfficer", "Horse", "Player", "Viewmodel", "AuctionRoad", "Desert", "LakeBehind", "Ground",
		"LakeTrail", "AuctionFork", "TownReturnRoad", "AuctionHouse", "Gate"]:
		if path.contains(allowed):
			return true
	return false


func _bary(p: Vector2, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var v0 := Vector2(b.x - a.x, b.z - a.z)
	var v1 := Vector2(c.x - a.x, c.z - a.z)
	var v2 := Vector2(p.x - a.x, p.y - a.z)
	var den: float = v0.x * v1.y - v1.x * v0.y
	if absf(den) < 1e-9:
		return Vector3(-1, -1, -1)
	var v: float = (v2.x * v1.y - v1.x * v2.y) / den
	var w: float = (v0.x * v2.y - v2.x * v0.y) / den
	return Vector3(1.0 - v - w, v, w)
