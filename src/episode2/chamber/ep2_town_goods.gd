extends Node3D
## The town's loose things as a round or the pick meets them: bottles, lamps, jars and mirrors shatter, tins jump off their shelf, chairs,
## tables, barrels and crates lose the piece that was hit and then come apart. Ep2TownLaw owns one, asks it on every line and bills for it.

const PIECES := preload("res://src/episode2/fx/ep2_break_mesh.gd")
const IMPACTS := preload("res://src/episode2/fx/ep2_impacts.gd")
## Mesh names (their beginning) -> blows from a rifle that bring the whole thing down.
const COLLAPSES := {"Twn_Chair_geo": 3, "Twn_DeskChair": 3, "chair_frame": 3, "Twn_PianoStool": 3, "Twn_Table_geo": 4, "Twn_Bench": 4, "Bench_geo": 4,
	"Twn_WoodBox": 3, "Twn_Bucket": 2, "Twn_HatRack": 3, "Kit_Crate": 4, "Kit_Keg": 4, "River_Crate": 4, "MineBarrel": 4, "MineCrate": 4, "wash_stand": 3}
## ... and the ones that stand whatever is done to them; what is loose or fragile on them still goes.
const STANDS: Array = ["Twn_Bar", "Twn_BackBar", "Twn_Counter", "Twn_Desk", "Twn_Pigeonholes", "Twn_Piano_geo", "Twn_Clock_geo", "Twn_TableDrinks", "Twn_PokerSet",
	"Twn_Lantern", "Twn_HangLamp", "Twn_Chandelier", "Twn_CoffeePot", "Twn_TinPlate", "Twn_Workbench", "Twn_Stove", "Twn_Safe", "Gen_", "Hotel_Desk", "Hotel_Lounge",
	"Assay_", "Shp_BathCounter", "Shp_TowelShelf", "Shp_WashBench", "Shp_AssayCounter", "Shp_AssayGold", "lamp_", "wash_basin", "Reserve_Lantern", "Darts_Slate", "bed_", "trunk_"]
const GLASS: Array = ["Bottle", "BottleGreen", "ClearGlass", "LampGlass", "Opal", "GlassDay", "GlassClear", "Mirror", "Porcelain", "porcelain", "lamp_glass", "RS_Lamp",
	"Whiskey", "DartSlate", "Ivory"]
const LIT: Array = ["LampGlass", "lamp_glass", "RS_Lamp", "Opal", "Flame"]
const METAL: Array = ["Brass", "Iron", "Nickel", "Tin", "TinYellow", "TinBlue", "TinRed", "TinGreen", "Enamel", "brass", "lamp_brass", "Copper", "GunSteel", "Gold", "RS_Iron", "trunk_iron", "trunk_brass"]
## Small things that are only set down where they are: struck, they fly.
const LOOSE: Array = ["Tin", "TinYellow", "TinBlue", "TinRed", "TinGreen", "Enamel", "HatFelt", "HatFeltDark", "Ore", "Gold", "Candy", "Paper", "Soot"]
const LOOSE_SIZE := 0.62                      # metres corner to corner
const FORCE := {"round": 1, "heavy": 2, "arrow": 1, "axe": 2}
const FLIES_MOST := 14                        # pieces of one thing that fly; the rest go as splinters
const LYING_MOST := 70                        # pieces left on the floors; the oldest goes
const UPSTAIRS := 2.5                         # metres: a floor over this is a storey up
const LAMP_REACH := 1.5                       # metres from a lamp to the light it gives
const ROOM_FOR_A_MAN := 0.8                   # a chair does not come apart under somebody this near

## "thing@place" -> {"gone": {piece: true}, "down": bool}: what was broken stays so when the town is built again.
static var BROKEN: Dictionary = {}

var things: Array = []
var broken: int = 0                           # pieces broken off or shattered
var collapsed: int = 0
var _flying: Array = []
var _lying: Array = []
var _town: Node3D = null
var _walls: Array = []
var _props: Array = []
var _bodies: Callable                         # where the people of the town are


## Every mesh of `town` that breaks is read, a slice at a time.
static func warm(town: Node) -> void:
	for node in town.find_children("*", "MeshInstance3D", true, false):
		if is_instance_valid(node) and breaks(node):
			if Ep2Slice.due(): await Ep2Slice.next()
			if is_instance_valid(node): await PIECES.read((node as MeshInstance3D).mesh as ArrayMesh)


