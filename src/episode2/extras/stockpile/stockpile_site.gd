extends RefCounted

const STOCKPILE := "res://src/episode2/extras/stockpile/stockpile_depot.glb"
const KIT := "res://src/episode2/extras/stockpile/stockpile_kit.glb"
const WORKS := "res://src/episode2/extras/stockpile/stockpile_works.glb"
const WORKS_LAYOUT := [
	["Works_Headframe", Vector3(13.2, 0.0, -3.4), 0.0, Vector2(1.6, 1.3)],
	["Works_OreBin", Vector3(13.2, 0.0, 1.8), 0.0, Vector2(1.35, 1.35)],
	["Works_Rails", Vector3(13.2, 0.0, 2.6), 0.0, Vector2.ZERO],
	["Works_Cart", Vector3(13.2, 0.13, 5.2), 0.0, Vector2(0.6, 0.7)],
	["Works_Cart", Vector3(13.2, 0.13, 9.6), 0.0, Vector2(0.6, 0.7)],
	["Works_Sluice", Vector3(18.4, 0.0, 0.6), 0.0, Vector2(0.65, 3.6)],
	["Works_LeanTo", Vector3(17.6, 0.0, -6.6), 0.0, Vector2(1.8, 1.2)],
	["Works_Pile_Ore", Vector3(9.4, 0.0, -6.6), 0.4, Vector2(1.6, 1.3)],
	["Works_Pile_Fines", Vector3(9.6, 0.0, 1.4), 0.0, Vector2(1.1, 1.1)],
	["Works_Pile_Tailings", Vector3(17.2, 0.0, 6.8), PI * 0.5, Vector2(1.8, 1.4)],      # its long axis down the yard, at the sluice's tail
]
## Post-and-rail fence round the works: [start, bays, yaw] (each bay 3 m along its +z; yaw PI/2 runs it along +x).
## The +X run stands 1.5 m short of the Reserve walk-round's line (tests/ep2_stockpile_test _test_walk_round: Reserve plot - OFF).
const WORKS_FENCE := [[Vector3(20.4, 0.0, -9.4), 6, 0.0], [Vector3(8.4, 0.0, -9.4), 4, PI * 0.5]]

## The Stockpile's frame: origin = middle of the building's front edge, local +Z = out of the open front (west), +X = north.
const FRONT := Vector3(29.0, 0.0, 1458.0)
const YAW := -PI * 0.5
const HALF_W := 6.86                 # the building (the yard in front of it reaches 6.8 m out)
const DEPTH := 7.5
const DECK_Y := 0.05                 # the shed's plank floor
## The working line, left to right as the street sees it: unbroken ore, breaking block, platform scale and its weigh book, strong bin.
const HEAP := Vector3(-7.55, 0.0, 2.1)
const BLOCK := Vector3(-4.95, 0.0, 2.1)
const SCALE := Vector3(2.6, 0.0, 2.6)
const LECTERN := Vector3(1.92, 0.0, 1.46)
const LECTERN_YAW := 1.45           # its slope toward the man at the scale
const BIN := Vector3(4.6, DECK_Y, -4.6)
## The bar count inside the shed: a second scale and book, and the two pallets the bars go between.
const SCALE2 := Vector3(-0.6, DECK_Y, -3.2)
const LECTERN2 := Vector3(-1.28, DECK_Y, -4.34)
const PALLETS := [Vector3(-3.0, DECK_Y, -3.0), Vector3(1.9, DECK_Y, -3.0)]
const PALLET_HALF := Vector2(0.5, 0.34)
const PALLET_H := 0.12
## [piece, place, yaw, half extents of its blocker]
const GEAR := [["OreHeap", HEAP, 0.0, Vector2(0.95, 0.95)], ["Block", BLOCK, 0.0, Vector2(0.38, 0.38)], ["Scale", SCALE, 0.0, Vector2(0.5, 0.5)],
	["Lectern", LECTERN, LECTERN_YAW, Vector2(0.26, 0.2)], ["OreBin", BIN, 0.0, Vector2(1.02, 0.66)],
	["Scale", SCALE2, 0.0, Vector2(0.5, 0.5)], ["Lectern", LECTERN2, LECTERN_YAW, Vector2(0.26, 0.2)]]
