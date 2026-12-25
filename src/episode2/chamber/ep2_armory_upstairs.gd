class_name Ep2ArmoryUpstairs
extends Node3D
## The Armory's stair and upstairs showroom: the way up for Lil Blunt, the floor and walls he meets there, and one bay for each weapon in
## Ep2ArmoryState.SHOP, with its name and price. He looks here and buys at Rich's counter. Numbers in step with build_armory2.py.
const FLOOR_UP := 3.8
const STAIR_X := Vector2(3.15, 4.84)
const STAIR_Z := Vector2(-8.0, -1.3)                 # top, foot
const RISERS := 24
const STEP := Vector2((STAIR_Z.y - STAIR_Z.x) / float(RISERS), FLOOR_UP / float(RISERS))      # going, rise
const RAIL_X := -2.6                                 # the left gallery's rail
const BOW := "res://src/episode2/extras/bow/display_bow.glb"
const HANG_Y := 1.55                                 # a gun's middle over the boards, at his eye; a tall one hangs lower, under its plate
const UNDER_PLATE := 1.93
const LENGTH := Vector2(0.55, 1.24)                  # the least and the most a gun measures in its bay
const LAMPS := [Vector3(-0.9, 6.3, -9.7), Vector3(-3.3, 6.3, -3.9)]

const YOURS := "YOURS"
var level: int = 0
var shown: Dictionary = {}                           # SHOP id -> its bay (Node3D: "Gun", "Plate")
var _xf: Transform3D = Transform3D.IDENTITY
var _inv: Transform3D = Transform3D.IDENTITY
var _walls: Array = []
var _ground_walls: Array = []


## The weapons on Rich's list, in his order: everything he sells that is a gun or a bow.
static func weapons() -> Array:
	return Ep2ArmoryState.SHOP.filter(func(row: Dictionary) -> bool: return row.id == "sniper" or Ep2ArmoryState.SHOP_GUNS.has(row.id))


static func build(parent: Node3D) -> Ep2ArmoryUpstairs:
	if Ep2GoldTown.armory_shows.is_empty(): return null
	var u := Ep2ArmoryUpstairs.new()
	u.name = "ArmoryUpstairs"
	u._xf = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Armory"))
	u._inv = u._xf.affine_inverse()
	u.transform = u._xf
	parent.add_child(u)
	u._build_walls()
	var rows: Array = weapons()
	for i in mini(rows.size(), Ep2GoldTown.armory_shows.size()): u._hang(rows[i], Ep2GoldTown.armory_shows[i])
	u._way_up()
	for at in LAMPS:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.80, 0.56)
		l.light_energy = 1.5
		l.omni_range = 6.5
		l.distance_fade_enabled = true
		l.distance_fade_begin = 22.0
		l.distance_fade_length = 6.0
		l.position = at
		u.add_child(l)
	return u


## The clean, hands-free model the counter's own tabs show, laid broadside: its length across the bay.
static func display_model(id: String) -> Node3D:
	var path: String = BOW if id == Ep2ArmoryState.BOW else ""
	var yaw: float = 0.0
	for tab in Ep2ArmoryShop.WEAPON_TABS:
		if path == "" and tab.row == id and not str(tab.key).ends_with("_held"):
			path = tab.model
			yaw = tab.yaw
	if path == "" or not ResourceLoader.exists(path): return null
	var turned := Node3D.new()
	var gun: Node3D = (load(path) as PackedScene).instantiate() as Node3D
	gun.rotation.y = yaw
	turned.add_child(gun)
	var box: AABB = Ep2ArmoryShop._bounds(turned)
	if box.size.z > box.size.x: gun.rotation.y += PI * 0.5
	Ep2ArmoryRacks.make_solid(turned)
	return turned


func _hang(row: Dictionary, at: Transform3D) -> void:
	var bay := Node3D.new()
	bay.name = "Bay_" + str(row.id)
	bay.transform = at
	add_child(bay)
	var gun: Node3D = display_model(row.id)
	if gun != null:
		var box: AABB = Ep2ArmoryShop._bounds(gun)
		var longest: float = maxf(box.size.x, box.size.y)
		var k: float = clampf(longest, LENGTH.x, LENGTH.y) / longest
		var holder := Node3D.new()
		holder.name = "Gun"
		holder.scale = Vector3.ONE * k
		holder.position = Vector3(0, minf(HANG_Y, UNDER_PLATE - box.size.y * k * 0.5), 0.12 + box.size.z * k * 0.5)
		gun.position = -box.get_center()
		holder.add_child(gun)
		bay.add_child(holder)
		for mi in holder.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).visibility_range_end = 26.0
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plate: Label3D = _text(str(row.name), 0.90, 0.115, Vector3(0, 2.25, 0.092))
	plate.name = "Plate"
	bay.add_child(plate)
	var price: Label3D = _text(price_words(int(row.price)), 0.90, 0.10, Vector3(0, 2.11, 0.092))
	price.name = "Price"
	price.modulate = Color("7a2413")
	bay.add_child(price)
	shown[row.id] = bay


## What a plate says for a price in BTC (Rich takes WBTC one for one).
static func price_words(btc: int) -> String:
	return "%d BTC OR WBTC" % btc