static func breaks(mi: MeshInstance3D) -> bool:
	if mi.skin != null or not mi.mesh is ArrayMesh:
		return false
	var n: String = str(mi.name)
	if not (COLLAPSES.keys().any(func(k: String) -> bool: return n.begins_with(k)) or STANDS.any(func(k: String) -> bool: return n.begins_with(k))):
		return false
	var up: Node = mi.get_parent()
	while up != null:                          # what somebody holds or wears is his
		if up is Ep2TownFolk or up is Camera3D or up is Skeleton3D:
			return false
		up = up.get_parent()
	return true


func setup(town: Node3D, walls: Array, props: Array, bodies: Callable) -> void:
	name = "TownGoods"
	_town = town
	_walls = walls
	_props = props
	_bodies = bodies
	for node in town.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if not breaks(mi):
			continue
		PIECES.read(mi.mesh as ArrayMesh)
		var n: String = str(mi.name)
		var hp: int = 0
		for k in COLLAPSES:
			if n.begins_with(k): hp = int(COLLAPSES[k])
		if "Minister" in str(town.get_path_to(mi)) or "Balcony" in str(town.get_path_to(mi)):
			hp = 0                                     # a place somebody keeps
		var thing: Dictionary = {"mi": mi, "mesh": mi.mesh, "into": mi.global_transform.affine_inverse(), "box": (mi.global_transform * mi.mesh.get_aabb()).grow(0.01),
			"hp": hp, "left": hp, "gone": {}, "down": false, "key": "%s@%s" % [n, str((mi.global_position * 20.0).round())], "copy": null}
		things.append(thing)
		_recall(thing)
	for jar in town.find_children("Jar_*", "Node3D", true, false):
		var at: Vector3 = (jar as Node3D).global_position
		var thing: Dictionary = {"mi": jar, "mesh": null, "box": AABB(at - Vector3(0.05, 0.07, 0.05), Vector3(0.10, 0.14, 0.10)), "hp": 0, "left": 0, "gone": {}, "down": false,
			"key": "%s@%s" % [jar.name, str((at * 20.0).round())], "copy": null, "fill": Color(0.36, 0.05, 0.12)}
		things.append(thing)
		_recall(thing)


func _recall(thing: Dictionary) -> void:
	if not BROKEN.has(thing["key"]):
		return
	thing["gone"] = (BROKEN[thing["key"]]["gone"] as Dictionary).duplicate()
	if bool(BROKEN[thing["key"]]["down"]):
		_take_away(thing)
	elif thing["mesh"] != null:
		_redraw(thing)
		if not (BROKEN[thing["key"]]["mirror"] as Array).is_empty():
			thing["mirror"] = BROKEN[thing["key"]]["mirror"]
			_hang_mirror(thing, BROKEN[thing["key"]]["glass_at"][0], BROKEN[thing["key"]]["glass_at"][1])


func _note(thing: Dictionary) -> void:
	BROKEN[thing["key"]] = {"gone": (thing["gone"] as Dictionary).duplicate(), "down": thing["down"], "mirror": thing.get("mirror", []), "glass_at": thing.get("glass_at", [])}


## The nearest of them on a line within `reach`: {"kind": "goods", "t", "point", "normal", "thing", "piece"} or {}.
func trace(eye: Vector3, dir: Vector3, reach: float) -> Dictionary:
	var best: Dictionary = {}
	var far: float = reach
	for thing in things:
		if thing["down"] or not is_instance_valid(thing["mi"]) or not (thing["mi"] as Node3D).is_visible_in_tree():
			continue
		var enter: float = Ep2ShotLine.ray_box(eye, dir, thing["box"])
		if enter < 0.0 or enter >= far:
			continue
		if thing["mesh"] == null:
			far = enter
			best = {"kind": "goods", "t": enter, "point": eye + dir * enter, "normal": -dir, "thing": thing, "piece": -1}
			continue
		var into: Transform3D = thing["into"]
		var hit: Array = PIECES.on_line(thing["mesh"], thing["gone"], into * eye, into.basis * dir, far)
		if hit.is_empty():
			continue
		far = float(hit[0])
		var n: Vector3 = ((thing["mi"] as Node3D).global_basis * (hit[2] as Vector3)).normalized()
		best = {"kind": "goods", "t": far, "point": eye + dir * far, "normal": n if n.dot(dir) < 0.0 else -n, "thing": thing, "piece": int(hit[1])}
	return best