## Solid pieces standing inside the shed: centre, half extents.
const INDOORS := [[Vector2(-4.35, -6.65), Vector2(1.9, 0.45)], [Vector2(-0.35, -6.65), Vector2(1.9, 0.45)], [Vector2(2.2, -6.65), Vector2(0.4, 0.3)],
	[Vector2(-5.7, -3.6), Vector2(0.55, 1.25)], [Vector2(-5.8, -0.9), Vector2(0.6, 0.45)], [Vector2(-3.3, -5.45), Vector2(0.75, 0.35)],
	[Vector2(6.1, -1.1), Vector2(0.33, 0.33)], [Vector2(-2.45, 0.0), Vector2(0.2, 0.2)], [Vector2(2.45, 0.0), Vector2(0.2, 0.2)],
	[Vector2(-6.7, 0.0), Vector2(0.2, 0.2)], [Vector2(6.7, 0.0), Vector2(0.2, 0.2)]]
const LANTERNS := [Vector3(-3.4, 3.7, -0.35), Vector3(3.4, 3.7, -0.35), Vector3(-3.2, 3.7, -4.0), Vector3(3.2, 3.7, -4.0)]
const LAMP_ENERGY := 1.9
const LAMP_RANGE := 8.5
const RESERVE_FRONT := Vector3(34.5, 0.0, 1485.5)
const RESERVE_YAW := -PI * 0.5
const RESERVE_HALF := Vector2(4.4, 7.4)      # the plinth: x +-4.4, z 0.4 .. -7.4
const RESERVE_INSPECT := Vector3(0.0, 0.0, 1.6)
const RESERVE_LANTERN := Vector3(2.05, 2.64, 0.38)
## Where the desert scatter keeps clear (x, z): the Stockpile, its wheelbarrow loop and the Reserve.
const CLEAR := Rect2(19.0, 1428.0, 26.0, 66.0)

static var stockpile_drawn: bool = false
static var reserve_drawn: bool = false


static func xform() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, YAW), FRONT)


static func reserve_xform() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, RESERVE_YAW), RESERVE_FRONT)


static func to_world(local: Vector3) -> Vector3:
	return xform() * local


## The ground under a man at the depot: the shed's deck inside, the town's own ground outside.
static func ground(world: Vector3) -> float:
	var l: Vector3 = xform().affine_inverse() * world
	return DECK_Y if absf(l.x) < HALF_W and l.z < 0.4 and l.z > -DEPTH else Ep2GoldTown.ground_y(world)


## Draw both into `root` and add their walls (segments [Vector2, Vector2]) and blockers to the town's lists.
static func build_site(root: Node3D, walls: Array, props: Array) -> void:
	stockpile_drawn = false
	reserve_drawn = false
	if ResourceLoader.exists(STOCKPILE):
		var sp := Node3D.new()
		sp.name = "Stockpile"
		sp.transform = xform()
		root.add_child(sp)
		var xf: Transform3D = xform()
		# the shell: two side walls and the back; the open front is walkable
		for seg in [[Vector3(-HALF_W, 0, 0), Vector3(-HALF_W, 0, -DEPTH)], [Vector3(HALF_W, 0, 0), Vector3(HALF_W, 0, -DEPTH)],
				[Vector3(-HALF_W, 0, -DEPTH), Vector3(HALF_W, 0, -DEPTH)]]:
			walls.append([_xz(xf * (seg[0] as Vector3)), _xz(xf * (seg[1] as Vector3))])
		for r in INDOORS:
			walls.append_array(_rect_walls(r[0], r[1], xf))
		await Ep2Slice.warm(STOCKPILE)
		_stand_gear(sp, walls, xf)
		if Ep2Slice.due(): await Ep2Slice.next()
		dress(sp)
		if Ep2Slice.due(): await Ep2Slice.next()
		_header(sp)
		_lanterns(sp)
		stockpile_drawn = true
		if ResourceLoader.exists(WORKS):
			await Ep2Slice.warm(WORKS)
			_build_works(root, walls, xf)
	if ResourceLoader.exists(KIT):
		await Ep2Slice.warm(KIT)
		var kit: Node3D = (load(KIT) as PackedScene).instantiate() as Node3D
		var src: Node3D = kit.find_child("Reserve", true, false) as Node3D
		if src != null:
			var r: Node3D = src.duplicate() as Node3D
			r.name = "Reserve"
			r.transform = reserve_xform()
			root.add_child(r)
			if Ep2Slice.due(): await Ep2Slice.next()
			dress(r)
			if Ep2Slice.due(): await Ep2Slice.next()
			var lamp := OmniLight3D.new()
			lamp.name = "ReserveLantern"
			lamp.light_color = Color(1.0, 0.72, 0.4)
			lamp.light_energy = 1.1
			lamp.omni_range = 6.0
			lamp.position = RESERVE_LANTERN
			r.add_child(lamp)
			_reserve_header(r)
			walls.append_array(_rect_walls(Vector2(0.0, -(RESERVE_HALF.y - 0.4) * 0.5), Vector2(RESERVE_HALF.x, (RESERVE_HALF.y + 0.4) * 0.5),
				reserve_xform()))
			reserve_drawn = true
		kit.free()


