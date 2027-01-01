class_name Ep2ShopFit
extends RefCounted
## What makes the bathhouse a bathhouse and shuts off the back of the assay office: the pieces of shops_kit.glb (tools/ep2_cad/
## bath_assay_cad.py), the steam, the painted notice and the framed Gold Bond pictures. Positions are in each building's local frame.

const KIT := Ep2Extras.SHOPS_KIT
const NOTICE := "res://src/episode2/extras/town/sign_NOTICE_BATHS.png"
const BONDS := "res://src/episode2/extras/town/bonds/"
## The town kit's pieces that make way for these: "<kit piece>_<building>".
const REPLACED := ["Hotel_Desk_Bldg_B", "Hotel_Stairs_Bldg_B", "Hotel_Lounge_Bldg_B", "Assay_Counter_Bldg_C"]
const FLOOR := 0.06
const PORCH := 0.44
const COUNTER := Vector3(0.0, 0.0, -3.8)          # the assay counter: wall to wall, its front 0.36 before this line
## [building, piece, place, yaw]
const FIT: Array = [
	["Bldg_B", "Shp_BathCounter", Vector3(-1.4, FLOOR, -5.4), 0.0], ["Bldg_B", "Shp_TowelShelf", Vector3(-1.4, FLOOR, -8.6), 0.0],
	["Bldg_B", "Shp_BathBoiler", Vector3(1.0, FLOOR, -8.25), 0.0],
	["Bldg_B", "Shp_BathTub", Vector3(2.72, FLOOR, -1.75), 0.0], ["Bldg_B", "Shp_BathTub", Vector3(2.72, FLOOR, -4.25), 0.0],
	["Bldg_B", "Shp_BathTub", Vector3(2.72, FLOOR, -6.75), 0.0],
	["Bldg_B", "Shp_BathScreen", Vector3(2.88, FLOOR, -3.05), 0.0], ["Bldg_B", "Shp_BathScreen", Vector3(2.88, FLOOR, -5.55), 0.0],
	["Bldg_B", "Shp_Duckboard", Vector3(2.5, FLOOR, -2.45), 0.0], ["Bldg_B", "Shp_Duckboard", Vector3(2.5, FLOOR, -4.95), 0.0],
	["Bldg_B", "Shp_WashBench", Vector3(-3.56, FLOOR, -4.4), PI * 0.5],
	["Bldg_B", "Shp_TowelLine", Vector3(2.75, PORCH, 1.95), 0.0], ["Bldg_B", "Shp_PorchTub", Vector3(3.35, PORCH, 0.75), 0.4],
	["Bldg_B", "Shp_PorchTub", Vector3(2.45, PORCH, 0.70), -0.7],
	["Bldg_C", "Shp_AssayCounter", COUNTER, 0.0], ["Bldg_C", "Shp_AssayGold", Vector3(-0.82, 1.112, -3.86), 0.12],
]
## Where steam rises: [place, how strongly].
const STEAM: Array = [[Vector3(2.6, 0.72, -1.75), 1.0], [Vector3(2.6, 0.72, -4.25), 1.0], [Vector3(2.6, 0.72, -6.75), 1.0], [Vector3(1.0, 1.95, -8.1), 0.6],
	[Vector3(3.35, 0.85, 0.75), 0.6]]
const NOTICE_AT := Vector3(-3.84, 1.95, -1.2)
## [picture, place of its middle, yaw it faces, width]: two over the side windows where a customer stands, the big one on two posts
## before the shelves, under the ceiling and clear of the giant and the cage from the counter.
const PICTURES: Array = [["gold_bond", Vector3(-2.84, 2.92, -2.2), PI * 0.5, 1.75], ["gold_certificate", Vector3(2.84, 2.92, -2.2), -PI * 0.5, 1.75],
	["bond_factory", Vector3(1.02, 2.40, -6.85), 0.0, 3.3]]
const STANDS_AT := 3.0                            # m wide: a picture this big stands on posts
const WASH_AT := Vector3(-2.93, FLOOR, -3.6)      # at the basin nearest the door
## One place at each of the bench's three basins, the door's end first.
const WASH_SPOTS: Array = [WASH_AT, Vector3(-2.93, FLOOR, -4.4), Vector3(-2.93, FLOOR, -5.2)]
const WASH_YAW := -PI * 0.5