## A blow of `kind` along `dir` lands on what `trace` found. Returns {"glass", "metal", "wood": whether each sounds, "bill": bullet holes' worth}.
func strike(hit: Dictionary, dir: Vector3, kind: String, fx: Node3D, floor_y: float) -> Dictionary:
	var thing: Dictionary = hit["thing"]
	var at: Vector3 = hit["point"]
	if thing["mesh"] == null:
		_shatter_burst(fx, at, dir, 1.0)
		_spill(fx, at, floor_y, thing["fill"])
		_take_away(thing)
		broken += 1
		_note(thing)
		return {"glass": true, "bill": 1}
	var piece: int = hit["piece"]
	var data: Dictionary = PIECES.of(thing["mesh"])["pieces"][piece]
	var made_of: String = data["name"]
	if made_of == "Mirror":
		var left: bool = _crack_mirror(thing, piece, at, kind)
		_shatter_burst(fx, at, dir, 1.2)
		_note(thing)
		return {"glass": left, "bill": 1}
	if made_of in GLASS:
		_break_glass(thing, piece, at, dir, fx, floor_y)
		_note(thing)
		return {"glass": true, "bill": 1}
	var size: float = ((data["box"] as AABB).size * (thing["mi"] as Node3D).global_basis.get_scale()).length()
	if made_of in LOOSE and size < LOOSE_SIZE:
		_fly(thing, [piece], at, dir, 2.4, floor_y)
		_drop_pieces(thing, {piece: true})
		_note(thing)
		return {"metal": made_of.begins_with("Tin") or made_of == "Enamel", "bill": 1}
	if made_of in METAL:
		IMPACTS.hit(fx, at, hit["normal"], "metal", 1.0)
	else:
		IMPACTS.chip(fx, at, hit["normal"], kind, dir)
	if int(thing["hp"]) == 0:
		return {"metal": made_of in METAL, "wood": not made_of in METAL, "bill": 1}
	thing["left"] = int(thing["left"]) - int(FORCE.get(kind, 1))
	if int(thing["left"]) <= 0 and not _somebody_on(thing):
		_collapse(thing, at, dir, fx, floor_y)
		_note(thing)
		return {"wood": true, "bill": 2}
	var whole: float = ((thing["box"] as AABB).size).length()
	if size < whole * 0.62 and (thing["gone"] as Dictionary).size() + 2 < (PIECES.of(thing["mesh"])["pieces"] as Array).size():
		_fly(thing, [piece], at, dir, 1.8, floor_y)
		_drop_pieces(thing, {piece: true})
		_note(thing)
	return {"wood": true, "bill": 1}


func _somebody_on(thing: Dictionary) -> bool:
	var mid: Vector3 = (thing["box"] as AABB).get_center()
	if not _bodies.is_valid():
		return false
	for b in _bodies.call():
		var at: Vector3 = b[0] if b is Array else b
		if Vector2(at.x - mid.x, at.z - mid.z).length() < ROOM_FOR_A_MAN and absf(at.y - (thing["box"] as AABB).position.y) < 1.5:
			return true
	return false


## The glass that was struck, and what stands in it or on it: a bottle goes with its cork, label and whiskey, a chimney with its flame.
func _break_glass(thing: Dictionary, piece: int, at: Vector3, dir: Vector3, fx: Node3D, floor_y: float) -> void:
	var pieces: Array = PIECES.of(thing["mesh"])["pieces"]
	var box: AABB = (pieces[piece]["box"] as AABB).grow(0.006)
	var up: Vector3 = ((thing["into"] as Transform3D).basis * Vector3.UP).normalized()
	box = box.merge(AABB(box.position + up * 0.05, box.size))
	var out: Dictionary = {piece: true}
	var lit: bool = str(pieces[piece]["name"]) in LIT
	var wet: bool = false
	for i in pieces.size():
		if thing["gone"].has(i) or i == piece:
			continue
		var b: AABB = pieces[i]["box"]
		if box.has_point(b.get_center()) and b.get_volume() < box.get_volume() * 1.3 and not str(pieces[i]["name"]) in ["Brass", "Iron", "DarkWood", "GunWood", "Tin"]:
			out[i] = true
			wet = wet or str(pieces[i]["name"]) == "Whiskey"
			lit = lit or str(pieces[i]["name"]) in LIT
	wet = wet or str(pieces[piece]["name"]) in ["Bottle", "BottleGreen", "Whiskey"] and not lit
	var size: float = ((pieces[piece]["box"] as AABB).size * (thing["mi"] as Node3D).global_basis.get_scale()).length()
	_shatter_burst(fx, at, dir, clampf(size / 0.3, 0.6, 2.2))
	if wet:
		_spill(fx, at, floor_y, Color(0.34, 0.16, 0.04))
	if lit:
		_darken(thing, pieces, at)
	_drop_pieces(thing, out)