## The shed and its fixed gear, copied out of the depot kit into the Stockpile's frame.
static func _stand_gear(sp: Node3D, walls: Array, xf: Transform3D) -> void:
	var kit: Node3D = (load(STOCKPILE) as PackedScene).instantiate() as Node3D
	take(kit, "Depot", sp)
	for g in GEAR:
		var n: Node3D = take(kit, str(g[0]), sp)
		if n == null:
			continue
		n.transform = Transform3D(Basis(Vector3.UP, float(g[2])), g[1])
		walls.append_array(_rect_walls(Vector2((g[1] as Vector3).x, (g[1] as Vector3).z), g[3], xf))
	kit.free()
	for at: Vector3 in PALLETS:
		for i in 5:
			_piece(sp, "PalletBoard", Vector3(0.17, 0.03, PALLET_HALF.y * 2.0), at + Vector3((i - 2) * 0.207, PALLET_H - 0.015, 0.0), depot_mat("SD_Plank"))
		for z in [-0.26, 0.0, 0.26]:
			_piece(sp, "PalletRunner", Vector3(PALLET_HALF.x * 2.0, PALLET_H - 0.03, 0.08), at + Vector3(0.0, (PALLET_H - 0.03) * 0.5, z), depot_mat("SD_Beam"))
		walls.append_array(_rect_walls(Vector2(at.x, at.z), PALLET_HALF, xf))


## A copy of one named piece of a kit under `parent`, at its origin, dressed.
static func take(kit: Node, piece: String, parent: Node3D) -> Node3D:
	var src: Node3D = kit.find_child(piece, true, false) as Node3D
	if src == null:
		return null
	var n: Node3D = src.duplicate() as Node3D
	n.name = piece
	n.transform = Transform3D.IDENTITY
	parent.add_child(n)
	dress(n)
	return n


## A copy of one piece that moves: its grain is mapped on the piece itself, so the picture travels with it.
static func take_moving(kit: Node, piece: String, parent: Node3D) -> Node3D:
	var n: Node3D = take(kit, piece, parent)
	if n != null:
		ride(n)
	return n


static var _riding: Dictionary = {}


## Every world-mapped material under `n` becomes one that is mapped on the thing it is painted on, and bright kit iron becomes the
## depot's dark iron, which does not mirror the sand and the sky.
static func ride(n: Node3D) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		if mi.material_override != null:
			mi.material_override = _on_the_piece(mi.material_override)
			continue
		for i in mi.mesh.get_surface_count():
			var src: Material = mi.mesh.surface_get_material(i)
			var iron: bool = src != null and src.resource_name == "SP_Iron"
			mi.set_surface_override_material(i, depot_mat("SD_Iron") if iron else _on_the_piece(mi.get_active_material(i)))


