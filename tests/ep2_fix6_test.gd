extends Node
## FIX THE SHIT 6 (founder doc 2026-12-17, "CUNT!!!"). One gate, one section per item; each section fails on the build he played.
##  L5  "The lake and the grass at Logan's lake is back to the sand!!!": K8 (7051544f) lends the trail's visuals to the lake room, and
##      the trail floor's shaders tested "where is the lake" in WORLD space, which there is the lake's frame. The lake came out hundreds
##      of metres off, so the desert floor neither stepped out of the lake's rect nor greened near it. Mutation: put `world` back in
##      trail_sand.gdshader / trail_ecotone.gdshader, or drop set_standing_at_lake from adopt_trail -> the L5 checks fail.
##  L7  "I told you to move this": the CLAIM OFFICE board stood on two posts at the wagon's origin, which is the shafts in front of the
##      diagonal Tripo cart: in the road. Now nailed to the cart body's side panels. Checked against the cart MESH's own vertices.
##  L9  "Why's he standing in the floor": the road's _person set `position` only, so the door guard's floor stayed the road's 0 and his
##      sole-grounding sank his boots 12 cm under the porch boards. His soles must sit on the boards (0.12) within 3 cm, like the doorman.
##  L6  "Fort Knox is leaning over the edge of its foundation": the plateau was centred 21.5 m off the fort's footprint. Every corner
##      of every fort mesh, measured, must stand >= 2 m inside the plateau's top polygon, at its height.
## Run: godot --headless res://tests/ep2_fix6_test.tscn   (optional: -- only=L5)

const TRAIL := preload("res://src/episode2/chamber/lake_trail.tscn")
const LAKE := preload("res://src/episode2/chamber/logans_lake.tscn")
const ROAD := preload("res://src/episode2/chamber/auction_road.tscn")
var _failures: int = 0
var _checks: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		_failures += 1


func _only() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			return a.substr(5)
	return ""


func _ready() -> void:
	print("== FIX THE SHIT 6 ==")
	var only: String = _only()
	if only == "" or only == "L5":
		await _test_l5_lake_grass()
	if only == "" or only == "L9":
		await _test_l9_guard_on_porch()
	if only == "" or only == "L6":
		_test_l6_fort_on_plateau()
	if only == "" or only == "L7":
		await _test_l7_claim_board()
	if only == "" or only == "L8":
		_test_l8_oak_apples()
	print("EP2_FIX6: %d checks, %d failed" % [_checks, _failures])
	if _failures == 0:
		print("ALL PASS")
	get_tree().quit(1 if _failures > 0 else 0)


# --- L5 ---------------------------------------------------------------------------------------------------------------

## What the shader computes for a WORLD point on this floor: the lake-local point it tests, exactly as the vertex/fragment do.
func _shader_lake_point(floor_node: MeshInstance3D, world: Vector3) -> Vector3:
	var mat: ShaderMaterial = floor_node.material_override as ShaderMaterial
	var vertex: Vector3 = floor_node.global_transform.affine_inverse() * world
	var to_trail: Transform3D = _xform(mat.get_shader_parameter("node_to_trail"))
	var inv: Transform3D = _xform(mat.get_shader_parameter("lake_inverse"))
	return inv * (to_trail * vertex)


func _xform(v: Variant) -> Transform3D:
	if v is Transform3D:
		return v
	if v is Projection:
		var p: Projection = v
		return Transform3D(Basis(Vector3(p.x.x, p.x.y, p.x.z), Vector3(p.y.x, p.y.y, p.y.z), Vector3(p.z.x, p.z.y, p.z.z)), Vector3(p.w.x, p.w.y, p.w.z))
	return Transform3D.IDENTITY


func _in_lake_rect(p: Vector3) -> bool:
	return p.x >= -130.0 and p.x <= 170.0 and p.z >= -100.0 and p.z <= 210.0