## A mirror cracks out from where it is struck, as a window does, and what is left of it still shines. False when the blow met no glass.
func _crack_mirror(thing: Dictionary, piece: int, at: Vector3, kind: String) -> bool:
	var mi: MeshInstance3D = thing["mi"]
	var box: AABB = PIECES.of(thing["mesh"])["pieces"][piece]["box"]
	var thin: int = box.size.min_axis_index()
	# across it and up it, in the mesh's own space; its face looks out into the room, toward the blow
	var up: Vector3 = ((thing["into"] as Transform3D).basis * Vector3.UP).normalized()
	var face := Vector3.ZERO
	face[thin] = 1.0
	if face.dot((thing["into"] as Transform3D) * at - box.get_center()) < 0.0: face = -face
	var plane := Transform3D(Basis(up.cross(face).normalized(), up, face), box.get_center() + face * box.size[thin] * 0.5)
	var half := Vector2(absf(box.size.dot(plane.basis.x)), absf(box.size.dot(plane.basis.y))) * 0.5
	var local: Vector3 = plane.affine_inverse() * ((thing["into"] as Transform3D) * at)
	var spot := Vector2(local.x, local.y).clamp(-half, half)
	var blows: Array = thing.get("mirror", [])
	blows.append([spot.x, spot.y, kind, hash("%s %.3f %.3f" % [thing["key"], spot.x, spot.y])])
	thing["mirror"] = blows
	_drop_pieces(thing, {piece: true})
	_hang_mirror(thing, plane, half)
	return true