static func _on_the_piece(mat: Material) -> Material:
	var m := mat as BaseMaterial3D
	if m == null or not m.uv1_world_triplanar:
		return mat
	var key: Array = [m.albedo_texture, m.albedo_color, m.uv1_scale]
	if not _riding.has(key):
		var own := m.duplicate() as BaseMaterial3D
		own.uv1_world_triplanar = false
		_riding[key] = own
	return _riding[key]


static var _handle: Material = null


## The kit's timber on a tool made in code.
static func tool_wood() -> Material:
	if _handle == null:
		_handle = _on_the_piece(Ep2GoldTown._tex_mat("", Color(1.55, 1.30, 1.04), 0.9, Ep2GoldTown.TIMBER_TEX))
	return _handle


static func _lanterns(sp: Node3D) -> void:
	var kit: Node3D = (load(STOCKPILE) as PackedScene).instantiate() as Node3D
	for i in LANTERNS.size():
		var l: Node3D = take(kit, "Lantern", sp)
		l.name = "Lantern%d" % i
		l.position = LANTERNS[i]
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.80, 0.55)
		o.light_energy = LAMP_ENERGY
		o.omni_range = LAMP_RANGE
		o.omni_attenuation = 0.8
		o.position = Vector3(0.0, -0.62, 0.0)
		l.add_child(o)
	kit.free()


const HEADER_FONT := "res://src/episode2/assets/weapons/armory/western_bookman.otf"
const HEADER_SIZE := Vector3(4.6, 0.6, 0.32)
const HEADER_CENTER := Vector3(0.0, 4.22, -0.04)
static func _reserve_header(r: Node3D) -> void:
	for old in ["Reserve_Placard", "Reserve_Word"]:
		var n: Node = r.find_child(old, true, false)
		if n != null:
			n.get_parent().remove_child(n)
			n.free()
	var head := Node3D.new()
	head.name = "ReserveHeader"
	r.add_child(head)
	var timber: StandardMaterial3D = Ep2GoldTown._tex_mat("", Color(0.34, 0.22, 0.13), 0.9, Ep2GoldTown.TIMBER_TEX)
	var stone: StandardMaterial3D = Ep2GoldTown._tex_mat("tex_fortstone.jpg", Color(0.86, 0.82, 0.76), 0.35)
	var front: float = HEADER_CENTER.z + HEADER_SIZE.z * 0.5
	_piece(head, "Board", HEADER_SIZE, HEADER_CENTER, timber)
	_piece(head, "Cap", Vector3(HEADER_SIZE.x + 0.2, 0.07, HEADER_SIZE.z + 0.08), Vector3(0.0, HEADER_CENTER.y + HEADER_SIZE.y * 0.5 + 0.035, HEADER_CENTER.z + 0.04), stone)
	_piece(head, "Sill", Vector3(HEADER_SIZE.x + 0.1, 0.05, HEADER_SIZE.z + 0.04), Vector3(0.0, HEADER_CENTER.y - HEADER_SIZE.y * 0.5 - 0.0, HEADER_CENTER.z + 0.02), stone)
	for k in [[Vector3(HEADER_SIZE.x - 0.2, 0.04, 0.02), Vector3(0.0, HEADER_CENTER.y + HEADER_SIZE.y * 0.5 - 0.06, front + 0.01)],
			[Vector3(HEADER_SIZE.x - 0.2, 0.04, 0.02), Vector3(0.0, HEADER_CENTER.y - HEADER_SIZE.y * 0.5 + 0.06, front + 0.01)],
			[Vector3(0.04, HEADER_SIZE.y - 0.12, 0.02), Vector3(-(HEADER_SIZE.x * 0.5 - 0.1), HEADER_CENTER.y, front + 0.01)],
			[Vector3(0.04, HEADER_SIZE.y - 0.12, 0.02), Vector3(HEADER_SIZE.x * 0.5 - 0.1, HEADER_CENTER.y, front + 0.01)]]:
		_piece(head, "Gilt", k[0], k[1], gold())
	var word := TextMesh.new()
	word.text = "RESERVE"
	if ResourceLoader.exists(HEADER_FONT):
		word.font = load(HEADER_FONT)
	word.font_size = 64
	word.pixel_size = 0.0072
	word.depth = 0.025
	word.curve_step = 2.0
	word.material = gold()
	var letters := MeshInstance3D.new()
	letters.name = "Word"
	letters.mesh = word
	letters.position = Vector3(0.0, HEADER_CENTER.y, front + word.depth * 0.5 + 0.002)
	head.add_child(letters)