func _test_l5_lake_grass() -> void:
	print("-- L5 the lake's grass, with the trail standing behind him (K8)")
	var trail: LakeTrailChamber = TRAIL.instantiate() as LakeTrailChamber
	add_child(trail)
	trail.set_physics_process(false)
	trail.setup(0, [], 0)
	var lake: LogansLakeChamber = LAKE.instantiate() as LogansLakeChamber
	add_child(lake)
	lake.set_physics_process(false)
	lake.setup(0, [], 0)
	await get_tree().process_frame
	lake.adopt_trail(trail)
	_check("the trail stands behind him at the lake (K8 kept)", lake.has_trail_behind())
	var floor_node: MeshInstance3D = lake.find_child("TrailDesertFloor", true, false) as MeshInstance3D
	var field: MeshInstance3D = lake.find_child("GradualGrassApproach", true, false) as MeshInstance3D
	_check("its desert floor came with it", floor_node != null and field != null)
	if floor_node == null or field == null:
		trail.free(); lake.free()
		return
	var lake_frame: Transform3D = (lake.get("_visuals") as Node3D).global_transform
	# The jetty approach / Logan's landing (lake-local, the landform's centre) and a grass point by the water.
	for sample in [Vector3(51.0, 0.0, 20.0), Vector3(-90.0, 0.0, 150.0), Vector3(140.0, 0.0, -60.0)]:
		var world: Vector3 = lake_frame * (sample as Vector3)
		var p: Vector3 = _shader_lake_point(floor_node, world)
		_check("the floor finds the lake where it is at %s" % str(sample), p.distance_to(sample) < 0.5, "shader thinks %s" % str(p))
		_check("...so it steps out of the lake's ground there (sand never over its grass)", _in_lake_rect(p) and (floor_node.material_override as ShaderMaterial).get_shader_parameter("lake_visible") == true)
		var pe: Vector3 = _shader_lake_point(field, world)
		_check("...and the grass approach ribbon too", _in_lake_rect(pe) and (field.material_override as ShaderMaterial).get_shader_parameter("lake_visible") == true, str(pe))
	# Just outside the lake's own ground the floor is the green ring, not desert (shader: green = 1 within reach-220 of the centre).
	var outside: Vector3 = lake_frame * Vector3(51.0, 0.0, 300.0)
	var po: Vector3 = _shader_lake_point(floor_node, outside)
	var fm: ShaderMaterial = floor_node.material_override as ShaderMaterial
	var from_lake := Vector2(po.x - 51.0, po.z - 20.0)                 # trail_sand.gdshader's green, verbatim
	var toward: float = (from_lake + Vector2(0.0001, 0.0001)).normalized().dot(fm.get_shader_parameter("approach_dir"))
	var reach: float = lerpf(1100.0, 340.0, smoothstep(0.25, 0.8, toward))
	var green: float = 1.0 - smoothstep(reach - 220.0, reach, from_lake.length())
	_check("just past the lake's ground the trail floor is grass, not sand", green > 0.9 and fm.get_shader_parameter("has_forest") == true, "green %.2f at %s" % [green, str(po)])
	var before: bool = (floor_node.material_override as ShaderMaterial).get_shader_parameter("lake_visible") == true
	lake.return_trail()
	_check("the trail goes home whole", not lake.has_trail_behind() and floor_node.get_parent() != null and trail.is_ancestor_of(floor_node))
	var on_trail: Vector3 = _shader_lake_point(floor_node, trail.lake_transform() * Vector3(51.0, 0.0, 20.0))
	_check("back on the trail its lake test is unchanged (the lake still where the trail draws it)", on_trail.distance_to(Vector3(51.0, 0.0, 20.0)) < 0.5, str(on_trail))
	_check("...and the lake rect is restored to what the trail had", before == true)
	trail.free()
	lake.free()


# --- L7 ---------------------------------------------------------------------------------------------------------------