func _hang_mirror(thing: Dictionary, plane: Transform3D, half: Vector2) -> void:
	var mi: MeshInstance3D = thing["mi"]
	var old: Node = mi.get_node_or_null("CrackedMirror")
	if old != null:
		mi.remove_child(old)
		old.queue_free()
	var left := MeshInstance3D.new()
	left.name = "CrackedMirror"
	left.mesh = Ep2TownGlass._glass_pieces(Ep2TownGlass.shatter(half, thing["mirror"]))
	mi.add_child(left)
	left.transform = plane
	var mesh: Mesh = thing["mesh"]
	for s in mesh.get_surface_count():
		var look: Material = thing["copy"][s] if thing["copy"] != null and thing["copy"][s] != null else mesh.surface_get_material(s)
		if mesh.surface_get_material(s) != null and mesh.surface_get_material(s).resource_name == "Mirror" and left.mesh.get_surface_count() > 0:
			if look is BaseMaterial3D:
				look = look.duplicate()
				(look as BaseMaterial3D).normal_enabled = false          # its pieces carry no picture, so no relief either
				(look as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
			left.set_surface_override_material(0, look)
	thing["glass_at"] = [plane, half]


## The light a lamp gave goes with it: one chimney of six takes a sixth.
func _darken(thing: Dictionary, pieces: Array, at: Vector3) -> void:
	var lamps: int = 0
	for i in pieces.size():
		if str(pieces[i]["name"]) in ["LampGlass", "lamp_glass", "RS_Lamp"] and not thing["gone"].has(i):
			lamps += 1
	var near: OmniLight3D = null
	for node in _town.get_parent().find_children("*", "OmniLight3D", true, false):
		var light: OmniLight3D = node
		if light.visible and light.global_position.distance_to(at) < LAMP_REACH and (near == null or light.global_position.distance_to(at) < near.global_position.distance_to(at)):
			near = light
	if near != null:
		near.light_energy *= 1.0 - 1.0 / maxf(1.0, float(lamps))
		near.visible = near.light_energy > 0.02


func _drop_pieces(thing: Dictionary, out: Dictionary) -> void:
	(thing["gone"] as Dictionary).merge(out)
	broken += out.size()
	_redraw(thing)


func _redraw(thing: Dictionary) -> void:
	var mi: MeshInstance3D = thing["mi"]
	var keep: Array = range((PIECES.of(thing["mesh"])["pieces"] as Array).size()).filter(func(i: int) -> bool: return not thing["gone"].has(i))
	if thing["copy"] == null:
		var looks: Array = []
		for s in (thing["mesh"] as Mesh).get_surface_count():
			looks.append(mi.get_surface_override_material(s))
		thing["copy"] = looks
	mi.mesh = PIECES.build(thing["mesh"], keep)
	_dress(mi, thing["copy"])


static func _dress(mi: MeshInstance3D, looks: Array) -> void:
	for k in mi.mesh.get_surface_count():
		var look: Material = looks[int((mi.mesh as ArrayMesh).surface_get_name(k))]
		if look != null:
			mi.set_surface_override_material(k, look)


## It comes apart, and what stood on it comes down with it.
func _collapse(thing: Dictionary, at: Vector3, dir: Vector3, fx: Node3D, floor_y: float) -> void:
	var box: AABB = thing["box"]
	var pieces: Array = PIECES.of(thing["mesh"])["pieces"]
	var left: Array = range(pieces.size()).filter(func(i: int) -> bool: return not thing["gone"].has(i))
	left.sort_custom(func(a: int, b: int) -> bool: return (pieces[a]["box"] as AABB).size.length() > (pieces[b]["box"] as AABB).size.length())
	var stands_at: float = box.position.y + 0.02
	_fly(thing, left.slice(0, FLIES_MOST), at, dir, 2.2, stands_at)
	for k in 3:
		IMPACTS._splinters(fx, box.get_center() + Vector3(0, (k - 1) * box.size.y * 0.25, 0), dir * 0.4 + Vector3.UP * 0.6, 8, 1.4)
	collapsed += 1
	broken += left.size()
	_take_away(thing)
	for other in things:
		var on: AABB = other["box"]
		if other["down"] or is_same(other, thing) or not box.grow(0.03).encloses(AABB(Vector3(on.position.x, box.position.y, on.position.z), Vector3(on.size.x, 0.1, on.size.z))):
			continue
		if on.position.y < box.end.y - 0.12 or on.position.y > box.end.y + 0.12:
			continue
		_shatter_burst(fx, on.get_center(), dir, 1.4)
		_spill(fx, on.get_center(), stands_at, Color(0.34, 0.16, 0.04))
		if other["mesh"] != null:
			_fly(other, range(mini(8, (PIECES.of(other["mesh"])["pieces"] as Array).size())), on.get_center(), dir, 1.2, stands_at)
		_take_away(other)
		_note(other)


## Out of the town: not drawn, and nothing walks round it any more.
func _take_away(thing: Dictionary) -> void:
	thing["down"] = true
	(thing["mi"] as Node3D).visible = false
	var box: AABB = thing["box"]
	var ground := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
	if int(thing["hp"]) == 0:
		return
	Ep2TownSolids.take_out(ground)
	for i in range(_props.size() - 1, -1, -1):
		if ground.grow(0.05).has_point(_props[i][0]) and float(_props[i][1]) < maxf(ground.size.x, ground.size.y) * 0.8:
			_props.remove_at(i)


func _fly(thing: Dictionary, which: Array, at: Vector3, dir: Vector3, speed: float, floor_y: float) -> void:
	var mi: MeshInstance3D = thing["mi"]
	var pieces: Array = PIECES.of(thing["mesh"])["pieces"]
	var looks: Array = thing["copy"] if thing["copy"] != null else range((thing["mesh"] as Mesh).get_surface_count()).map(func(s: int) -> Material: return mi.get_surface_override_material(s))
	for i in which:
		var box: AABB = pieces[i]["box"]
		var bit := MeshInstance3D.new()
		bit.name = "Broken"
		bit.mesh = PIECES.build(thing["mesh"], [i], box.get_center())
		_dress(bit, looks)
		for k in bit.mesh.get_surface_count():
			bit.set_surface_override_material(k, _both_sides(bit.get_active_material(k)))
		add_child(bit)
		bit.global_transform = mi.global_transform * Transform3D(Basis.IDENTITY, box.get_center())
		var off: Vector3 = bit.global_position - at
		var push: Vector3 = (dir * 0.7 + off.normalized() * 0.5 + Vector3(randf_range(-0.3, 0.3), randf_range(0.3, 0.9), randf_range(-0.3, 0.3))) * speed * randf_range(0.5, 1.0)
		var size: Vector3 = box.size * mi.global_basis.get_scale()
		var thin: int = size.min_axis_index()
		_flying.append({"node": bit, "v": push, "axis": Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized(), "spin": randf_range(-9.0, 9.0),
			"floor": floor_y, "thin": thin, "half": size[thin] * 0.5, "down": false})


static var _bare: Dictionary = {}              # material id -> the same, seen from both sides

static func _both_sides(look: Material) -> Material:
	if not look is BaseMaterial3D or (look as BaseMaterial3D).cull_mode == BaseMaterial3D.CULL_DISABLED:
		return look
	var id: int = look.get_instance_id()
	if not _bare.has(id):
		var m: BaseMaterial3D = look.duplicate()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_bare[id] = m
	return _bare[id]


## Moves what is in the air. The law steps it, so a headless run and the game share one clock.
func step(delta: float) -> void:
	for i in range(_flying.size() - 1, -1, -1):
		var f: Dictionary = _flying[i]
		var bit: MeshInstance3D = f["node"]
		if not is_instance_valid(bit):
			_flying.remove_at(i)
			continue
		var v: Vector3 = f["v"]
		v.y -= 9.8 * delta
		var p: Vector3 = bit.global_position + v * delta
		var flat := Vector2(p.x, p.z)
		var clear: Vector2 = Ep2GoldTown.collide(flat, 0.06, _walls, [])
		if clear.distance_squared_to(flat) > 1e-8:          # a wall stops it
			p.x = clear.x
			p.z = clear.y
			v.x *= -0.2
			v.z *= -0.2
		var lies: float = _floor_under(p, float(f["floor"])) + float(f["half"]) + 0.004
		if p.y <= lies and v.y < 0.0:
			p.y = lies
			v = Vector3(v.x * 0.55, -v.y * 0.28 if absf(v.y) > 0.9 else 0.0, v.z * 0.55)
			f["spin"] = float(f["spin"]) * 0.45
			f["down"] = true
		f["v"] = v
		bit.global_position = p
		if not f["down"]:
			bit.global_rotate(f["axis"], float(f["spin"]) * delta)
		else:                                              # it settles on its flat side
			var flat_side: Vector3 = bit.global_basis[int(f["thin"])].normalized()
			var up: Vector3 = Vector3.UP if flat_side.y >= 0.0 else Vector3.DOWN
			var turn: Vector3 = flat_side.cross(up)
			if turn.length() > 0.01:
				bit.global_rotate(turn.normalized(), minf(flat_side.angle_to(up), 9.0 * delta))
			elif v.length() < 0.25:
				_flying.remove_at(i)
				_lying.append(bit)
				while _lying.size() > LYING_MOST:
					var old: Node = _lying.pop_front()
					if is_instance_valid(old): old.queue_free()


## Downstairs the floor is the town's own there (boards, a porch, the street); upstairs it is the one he stands on.
static func _floor_under(p: Vector3, upstairs: float) -> float:
	return upstairs if upstairs > UPSTAIRS else Ep2GoldTown.ground_y(p)


func in_the_air() -> int:
	return _flying.size()


func _shatter_burst(fx: Node3D, at: Vector3, dir: Vector3, size: float) -> void:
	var p := CPUParticles3D.new()
	p.name = "GlassBurst"
	p.amount = int(18 * size)
	p.lifetime = 0.8
	p.one_shot = true
	p.explosiveness = 1.0
	p.emitting = false
	p.direction = (dir * 0.5 + Vector3.UP * 0.6).normalized()
	p.spread = 65.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.9
	p.gravity = Vector3(0, -8.5, 0)
	p.scale_amount_min = 0.5 * size
	p.scale_amount_max = 1.4 * size
	p.particle_flag_align_y = true
	var mesh := PrismMesh.new()
	mesh.size = Vector3(0.016, 0.028, 0.003)
	if _shard == null:
		_shard = StandardMaterial3D.new()
		_shard.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shard.albedo_color = Color(0.78, 0.90, 0.88, 0.72)
		_shard.roughness = 0.05
		_shard.metallic_specular = 1.0
	mesh.material = _shard
	p.mesh = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(p)
	p.global_position = at
	p.emitting = true
	if p.is_inside_tree():
		p.get_tree().create_timer(1.3, false).timeout.connect(func() -> void:
			if is_instance_valid(p): p.queue_free())


static var _shard: StandardMaterial3D = null


## What was in it: a splash, and a wet patch spreading on the floor below.
func _spill(fx: Node3D, at: Vector3, floor_y: float, colour: Color) -> void:
	var patch: Node3D = Ep2BloodFx.pool(fx, Vector3(at.x, _floor_under(at, floor_y), at.z), randf_range(0.16, 0.26), 1.4)
	patch.name = "Spilt"
	var look: StandardMaterial3D = (patch as MeshInstance3D).material_override.duplicate()
	look.albedo_color = Color(colour, 0.62)
	(patch as MeshInstance3D).material_override = look