static func _piece(parent: Node3D, n: String, size: Vector3, at: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = n
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)


## The kit's flat named materials get the town's own textures (no texture bytes in the kit): fort stone, timber; iron and gold keep
## their imported metal.
static func dress(n: Node) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var src: Material = m.mesh.surface_get_material(i)
			var nm: String = src.resource_name if src != null else ""
			var mat: Material = depot_mat(nm) if nm.begins_with("SD_") else null
			if nm == "RS_Stone":
				mat = Ep2GoldTown._tex_mat("tex_fortstone.jpg", Color(0.86, 0.82, 0.76), 0.35)
			elif nm == "SP_Wood":
				mat = Ep2GoldTown._tex_mat("", Color(1.55, 1.30, 1.04), 0.9, Ep2GoldTown.TIMBER_TEX)
			elif nm == "RS_Wood":
				var board := StandardMaterial3D.new()                   # the placard: plain pale boards, so its word reads
				board.albedo_color = Color(0.78, 0.66, 0.48)
				board.roughness = 0.9
				mat = board
			elif nm == "RS_Ink":
				var ink := StandardMaterial3D.new()
				ink.albedo_color = Color(0.09, 0.06, 0.04)
				ink.roughness = 0.95
				ink.cull_mode = BaseMaterial3D.CULL_DISABLED              # a flat painted word: seen from the front whatever its winding
				mat = ink
			elif nm == "SP_Gold":
				mat = gold()
			elif nm == "SP_Dirt":
				mat = heap_dirt()
			if mat != null:
				m.set_surface_override_material(i, mat)


const ROCK_TEX := "res://src/episode2/assets/town/tex_desert_rock.jpg"
const BOUNCE := 0.16                     # the depot's front stands with its back to the sun: the lit sand's light on it, as a share of its own colour
## SD_* name -> [texture ("" = plain), tint, texture repeats per metre, metallic, roughness]
const DEPOT_MATS := {
	"SD_Plank": ["res://src/episode2/assets/town/tex_siding.jpg", Color(1.12, 0.90, 0.66), 0.8, 0.0, 0.9],
	"SD_Beam": [Ep2GoldTown.TIMBER_TEX, Color(1.75, 1.45, 1.15), 0.9, 0.0, 0.85],
	"SD_Roof": ["res://src/episode2/assets/town/tex_roof.jpg", Color(1.0, 0.92, 0.84), 0.9, 0.2, 0.7],
	"SD_Rock": [ROCK_TEX, Color(0.66, 0.58, 0.54), 1.6, 0.0, 0.95],
	"SD_Iron": ["", Color(0.20, 0.18, 0.165), 1.0, 0.45, 0.55],
	"SD_Steel": ["", Color(0.42, 0.41, 0.40), 1.0, 0.6, 0.42],
	"SD_Brass": ["", Color(0.74, 0.52, 0.22), 1.0, 0.6, 0.38],
	"SD_Canvas": ["", Color(0.74, 0.62, 0.44), 1.0, 0.0, 1.0],
	"SD_Paper": ["", Color(0.93, 0.88, 0.74), 1.0, 0.0, 1.0],
}
static var _depot: Dictionary = {}