func _test_l7_claim_board() -> void:
	print("-- L7 the CLAIM OFFICE board on the cart's body, not in the road")
	var road: AuctionRoadChamber = ROAD.instantiate() as AuctionRoadChamber
	add_child(road)
	road.set_physics_process(false)
	road.setup(0, [], 0)
	await get_tree().process_frame
	var wagon: Node3D = road.get("_wagon")
	var model: Node3D = null
	var cart: MeshInstance3D = null
	for mi in wagon.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).mesh is ArrayMesh and not str(wagon.get_path_to(mi)).contains("ClaimBoard"):
			cart = mi
	for ch in wagon.get_children():
		if ch is Node3D and cart != null and (ch == cart or (ch as Node3D).is_ancestor_of(cart)):
			model = ch
	_check("the wagon has its cart model", model != null and cart != null)
	if model == null or cart == null:
		road.free()
		return
	var boards: Array = wagon.find_children("ClaimBoard_*", "Node3D", false, false)
	_check("one CLAIM OFFICE board per side of the cart", boards.size() == 2, str(boards.size()))
	var verts: PackedVector3Array = PackedVector3Array()
	var am: ArrayMesh = cart.mesh as ArrayMesh
	for si in am.get_surface_count():
		verts.append_array(am.surface_get_arrays(si)[Mesh.ARRAY_VERTEX])
	var to_mesh: Transform3D = cart.global_transform.affine_inverse()
	var mesh_scale: float = cart.global_transform.basis.get_scale().x
	var no_posts: bool = wagon.find_children("Post", "MeshInstance3D", true, false).is_empty()
	_check("no posts stand the board in the road", no_posts)
	for b in boards:
		var board: Node3D = b
		var centre_m: Vector3 = to_mesh * board.global_position
		var along: float = Vector2(centre_m.x, centre_m.z).dot(Vector2(AuctionRoadChamber.CLAIM_AXIS.x, AuctionRoadChamber.CLAIM_AXIS.z))
		_check("%s sits along the cart BODY (not the shafts / donkey end)" % board.name, along > -0.5 and along < -0.05, "s %.2f" % along)
		_check("...between the wheel tops and the rail", centre_m.y > 0.24 and centre_m.y < 0.37, "h %.2f" % centre_m.y)
		var nearest: float = INF
		for v in verts:
			nearest = minf(nearest, v.distance_to(centre_m))
		_check("...against the cart's own planks (nearest vertex < 12 cm)", nearest * mesh_scale < 0.12, "%.2f m" % (nearest * mesh_scale))
		var face_out: Vector3 = board.global_basis.z
		var across_m: Vector3 = Vector3(centre_m.x, 0.0, centre_m.z) - AuctionRoadChamber.CLAIM_AXIS * along      # from the cart's centre line
		var to_board: Vector3 = (cart.global_basis * across_m).normalized()
		_check("...its painted face looks out from the cart, readable", face_out.normalized().dot(to_board) > 0.9, "%.2f (face %s, out %s)" % [face_out.normalized().dot(to_board), str(face_out.normalized()), str(to_board)])
		_check("...upright", absf(board.global_basis.y.normalized().dot(Vector3.UP)) > 0.95)
	road.free()


# --- L6 ---------------------------------------------------------------------------------------------------------------

func _test_l6_fort_on_plateau() -> void:
	print("-- L6 Fort Knox wholly on its plateau")
	var root := Node3D.new()
	add_child(root)
	Ep2GoldTown.build(root, false)
	var plateau: MeshInstance3D = root.find_child("FortPlateau", true, false) as MeshInstance3D
	var fort: Node3D = root.find_child("FortKnox", true, false) as Node3D
	_check("the town builds the fort and its plateau", plateau != null and fort != null)
	if plateau == null or fort == null:
		root.free()
		return
	var cm: CylinderMesh = plateau.mesh as CylinderMesh
	var inner: float = cm.top_radius * cos(PI / float(cm.radial_segments))     # the 14-gon's narrowest radius
	var top_y: float = plateau.global_position.y + cm.height * 0.5
	var c := Vector2(plateau.global_position.x, plateau.global_position.z)
	var worst: float = INF
	var worst_at: Vector3 = Vector3.ZERO
	var lowest: float = INF
	for mi in fort.find_children("*", "MeshInstance3D", true, false):
		var g: MeshInstance3D = mi
		var box: AABB = g.get_aabb()
		for k in 8:
			var p: Vector3 = g.global_transform * box.get_endpoint(k)
			var room: float = inner - Vector2(p.x, p.z).distance_to(c)
			if room < worst:
				worst = room
				worst_at = p
			lowest = minf(lowest, p.y)
	_check("every wall and tower corner stands >= 2 m inside the plateau's top edge", worst >= 2.0, "worst %.1f m at %s" % [worst, str(worst_at)])
	_check("...and the fort stands ON the top (its base at the top's height, not floating or sunk)", absf(lowest - top_y) < 0.5, "base %.2f top %.2f" % [lowest, top_y])
	root.free()


# --- L9 ---------------------------------------------------------------------------------------------------------------

func _test_l9_guard_on_porch() -> void:
	print("-- L9 the door guard's boots on the porch boards")
	var road: AuctionRoadChamber = ROAD.instantiate() as AuctionRoadChamber
	add_child(road)
	road.set_physics_process(false)
	road.setup(0, [], 0)
	await get_tree().process_frame
	if road.guards.is_empty():
		road._build_people()
	var guard: Ep2TownFolk = null
	for g in road.guards:
		if (g as Node).name == str(AuctionRoadChamber.DOOR_GUARD[0]):
			guard = g
	_check("the gold-Tommy door guard is built", guard != null)
	if guard == null:
		road.free()
		return
	for i in 90:                                   # 1.5 s: the sole fix settles at its snap rate
		await get_tree().process_frame
	var deck: float = road.from_house(AuctionRoadChamber.DOOR_GUARD[2]).y
	_check("he is given the porch boards' height (the hall's floor, 0.12)", absf(deck - 0.12) < 0.001, "%.3f" % deck)
	var rel: float = guard._sole_height()
	_check("his rig has feet to measure", not is_nan(rel))
	if not is_nan(rel):
		var sole: float = guard.global_position.y + rel
		var surface: float = road.get("_visuals").global_position.y + deck
		_check("his soles are on the boards (within 3 cm), not in them", absf(sole - surface) < 0.03, "sole %.3f boards %.3f" % [sole, surface])
	road.free()