static func ready() -> bool:
	return Ep2GoldTown.kit_v2 and Ep2Extras.has(KIT)


static func world(piece: String, at: Vector3) -> Vector3:
	return Ep2GoldTown.local_to_world(piece, at)


static func furnish(root: Node3D) -> void:
	for row in FIT:
		if Ep2Slice.due(): await Ep2Slice.next()
		var n: Node3D = Ep2KitProps.instance(str(row[1]))
		if n == null:
			continue
		n.transform = Ep2GoldTown.building_xform(Ep2GoldTown.entry(str(row[0]))) * Transform3D(Basis(Vector3.UP, float(row[3])), row[2])
		root.add_child(n, true)
	var bath: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_B"))
	for row in STEAM:
		var p: CPUParticles3D = _steam(float(row[1]))
		p.position = bath * (row[0] as Vector3)
		root.add_child(p, true)
	_picture(root, NOTICE, bath * Transform3D(Basis(Vector3.UP, PI * 0.5), NOTICE_AT), 1.15, 560.0 / 768.0, false)
	var assay: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_C"))
	for row in PICTURES:
		if Ep2Slice.due(): await Ep2Slice.next()
		_picture(root, BONDS + str(row[0]) + ".jpg", assay * Transform3D(Basis(Vector3.UP, float(row[2])), row[1]), float(row[3]), 9.0 / 16.0, true)
		if float(row[3]) >= STANDS_AT:
			_posts(root, assay * Transform3D(Basis.IDENTITY, row[1]), float(row[3]))
	for at in [Vector3(-0.7, 2.7, -1.9), Vector3(0.7, 2.7, -1.9)]:                  # the customers' side is lit, so the pictures read
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.80, 0.55)
		l.light_energy = 1.1
		l.omni_range = 4.0
		l.position = assay * at
		root.add_child(l, true)


static func _picture(root: Node3D, art: String, xf: Transform3D, wide: float, tall: float, framed: bool) -> void:
	if not ResourceLoader.exists(art):
		return
	var holder := Node3D.new()
	holder.name = "Picture_" + art.get_file().get_basename()
	holder.transform = xf
	root.add_child(holder)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(wide, wide * tall)
	q.mesh = qm
	q.position.z = 0.016 * wide / 1.6
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(art)
	m.roughness = 0.7
	if framed:                                          # dark pictures with fine lettering: a little of their own light
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = 0.45 if wide < STANDS_AT else 0.8      # the big one is in the back of the shop
	q.material_override = m
	holder.add_child(q)
	if framed:
		var f: Node3D = Ep2KitProps.instance("Shp_Frame")
		if f != null:
			f.scale = Vector3.ONE * wide / 1.6
			holder.add_child(f)


## Two posts from the floor to the top of a standing board.
static func _posts(root: Node3D, middle: Transform3D, wide: float) -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.20, 0.12, 0.07)
	wood.roughness = 0.85
	var top: float = middle.origin.y + wide * 9.0 / 32.0
	for side in [-1.0, 1.0]:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.09, top - FLOOR, 0.07)
		var post := MeshInstance3D.new()
		post.name = "BoardPost"
		post.mesh = bm
		post.material_override = wood
		post.transform = middle * Transform3D(Basis.IDENTITY, Vector3(side * wide * 0.36, (FLOOR + top) * 0.5 - middle.origin.y, -0.06))
		root.add_child(post, true)


static func _steam(k: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Steam"
	p.amount = maxi(6, int(16 * k))
	p.lifetime = 3.4
	p.preprocess = 3.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.5 * k, 0.02, 0.18)
	p.direction = Vector3.UP
	p.spread = 14.0
	p.gravity = Vector3(0.0, 0.05, 0.0)
	p.initial_velocity_min = 0.16
	p.initial_velocity_max = 0.34
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.35))
	grow.add_point(Vector2(1.0, 1.0))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	fade.add_point(0.25, Color(1, 1, 1, 0.16))
	fade.add_point(0.6, Color(1, 1, 1, 0.09))
	p.color_ramp = fade
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(1, 1, 1, 0.9))
	g.gradient.set_color(1, Color(1, 1, 1, 0))
	mat.albedo_texture = g
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.75
	q.material = mat
	p.mesh = q
	return p