static func depot_mat(nm: String) -> Material:
	if nm == "SD_Gold" or nm == "SD_Vein":
		return gold()
	if _depot.has(nm):
		return _depot[nm]
	var m := StandardMaterial3D.new()
	if DEPOT_MATS.has(nm):
		var d: Array = DEPOT_MATS[nm]
		m.albedo_color = d[1]
		m.metallic = d[3]
		m.roughness = d[4]
		m.vertex_color_use_as_albedo = true
		m.emission_enabled = true
		m.emission = (d[1] as Color) if d[0] == "" else Color.BLACK
		m.emission_energy_multiplier = BOUNCE
		if d[0] != "" and ResourceLoader.exists(d[0]):
			m.albedo_texture = load(d[0])
			m.emission_texture = m.albedo_texture
			m.emission = Color(1.0, 0.86, 0.68)
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.uv1_scale = Vector3.ONE * float(d[2])
	elif nm == "SD_Pane":                                            # oiled canvas over the roof lights: the sky's glow through it
		m.albedo_color = Color(0.95, 0.88, 0.70)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.88, 0.64)
		m.emission_energy_multiplier = 0.65
	elif nm == "SD_Glass":
		m.albedo_color = Color(1.0, 0.82, 0.5)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.70, 0.32)
		m.emission_energy_multiplier = 1.8
	_depot[nm] = m
	return m


## The STOCKPILE header: the town's painted board (Ep2PaintedSign) on the gable's tie beam.
const HEADER_AT := Vector3(0.0, 4.72, 0.42)
const HEADER_W := 6.4
static func _header(sp: Node3D) -> void:
	var b: Node3D = Ep2PaintedSign.board("STOCKPILE", HEADER_W)
	if b != null:
		b.name = "StockpileHeader"
		b.position = HEADER_AT
		sp.add_child(b)


static var _dirt: StandardMaterial3D = null


static func heap_dirt() -> StandardMaterial3D:
	if _dirt == null:
		_dirt = Ep2GoldTown.desert_ground_mat().duplicate() as StandardMaterial3D
		_dirt.albedo_color = _dirt.albedo_color * Color(0.80, 0.76, 0.72)
	return _dirt


static var _wet: StandardMaterial3D = null


## Fresh-dug pay dirt: the heap's earth, darker.
static func wet_dirt(n: Node3D) -> void:
	if _wet == null:
		_wet = heap_dirt().duplicate() as StandardMaterial3D
		_wet.albedo_color = _wet.albedo_color * Color(0.62, 0.55, 0.50)
	for mi in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		(mi as MeshInstance3D).material_override = _wet


static var _crust: StandardMaterial3D = null


## Dirt and dead stone caked on a rock: the desert's earth, dry and dull, mapped on the lump.
static func crust_dirt(n: Node3D) -> void:
	if _crust == null:
		_crust = heap_dirt().duplicate() as StandardMaterial3D
		_crust.uv1_world_triplanar = false
		_crust.uv1_scale = Vector3.ONE * 1.6
		_crust.albedo_color = _crust.albedo_color * Color(0.80, 0.70, 0.62)
		_crust.emission_enabled = true
		_crust.emission_texture = _crust.albedo_texture
		_crust.emission = Color(1.0, 0.86, 0.68)
		_crust.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		_crust.emission_energy_multiplier = BOUNCE
	for mi in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		(mi as MeshInstance3D).material_override = _crust


static var _gold: StandardMaterial3D = null


## Gold that reads as gold in the desert light: warm, half metal (a full metal only mirrors the pale sky and turns grey-green).
static func gold() -> StandardMaterial3D:
	if _gold == null:
		_gold = StandardMaterial3D.new()
		_gold.albedo_color = Color(0.93, 0.66, 0.17)
		_gold.metallic = 0.55
		_gold.metallic_specular = 0.7
		_gold.roughness = 0.32
		_gold.emission_enabled = true
		_gold.emission = Color(0.55, 0.36, 0.06)
		_gold.emission_energy_multiplier = 0.25          # a little of its own warmth in the depot's shade
	return _gold