## L8 "fix the trees and place apples in them": the leaf card has no hard edge left (its border alpha is 0, so a crown is never a
## cut-out with chopped straight sides), and each landmark oak carries red apples hanging on stems from its own twig tips, plus windfalls.
func _test_l8_oak_apples() -> void:
	var tex: Texture2D = load("res://src/episode2/extras/auction/oak/oak_leaves.png")
	var img: Image = tex.get_image()
	if img.is_compressed():
		img.decompress()
	var w: int = img.get_width()
	var h: int = img.get_height()
	var edge_max: float = 0.0
	for i in w:
		for y in [0, 1, h - 2, h - 1]:
			edge_max = maxf(edge_max, img.get_pixel(i, y).a)
	for j in h:
		for x in [0, 1, w - 2, w - 1]:
			edge_max = maxf(edge_max, img.get_pixel(x, j).a)
	_check("L8 leaf card: no hard edge (border alpha max %.3f <= 0.03)" % edge_max, edge_max <= 0.03)
	for row in [[1129, 1.0], [2611, 0.9]]:     # ep2_auction_house.gd OAKS
		var oak: Node3D = Node3D.new()
		oak.set_script(load("res://src/episode2/extras/auction/oak/auction_oak.gd"))
		add_child(oak)
		oak.call("build", int(row[0]), float(row[1]))
		var apples: Array = oak.get("apples") if oak.get("apples") is Array else []
		var falls: Array = oak.get("windfalls") if oak.get("windfalls") is Array else []
		var twigs: Array = oak.get("_twigs") if oak.get("_twigs") is Array else []
		var crown_r: float = float(oak.get("canopy_radius"))
		_check("L8 oak %d: apples in the tree (%d >= 60)" % [int(row[0]), apples.size()], apples.size() >= 60)
		var hung := 0
		var under := 0
		for ap in apples:
			var c: Vector3 = ap[0]
			var top: Vector3 = ap[1]
			var near := INF
			for t in twigs:
				near = minf(near, top.distance_to(t[0]))
			if near <= 0.4 and top.y > c.y and top.y - c.y < 0.35:
				hung += 1
			if Vector2(c.x, c.z).length() <= crown_r and c.y > 3.0:
				under += 1
		_check("L8 oak %d: every apple hangs on a stem from a branch (%d/%d)" % [int(row[0]), hung, apples.size()], apples.size() > 0 and hung == apples.size())
		_check("L8 oak %d: every apple is up in the crown (%d/%d)" % [int(row[0]), under, apples.size()], apples.size() > 0 and under == apples.size())
		var lying := 0
		for f in falls:
			# resting on the grass: its centre one apple radius up (M7 made the apples 0.18 m; this was a fixed 0.1 m for L8's 0.12 m)
			var ar: float = float((oak.get_script() as GDScript).get_script_constant_map().get("APPLE_R", 0.12)) * maxf(0.8, float(row[1]))
			if absf((f as Vector3).y - ar * 0.92) < 0.03 and Vector2((f as Vector3).x, (f as Vector3).z).length() < crown_r:
				lying += 1
		_check("L8 oak %d: windfalls lie in the grass under it (%d/%d)" % [int(row[0]), lying, falls.size()], falls.size() >= 8 and lying == falls.size())
		var fruit: MultiMeshInstance3D = oak.get_node_or_null("OakApples")
		var red := false
		if fruit != null:
			var mat: StandardMaterial3D = (fruit.multimesh.mesh as PrimitiveMesh).material
			red = mat != null and mat.albedo_color.r > 0.5 and mat.albedo_color.g < 0.2
		_check("L8 oak %d: the apples are drawn, red" % int(row[0]), fruit != null and fruit.multimesh.instance_count == apples.size() + falls.size() and red)
		_check("L8 oak %d: crown budget kept (%d <= 6000)" % [int(row[0]), int(oak.get("triangles"))], int(oak.get("triangles")) <= 6000)
		oak.queue_free()