## Every plate as the counter would answer now: his own guns are marked as his, the rest carry the price he would pay.
func refresh(armory_state: Ep2ArmoryState) -> void:
	for id in shown:
		var gun: String = Ep2ArmoryState.BUFF if id == Ep2ArmoryState.SHARPS_ITEM else str(id)
		var his: bool = armory_state != null and armory_state.owns(gun) and not armory_state.is_held(gun)
		var plate: Label3D = shown[id].get_node("Price")
		var words: String = YOURS if his else price_words(int(Ep2ArmoryState.shop_item(id)["price"]))
		if plate.text != words:
			plate.text = words
			plate.pixel_size = _pixel(words, 0.90, 0.10)


static func _pixel(words: String, wide: float, tall: float) -> float:
	return minf(tall / 72.0, wide / ThemeDB.fallback_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x)


## Painted lettering `tall` metres high, narrowed to fit `wide`.
static func _text(words: String, wide: float, tall: float, at: Vector3, ink: Color = Color("2a1810")) -> Label3D:
	var l := Label3D.new()
	l.text = words
	l.font_size = 72
	l.pixel_size = _pixel(words, wide, tall)
	l.outline_size = 0
	l.modulate = ink
	l.position = at
	l.visibility_range_end = 26.0
	return l


func _way_up() -> void:
	for i in Ep2GoldTown.armory_way_up.size():          # on the gallery's edge, straight ahead of the door, and on the stair's own post
		var board := Node3D.new()
		board.name = "WayUp%d" % i
		board.transform = Ep2GoldTown.armory_way_up[i]
		add_child(board)
		var wide: float = 1.9 if i == 0 else 1.04
		board.add_child(_text("SHOWROOM UPSTAIRS  >" if i == 0 else "SHOWROOM UPSTAIRS", wide, 0.22 if i == 0 else 0.15, Vector3(0, 0.08, 0.035), Color("f0d9a0")))
		board.add_child(_text("EVERY GUN RICH SELLS", wide * 0.86, 0.12 if i == 0 else 0.085, Vector3(0, -0.10, 0.035), Color("f0d9a0")))


# --- the floor and the walls -----------------------------------------------------------------------------------------------------

func _seg(a: Vector2, b: Vector2) -> Array:
	var wa: Vector3 = _xf * Vector3(a.x, 0, a.y)
	var wb: Vector3 = _xf * Vector3(b.x, 0, b.y)
	return [Vector2(wa.x, wa.z), Vector2(wb.x, wb.z)]


func _build_walls() -> void:
	var side: Array = _seg(Vector2(STAIR_X.x, STAIR_Z.y), Vector2(STAIR_X.x, STAIR_Z.x))
	_ground_walls = [side, _seg(Vector2(STAIR_X.x, STAIR_Z.x), Vector2(STAIR_X.y, STAIR_Z.x))]
	_walls = [side, _seg(Vector2(STAIR_X.y, 0.0), Vector2(STAIR_X.y, -11.84)),
		_seg(Vector2(RAIL_X, STAIR_Z.x), Vector2(STAIR_X.x, STAIR_Z.x)), _seg(Vector2(RAIL_X, STAIR_Z.x), Vector2(RAIL_X, -0.16)),
		_seg(Vector2(-4.84, -0.16), Vector2(RAIL_X, -0.16)), _seg(Vector2(-4.55, -0.16), Vector2(-4.55, -11.84)), _seg(Vector2(-4.84, -11.55), Vector2(4.84, -11.55))]
	_walls.append_array(Ep2GoldTown._blocks_to_walls(Ep2GoldTown.armory_up_blocks, _xf))


func on_stair(world: Vector3) -> bool:
	var l: Vector3 = _inv * world
	return l.x > STAIR_X.x and l.x < STAIR_X.y and l.z < STAIR_Z.y and l.z > STAIR_Z.x


func inside(world: Vector3) -> bool:
	var l: Vector3 = _inv * world
	return absf(l.x) < 4.9 and l.z < 0.0 and l.z > -12.0


## Follows the stair's pitch through the middle of each tread: from the shop floor at the first riser to the boards at the last.
static func stair_y(local_z: float) -> float:
	var treads: float = (STAIR_Z.y - local_z) / STEP.x
	return clampf(treads + minf(treads, 0.5), 0.0, float(RISERS)) * STEP.y


## What his boots stand on at `world`; also settles which storey he is on.
func floor_y(world: Vector3) -> float:
	if on_stair(world):
		var y: float = stair_y((_inv * world).z)
		level = 1 if y > FLOOR_UP * 0.5 else 0
		return y
	if level == 1 and inside(world): return FLOOR_UP
	level = 0
	return 0.0


## True while the upper storey's walls are the ones he meets (the shop floor's furniture stands under the stair and the galleries).
func owns(world: Vector3) -> bool:
	return on_stair(world) or (level == 1 and inside(world))


func collide(p: Vector3, r: float = 0.3) -> Vector3:
	var c: Vector2 = Ep2GoldTown.collide(Vector2(p.x, p.z), r, _walls if owns(p) else _ground_walls, [])
	return Vector3(c.x, p.y, c.y)