## The workings (C4): each piece copied out of the one works GLB, placed in the Stockpile's frame, dressed, and made solid.
static func _build_works(root: Node3D, walls: Array, xf: Transform3D) -> void:
	var kit: Node3D = (load(WORKS) as PackedScene).instantiate() as Node3D
	var works := Node3D.new()
	works.name = "StockpileWorks"
	works.transform = xf
	root.add_child(works)
	var count: Dictionary = {}
	for row in WORKS_LAYOUT:
		var src: Node3D = kit.find_child(str(row[0]), true, false) as Node3D
		if src == null:
			continue
		var n: Node3D = src.duplicate() as Node3D
		count[row[0]] = int(count.get(row[0], 0)) + 1
		n.name = "%s%d" % [row[0], count[row[0]]]
		n.transform = Transform3D(Basis(Vector3.UP, float(row[2])), row[1])
		works.add_child(n)
		var h: Vector2 = row[3]
		if h != Vector2.ZERO:
			var b := Basis(Vector3.UP, float(row[2]))
			var ext := Vector2(absf((b * Vector3(h.x, 0, 0)).x) + absf((b * Vector3(0, 0, h.y)).x),
				absf((b * Vector3(h.x, 0, 0)).z) + absf((b * Vector3(0, 0, h.y)).z))
			walls.append_array(_rect_walls(Vector2((row[1] as Vector3).x, (row[1] as Vector3).z), ext, xf))
	var bay: Node3D = kit.find_child("Works_Fence", true, false) as Node3D
	if bay != null:
		for run in WORKS_FENCE:
			var dir: Vector3 = Basis(Vector3.UP, float(run[2])) * Vector3(0, 0, 3.0)
			var post: Node3D = kit.find_child("Works_FencePost", true, false) as Node3D
			for i in int(run[1]) + 1:
				var piece: Node3D = bay if i < int(run[1]) else post   # the last post closes the run: no rails past it
				if piece == null:
					continue
				var f: Node3D = piece.duplicate() as Node3D
				f.name = "Works_Fence_%d_%d" % [WORKS_FENCE.find(run), i]
				f.transform = Transform3D(Basis(Vector3.UP, float(run[2])), (run[0] as Vector3) + dir * float(i))
				works.add_child(f)
			var a: Vector3 = run[0]
			walls.append([_xz(xf * a), _xz(xf * (a + dir * float(run[1])))])
	kit.free()
	dress(works)
	dress_works(works)


## The works' own materials (SW_*): textures and colours the pack already has, nothing new.
static func dress_works(n: Node) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var src: Material = m.mesh.surface_get_material(i)
			var nm: String = src.resource_name if src != null else ""
			var mat: Material = null
			match nm:
				"SW_Planks":
					mat = Ep2GoldTown._tex_mat("", Color(1.45, 1.22, 0.98), 0.85, Ep2GoldTown.PLANK_TEX)
				"SW_Roof":
					mat = Ep2GoldTown._tex_mat("tex_roof.jpg", Color(0.8, 0.77, 0.73), 0.4, "")
					(mat as StandardMaterial3D).metallic = 0.35
				"SW_Iron":
					var iron := StandardMaterial3D.new()
					iron.albedo_color = Color(0.17, 0.16, 0.15)
					iron.metallic = 0.6
					iron.roughness = 0.55
					mat = iron
				"SW_Dark":
					var dark := StandardMaterial3D.new()
					dark.albedo_color = Color(0.015, 0.012, 0.01)
					dark.roughness = 1.0
					mat = dark
				"SW_Ore", "SW_Fines", "SW_Tailings":
					var heap: StandardMaterial3D = heap_dirt().duplicate() as StandardMaterial3D
					heap.albedo_color = heap.albedo_color * {"SW_Ore": Color(0.48, 0.44, 0.42), "SW_Fines": Color(0.78, 0.72, 0.66),
						"SW_Tailings": Color(1.12, 1.08, 1.0)}[nm]
					mat = heap
			if mat != null:
				m.set_surface_override_material(i, mat)


static func _xz(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


## A local rectangle (centre, half extents in x/z) as four world wall segments.
static func _rect_walls(c: Vector2, h: Vector2, xf: Transform3D) -> Array:
	var pts: Array = [Vector3(c.x - h.x, 0, c.y - h.y), Vector3(c.x + h.x, 0, c.y - h.y), Vector3(c.x + h.x, 0, c.y + h.y), Vector3(c.x - h.x, 0, c.y + h.y)]
	var out: Array = []
	for i in 4:
		out.append([_xz(xf * (pts[i] as Vector3)), _xz(xf * (pts[(i + 1) % 4] as Vector3))])
	return out
