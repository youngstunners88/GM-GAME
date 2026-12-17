class_name Ep2GoldTown
extends RefCounted
## THE GOLDMINE TOWN (founder lock 2026-10-14, PROMPT_EPISODE2_SURFACE_TO_TOWN_DRAW_SPEC.md; look: skill ep2-gold-rush-town, target
## artifacts/episode2-gold-mine/references/founder_2026-10-13_town/goldmine_town_target.jpg + the Muapi street still
## artifacts/episode2-gold-mine/references/fort_knox_prep/town_street/hero.jpg).
##
## ONE layout, built by BOTH the bear woods (you see the town and Fort Knox grow out of the desert as the quad comes down the road, and
## Bull drops you in its street) and the town chamber (where you walk in), at the SAME world coordinates - so the hand-over between the
## two rooms is a single invisible cut (skill ep2-no-blackouts).
##
## The street runs along +z from TOWN_Z, centred on x = 0, fronts at x = +-STREET_HALF. Buildings come from the Blender town kit
## (tools/ep2_blender/build_town_kit.py); their origin is the middle of the front edge, the front faces local +Z. Signs are painted
## textures (tools/ep2_forge/paint_town_signs.py) hung on each building's SignAnchor_<WORD>. No sign for the protocol Episode 2 bans (ep2-fort-knox-arc rule 4).

const KIT := "res://src/episode2/assets/town/town_kit.glb"
const TEX_DIR := "res://src/episode2/assets/town/"
const BARREL := "res://src/episode2/assets/mine_lift/mine_barrel.glb"
const CRATE := "res://src/episode2/assets/mine_lift/mine_crate.glb"
const ROCK := "res://src/episode2/assets/woods/woods_rock.glb"
const PLANK_TEX := "res://src/episode2/assets/mine_lift/tex_lift_planks.jpg"
const TIMBER_TEX := "res://src/episode2/assets/textures/tex_timber.jpg"
const SALOON_LADDER := preload("res://src/episode2/chamber/ep2_saloon_ladder.gd")
const TOWN_Z := 1400.0
const STREET_HALF := 9.0
const DROP_POINT := Vector3(0.0, 0.0, 1403.0)        # where the quad stops and Lil Blunt hops off
const FORT_POS := Vector3(34.0, 0.0, 1610.0)          # Fort Knox on its rock hill beyond the town (FORT_HILL_H up)
const FORT_HILL_H := 20.0
## L6 (FIX THE SHIT 6, founder 2026-12-17: "Fort Knox is leaning over the edge of its foundation"): the kit's fort (gate at its origin,
## turned PI) covers x -26.5..26.5, z -3.5..34.5 round FORT_POS, centre z +15.5, but the plateau was a 30 m-top cylinder centred at
## z -6: its back towers and side walls hung 10-18 m out over the slope. The plateau now stands under the fort's footprint, its top
## (a 14-sided polygon: inner radius 0.975 R) at least 2 m beyond every wall corner. tests/ep2_fix6_test.gd measures the corners.
const FORT_FOOTPRINT := Rect2(-26.5, -3.5, 53.0, 38.0)          # x, z round FORT_POS, the turned kit's towers included
const FORT_PLATEAU_OFFSET := Vector3(0.0, 0.0, 15.5)            # the footprint's centre
const FORT_PLATEAU_TOP_R := 37.0
const FORT_PLATEAU_BOTTOM_R := 53.0
const FORT_PLATEAU_SIDES := 14
## The river and the railway behind the town (founder 2026-10-18; Ep2TownLife): both run along x between the church (z 1478) and
## the foot of Fort Knox's hill (z ~1558). The walkable town ends at z 1495, so they are scenery, never an obstacle.
const RIVER_Z := 1522.0
const RIVER_W := 22.0
const TRACK_Z := 1546.0

## [kit piece, x of the front plane, z of the front centre, faces the street from the left (+1) / right (-1) / along -z (0)]
const LAYOUT: Array = [
	["Bldg_Certificates", -STREET_HALF, 1412.0, 1], ["Bldg_A", -STREET_HALF, 1421.5, 1], ["Bldg_B", -STREET_HALF, 1430.0, 1],
	["Bldg_C", -STREET_HALF, 1438.5, 1], ["Bldg_E", -STREET_HALF, 1447.0, 1],
	["Bldg_Saloon", STREET_HALF, 1414.0, -1], ["Bldg_Treasury", STREET_HALF, 1426.5, -1], ["Bldg_D", STREET_HALF, 1437.5, -1],
	["Bldg_F", STREET_HALF, 1447.0, -1],
	["Church", 0.0, 1478.0, 0],
	["Bldg_Armory", -20.0, 1468.0, 0],   # Rich & Utah's shop: down a side lane off the left row, set back off the Main Street sightline
	# the jailhouse (founder lock 2026-10-20): Sheriff / Certificates side, out at the south edge of town west of the road - ~26 m from
	# Main Street, not on it. Streamed (Ep2Extras.JAIL); where the extras are not mounted nothing is drawn and the story skips it.
	["Bldg_Jail", -26.0, 1399.0, 1],
]
## Kit piece -> [width, depth, door half-width (0 = shut), door open]
const FOOTPRINT: Dictionary = {
	"Bldg_Certificates": [8.0, 9.0, 0.75], "Bldg_Saloon": [12.0, 12.0, 0.95], "Bldg_Treasury": [10.0, 12.0, 0.0], "Bldg_A": [7.0, 8.0, 0.75],
	"Bldg_B": [8.0, 9.0, 0.75], "Bldg_C": [6.0, 8.0, 0.75], "Bldg_D": [9.0, 9.0, 0.0], "Bldg_E": [7.0, 8.0, 0.0], "Bldg_F": [8.0, 9.0, 0.75],
	"Church": [8.0, 14.0, 0.0],
	"Bldg_Armory": [8.0, 9.0, 0.7],
	"Bldg_Armory2": [10.0, 12.0, 1.0],      # the two-storey Armory (streamed extras): double door 2 m wide
	"Bldg_Jail": [7.4, 8.6, 0.75],          # the jailhouse (streamed extras): 1.5 m plank door
}

## THE WALK-IN SHOPS (founder 2026-10-24: "the interiors of the buildings in the town ... aren't detailed enough ... people ... entering the
## stores and leaving. buying things"). The general store, the hotel and the assay office open their doors and are furnished
## (tools/ep2_blender/build_town_kit.py Gen_* / Hotel_* / Assay_*) - in the STREAMED kit only: the shipped fallback kit still has their
## doors shut, so their walls stay closed until town_kit2 is drawn (kit_v2).
## shop -> its kit piece; [trade name, counter offset in the building's local frame (the customer stands at the counter's CustomerSpot)]
const WALKIN_SHOPS: Dictionary = {"Bldg_A": ["general", Vector3(1.2, 0.0, -4.0)], "Bldg_B": ["hotel", Vector3(-1.4, 0.0, -5.4)],
	"Bldg_C": ["assay", Vector3(0.0, 0.0, -3.8)], "Bldg_Saloon": ["saloon", Vector3(-1.0, 0.0, -9.0)]}
## The shops that only open with the streamed kit (the saloon is always open: the story walks in through its batwings).
## FIX THE SHIT 4 J4: Bldg_F is the Grand Hotel (Ep2GrandHotel) - open, like these, only in the streamed kit (the fallback is the shut RESERVE).
const KIT2_SHOPS := ["Bldg_A", "Bldg_B", "Bldg_C", "Bldg_F"]
## THE SALOON'S DRINKERS (founder 2026-10-24: "sitting and drinking in the saloon as well as the balcony above"). Table chairs (the same
## three tables _furnish sets, three chairs each) and two chairs on the balcony; skill ep2-saloon-drinkers. Saloon-local positions.
const SALOON_TABLES: Array = [Vector3(-3.2, 0.0, -3.6), Vector3(3.6, 0.0, -3.0), Vector3(3.8, 0.0, -6.8)]
const BALCONY_Y := 3.98                      # the balcony's plank top (build_town_kit.py building(balcony=True))
## The regulars STAND at the rail (a seated head is below the 1.3 m rail: from the street you would see nobody); chairs behind them.
const BALCONY_SEATS: Array = [Vector3(-2.3, 0.0, 1.2), Vector3(-1.0, 0.0, 1.2)]
const BALCONY_CHAIRS: Array = [Vector3(-2.6, 0.0, 0.45), Vector3(-0.7, 0.0, 0.45)]
const BALCONY_TABLE := Vector3(-1.65, 0.0, 0.45)


## Every place a drinker can take: [{"kind": "table" | "bar" | "balcony", "pos": world floor point (the chair / the spot at the bar),
## "face": world point to look at, "y": floor height, "approach": where the walk in ends (a step behind the chair), "route": world
## points from just inside the door to "approach" (down the aisle, never through a table or a neighbour)}]. Only the aisle-side chair
## of each table is used, so whoever walks in or out passes nobody seated; the bar places are 1.4 m apart, walked to along a row 0.75 m
## in front of them. Empty when the saloon is not in the layout.
const BAR_SPOTS := [-3.6, -2.2, -0.8, 0.6]         # saloon-local x of the places at the bar
const BAR_Z := -8.15                               # standing at the bar (its front is at z -8.6)
const BAR_ROW_Z := -7.4                            # the walking row in front of the drinkers there
## Porch floor height (kit porch(): planks 0.22 thick centred at 0.33) and its depth / steps, for anyone walking in or out.
const PORCH_Y := 0.44
const PORCH_DEPTH := 2.6


static func _saloon_w(p: Vector3) -> Vector3:
	return local_to_world("Bldg_Saloon", p)


static func saloon_seats() -> Array:
	var out: Array = []
	if entry("Bldg_Saloon").is_empty():
		return out
	for tp in SALOON_TABLES:
		var best: Vector3 = Vector3.ZERO
		var best_x: float = INF
		for k in 3:
			var a: float = float(k) * TAU / 3.0 + (tp as Vector3).x
			var p: Vector3 = tp + Vector3(sin(a), 0, cos(a)) * 0.95
			if absf(p.x) < best_x:
				best_x = absf(p.x)
				best = p
		var approach: Vector3 = best + (best - (tp as Vector3)).normalized() * 0.45
		# down the aisle, never further back than the bar's walking row (a back table's chair is reached along that row, 0.75 m
		# clear of anyone standing at the bar), then across to the chair
		var row_z: float = maxf(approach.z, BAR_ROW_Z)
		out.append({"kind": "table", "pos": _saloon_w(best), "face": _saloon_w(tp), "y": 0.06, "approach": _saloon_w(approach),
			"route": [_saloon_w(Vector3(0.0, 0.0, row_z)), _saloon_w(Vector3(approach.x, 0.0, row_z)), _saloon_w(approach)]})
	for bx in BAR_SPOTS:
		var spot := Vector3(float(bx), 0.0, BAR_Z)
		out.append({"kind": "bar", "pos": _saloon_w(spot), "face": _saloon_w(Vector3(float(bx), 1.0, -9.0)), "y": 0.06, "approach": _saloon_w(spot),
			"route": [_saloon_w(Vector3(0.0, 0.0, BAR_ROW_Z)), _saloon_w(Vector3(float(bx), 0.0, BAR_ROW_Z)), _saloon_w(spot)]})
	for bs in BALCONY_SEATS:
		out.append({"kind": "balcony", "pos": _saloon_w(bs), "face": _saloon_w((bs as Vector3) + Vector3(0, 0, 3.0)), "y": BALCONY_Y,
			"approach": _saloon_w(bs), "route": []})
	return out


static func _balcony_furniture(root: Node3D, kit: Node3D) -> void:
	if entry("Bldg_Saloon").is_empty():
		return
	var chair: Node3D = kit.find_child("Bar_Chair", true, false) as Node3D
	var table: Node3D = kit.find_child("Bar_Table", true, false) as Node3D
	var xf: Transform3D = building_xform(entry("Bldg_Saloon"))
	if chair != null:
		for bs in BALCONY_CHAIRS:                    # the CAD bentwood chairs (the kit's box chair until the streamed pack is mounted)
			_cad_piece(root, "Twn_Chair", xf * Transform3D(Basis(Vector3.UP, PI), (bs as Vector3) + Vector3(0, BALCONY_Y, 0)), chair).name = "BalconyChair"
	if table != null:
		_cad_piece(root, "Twn_Table", xf * Transform3D(Basis().scaled(Vector3(0.7, 1.0, 0.7)), BALCONY_TABLE + Vector3(0, BALCONY_Y, 0)),
			table).name = "BalconyTable"


## One CAD furniture piece (Ep2KitProps, Twn_*) at `xf`, the kit's old piece `src` standing in until the streamed pack is mounted.
## `saloon` = one of the saloon's own pieces (its stand-in gets the _texture_dark_wood call it always had). Returns the holder.
static func _cad_piece(root: Node3D, prop: String, xf: Transform3D, src: Node3D, saloon: bool = false) -> Node3D:
	var stand_in := func(h: Node3D) -> void:
		if src == null:
			return
		var n: Node3D = src.duplicate() as Node3D
		n.transform = Transform3D.IDENTITY
		h.add_child(n)
		if saloon:
			_texture_dark_wood(n)              # the saloon's kit pieces in real grain, as they were
	return Ep2KitProps.place(root, prop, xf, Transform3D.IDENTITY, stand_in, false, TOWN_TONE)


## The rooms' new detail (ROOM_DETAIL) and the hanging lamps (HANGING), CAD only. Floor pieces add their footprint to `props`.
static func _room_detail(root: Node3D, props: Array) -> void:
	for d in ROOM_DETAIL:
		var piece: String = str(d[0])
		if entry(piece).is_empty() or (piece == "Bldg_Jail" and not jail_v1) or (piece == "Bldg_Armory" and not armory_v2):
			continue
		var lean: float = float(d[5]) if (d as Array).size() > 5 else 0.0
		var pos: Vector3 = d[2]
		if pos.y == 0.0:
			pos.y = float(ROOM_FLOOR.get(piece, KIT_FLOOR))         # on the boards, not in them
		var xf: Transform3D = building_xform(entry(piece)) * Transform3D(Basis(Vector3.UP, float(d[3])) * Basis(Vector3.BACK, lean), pos)
		var h: Node3D = Ep2KitProps.place(root, str(d[1]), xf, Transform3D.IDENTITY, Callable(), false, TOWN_TONE)
		h.name = str(d[1]).replace("Twn_", "Prop_").replace("Kit_", "Prop_") + "_" + piece
		var fp: Vector2 = d[4]
		if fp != Vector2.ZERO:
			props.append_array(_footprint_circles(xf, fp))
		if str(d[1]) == "Twn_GunBoard":              # six CAD Colts on its pegs, barrels along the board, the left side out
			for row in 2:
				for col in 3:
					var gb := Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))
					Ep2KitProps.place(h, "Kit_Revolver", Transform3D(gb, Vector3(-0.38 + float(col) * 0.36, 0.165 - float(row) * 0.34, 0.049)))
		if str(d[1]) == "Twn_Clock":                 # the regulator's pendulum swings (its own piece, on its pivot)
			var sw := Ep2Pendulum.new()
			sw.name = "Pendulum_" + piece
			sw.transform = xf * Transform3D(Basis.IDENTITY, CLOCK_PIVOT)
			root.add_child(sw, true)
			Ep2KitProps.place(sw, "Twn_ClockPendulum", Transform3D.IDENTITY)
	for hg in HANGING:
		var piece: String = str(hg[0])
		if entry(piece).is_empty():
			continue
		var light: Vector3 = hg[2]
		var top_local := Vector3(light.x, light.y + float(hg[3]), light.z)
		var at: Vector3 = local_to_world(piece, top_local)
		var h: Node3D = Ep2KitProps.place(root, str(hg[1]), Transform3D(building_xform(entry(piece)).basis, at), Transform3D.IDENTITY, Callable(),
			false, TOWN_TONE)
		h.name = str(hg[1]).replace("Twn_", "Prop_") + "_" + piece
		var top_w: Vector3 = local_to_world(piece, Vector3(light.x, CEILING_Y, light.z))
		if str(hg[1]) == "Twn_Chandelier":
			Ep2KitProps.chain(root, top_w, top_w.y - at.y, 1.4)      # the wheel's heavy chain
		else:
			_hanger_rod(root, top_w, top_w.y - at.y)                   # a harp lamp's slim rod and its ceiling canopy


## A footprint (width across the prop's x, depth along its z) placed by `xf` -> walk circles along its long side.
static func _footprint_circles(xf: Transform3D, fp: Vector2) -> Array:
	var out: Array = []
	var long_x: bool = fp.x >= fp.y
	var length: float = maxf(fp.x, fp.y)
	var r: float = minf(fp.x, fp.y) * 0.5 + 0.05
	var n: int = maxi(1, int(ceil(length / (r * 2.0))))
	for i in n:
		var t: float = (float(i) + 0.5) / float(n) - 0.5
		var lp := Vector3(t * length, 0.0, 0.0) if long_x else Vector3(0.0, 0.0, t * length)
		var w: Vector3 = xf * lp
		out.append([Vector2(w.x, w.z), r])
	return out


## A lamp's suspension: a slim iron rod down from a small ceiling canopy.
static func _hanger_rod(root: Node3D, top_w: Vector3, length: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.20, 0.19, 0.17)
	mat.roughness = 0.6
	mat.metallic = 0.3
	var rod := MeshInstance3D.new()
	rod.name = "LampRod"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.007
	cm.bottom_radius = 0.007
	cm.height = maxf(0.05, length)
	cm.radial_segments = 6
	cm.rings = 1
	rod.mesh = cm
	rod.material_override = mat
	rod.position = top_w - Vector3(0.0, length * 0.5, 0.0)
	root.add_child(rod, true)
	var can := MeshInstance3D.new()
	can.name = "LampCanopy"
	var cc := CylinderMesh.new()
	cc.top_radius = 0.05
	cc.bottom_radius = 0.07
	cc.height = 0.04
	cc.radial_segments = 12
	can.mesh = cc
	can.material_override = mat
	can.position = top_w - Vector3(0.0, 0.02, 0.0)
	root.add_child(can, true)


## Where a customer goes for each walk-in shop, in world space: "out" (the street, past the porch steps), "door" (just inside the doorway),
## "counter" (at the counter's front) and "face" (the shopkeeper's side, to look at). {} when the shop is not open (fallback kit).
static func shop_spots(piece: String) -> Dictionary:
	if not kit_v2 or not WALKIN_SHOPS.has(piece) or entry(piece).is_empty():
		return {}
	var c: Vector3 = WALKIN_SHOPS[piece][1]
	return {"out": local_to_world(piece, Vector3(0.0, 0.0, PORCH_DEPTH + 1.1)), "porch": local_to_world(piece, Vector3(0.0, 0.0, 1.0)),
		"door": local_to_world(piece, Vector3(0.0, 0.0, -0.9)), "counter": local_to_world(piece, c + Vector3(0.0, 0.0, 0.95)),
		"face": local_to_world(piece, c + Vector3(0.0, 0.0, -0.8))}


## Floor height under a world point near a walk-in shop: the porch boards are 0.44 m up (two steps in front), the shop floor is level
## with the street (its plank floor is 0.06). Everyone else stands on y = 0.
static func shop_floor_y(piece: String, world: Vector3) -> float:
	var e: Array = entry(piece)
	if e.is_empty():
		return 0.0
	var l: Vector3 = building_xform(e).affine_inverse() * world
	var half: float = float(FOOTPRINT.get(piece, [8.0, 9.0, 0.0])[0]) * 0.5 + 0.2
	if absf(l.x) > half:
		return 0.0
	if l.z >= 0.0 and l.z <= PORCH_DEPTH:
		return PORCH_Y
	if l.z > PORCH_DEPTH and l.z < PORCH_DEPTH + 0.75:                  # the two steps
		return PORCH_Y * clampf(1.0 - (l.z - PORCH_DEPTH) / 0.75, 0.0, 1.0)
	if l.z < 0.0 and l.z > -float(FOOTPRINT.get(piece, [8.0, 9.0, 0.0])[1]):
		return 0.06
	return 0.0


## The buildings whose kit front carries a porch (build_town_kit.py building(): boards w + 0.4 wide and PORCH_DEPTH deep, two steps 1.8 m wide).
## The trough the road farmer's donkey drinks at: behind the left row, below the Armory yard - clear of the Armory door, the lane Inferno
## and the quad use, the grazing horse, the skiff and the Gatling post. Long side across the cart's line (the donkey comes up to it head on).
const DONKEY_TROUGH := Vector3(-25.5, 0.0, 1456.4)
const REST_BENCHES: Array = [Vector2(-5.2, 1401.0), Vector2(5.2, 1444.2)]
const PORCH_PIECES: Array = ["Bldg_Certificates", "Bldg_Saloon", "Bldg_A", "Bldg_B", "Bldg_C", "Bldg_D", "Bldg_E", "Bldg_F"]
const PORCH_STEP_DEPTH := 0.8
const PORCH_STEP_HALF := 0.9


## What a pair of boots stands on at this world point (founder 2026-11-04: "the way the sheriff stands on the actual platform"): the porch
## boards, the two steps up to them, a room's plank floor, else the street. Everyone in the town stands on this.
static func ground_y(world: Vector3) -> float:
	for piece in PORCH_PIECES:
		var e: Array = entry(str(piece))
		if e.is_empty():
			continue
		var l: Vector3 = building_xform(e).affine_inverse() * world
		var fp: Array = FOOTPRINT.get(str(piece), [8.0, 9.0, 0.0])
		var half: float = float(fp[0]) * 0.5
		if l.z >= PORCH_DEPTH + PORCH_STEP_DEPTH or l.z <= -float(fp[1]) or absf(l.x) > half + 0.2:
			continue
		if l.z < 0.0:
			return 0.06 if absf(l.x) <= half else 0.0     # the room's plank floor
		if l.z <= PORCH_DEPTH:
			return PORCH_Y
		if absf(l.x) <= PORCH_STEP_HALF:
			return PORCH_Y * (1.0 - (l.z - PORCH_DEPTH) / PORCH_STEP_DEPTH)
	return 0.0


## The Colt Gatling's post in the Armory's front yard (founder 2026-10-20, skill ep2-armory-guns), in Bldg_Armory's LOCAL frame (x along the front, +z out
## into the yard). The Armory faces -z (yaw PI), so local +x is world -x: at rest the bore points west over open ground, away from the street. The gun
## is NOT FOR SALE; the plates and bales are the firing yard it is demonstrated on.
const GATLING_POST := Vector3(9.6, 0.0, 1.6)         # beyond the porch's right end and clear of the grazing horse (-27, 1462.5): founder, "dont replace the horses"
const GATLING_BILLBOARD := Vector3(42.0, 3.5, 1.6)  # 4 m square; bottom 1.5 m, behind all existing targets
const GATLING_BILLBOARD_SIZE := Vector2(4.0, 4.0)
const GATLING_STAND_BACK := 1.0
const GATLING_PLATES: Array = [Vector3(17.0, 0.0, 0.4), Vector3(20.5, 0.0, 3.6), Vector3(24.0, 0.0, -0.9), Vector3(27.5, 0.0, 2.4), Vector3(31.0, 0.0, 0.2)]
const GATLING_BALES: Array = [Vector3(36.0, 0.0, 1.6), Vector3(19.0, 0.0, 5.6)]

## The two-storey Armory (founder 2026-10-19, skill ep2-armory-two-story). When the streamed extras are loadable (Ep2Extras), the
## "Bldg_Armory" LAYOUT row draws Bldg_Armory2 + its fit-out instead of the kit's one-storey shop, at the SAME transform - so wherever
## the row is moved, the new building follows. Its GLB also carries the NPC waypoints and walk blockers, read here once per build.
static var armory_v2: bool = false
static var kit_v2: bool = false                # the streamed town kit with real openings is the one drawn
static var armory_spots: Dictionary = {}       # Spot_<name> -> local Vector3 (x along the front, -z inside, y = floor)
static var armory_blocks: Array = []           # [local centre Vector2(x, z), half extents Vector2] of the shop-floor blockers
static var armory_lights: Array = []           # local Vector3 lamp positions
## The jailhouse (streamed extras): drawn when jailhouse.glb is loadable; its Jail_Nav empties give the stand points and the
## cell-block blockers, the same way the Armory's do.
static var jail_v1: bool = false
static var jail_spots: Dictionary = {}
static var jail_blocks: Array = []
static var jail_lights: Array = []
## Where the desert scatter (scrub, rock) keeps clear around the jailhouse, so it does not stand in brush (x, z rectangle).
const JAIL_CLEAR := Rect2(-46.0, 1390.0, 24.0, 20.0)
## ...and around the Stockpile, its wheelbarrow loop and the Reserve (only when they are drawn: Ep2Extras.STOCKPILE).
const STOCKPILE_CLEAR := Rect2(19.0, 1428.0, 26.0, 66.0)


## The yaw that turns a kit piece's local +Z front toward the street.
static func yaw_for(side: int) -> float:
	match side:
		1:
			return PI * 0.5            # on the left (x < 0): faces +x
		-1:
			return -PI * 0.5           # on the right: faces -x
	return PI                          # at the end of the street: faces back down it (-z)


## A building's transform (origin = middle of the front edge at street level).
static func building_xform(entry: Array) -> Transform3D:
	var side: int = int(entry[3])
	return Transform3D(Basis(Vector3.UP, yaw_for(side)), Vector3(float(entry[1]), 0.0, float(entry[2])))


static func entry(piece: String) -> Array:
	for e in LAYOUT:
		if str(e[0]) == piece:
			return e
	return []


## A point given in a building's LOCAL frame (x along the front, z negative = inside) -> world.
static func local_to_world(piece: String, p: Vector3) -> Vector3:
	var e: Array = entry(piece)
	return building_xform(e) * p if not e.is_empty() else p


static func door_world(piece: String, out: float = 1.0) -> Vector3:
	return local_to_world(piece, Vector3(0.0, 0.0, out))


## Build the town into `parent`. `interiors` = furnish the certificate office and the saloon (the town chamber); the woods only needs the
## street seen from the road. Returns {"walls": [[Vector2 a, Vector2 b], ...], "props": [[Vector2 p, radius], ...]} for collision.
static func build(parent: Node3D, interiors: bool, lake_road: bool = true) -> Dictionary:
	var walls: Array = []
	var props: Array = []
	var doors: Array = []                      # Ep2SwingDoor: the room steps them with every body near a doorway
	var root := Node3D.new()
	root.name = "GoldTown"
	parent.add_child(root)
	if lake_road:
		Ep2LakeRoad.build(root,Ep2LakeRoad.ORIGIN)
	if not ResourceLoader.exists(KIT):
		return {"walls": walls, "props": props}
	# the kit with real openings is streamed (Ep2Extras); until it is mounted the shipped kit is drawn
	var kit_path: String = Ep2Extras.TOWN_KIT if Ep2Extras.has(Ep2Extras.TOWN_KIT) else KIT
	kit_v2 = kit_path == Ep2Extras.TOWN_KIT
	var kit: Node3D = (load(kit_path) as PackedScene).instantiate() as Node3D
	_apply_mats(kit)
	Ep2Pbr.dress(kit)            # the founder's 2026-10-25 pass: the kit's still-flat brass, iron, dark wood, leather, brick, burlap
	var a2: Node3D = _load_armory2()
	var jl: Node3D = _load_jail()
	var trims: Dictionary = {}                 # TrimAnchor kind -> [world Transform3D] (the streamed kit's CAD trim places)
	var saloon_copy: Node3D = null
	for e in LAYOUT:
		var piece: String = str(e[0])
		var src: Node3D = kit.find_child(piece, true, false) as Node3D
		if piece == "Bldg_Armory" and a2 != null:
			src = a2.find_child("Bldg_Armory2", true, false) as Node3D
			piece = "Bldg_Armory2"
		if piece == "Bldg_Jail":
			src = jl.find_child("Bldg_Jail", true, false) as Node3D if jl != null else null
		if src == null:
			continue
		var b: Node3D = src.duplicate() as Node3D
		b.transform = building_xform(e)
		root.add_child(b)
		_hang_signs(b)
		if piece == "Bldg_Saloon":
			doors.append(_hang_batwings(b, kit))
			saloon_copy = b
		if kit_v2:
			_collect_trim(b, trims)
		walls.append_array(_walls_of(piece, building_xform(e)))
		if piece == "Bldg_Armory2":
			walls.append_array(_armory2_block_walls(building_xform(e)))
		if piece == "Bldg_Jail":
			walls.append_array(_blocks_to_walls(jail_blocks, building_xform(e)))
	_build_trim(root, trims)
	# the street furniture: hitching rails, troughs, wagons, lamps, barrels and crates, benches on the porches
	var dress: Array = [
		["HitchRail", Vector3(-6.4, 0.0, 1418.0), PI * 0.5], ["HitchRail", Vector3(6.4, 0.0, 1431.0), PI * 0.5],
		["HitchRail", Vector3(-6.4, 0.0, 1441.0), PI * 0.5], ["Trough", Vector3(-6.0, 0.0, 1425.0), PI * 0.5],
		["Trough", Vector3(6.2, 0.0, 1420.5), PI * 0.5], ["Wagon", Vector3(4.2, 0.0, 1452.0), 0.2], ["Wagon", Vector3(-3.6, 0.0, 1463.0), -2.9],
		["LampPost", Vector3(-6.8, 0.0, 1409.0), 0.0], ["LampPost", Vector3(6.8, 0.0, 1424.0), PI], ["LampPost", Vector3(-6.8, 0.0, 1434.0), 0.0],
		["Bench", Vector3(-7.6, 0.44, 1423.0), PI * 0.5], ["Bench", Vector3(7.6, 0.44, 1446.0), -PI * 0.5],
		# the street benches the elders sit on (Ep2TownPeople REST_SITTERS, PLACES bench_south / bench_north)
		["Bench", Vector3(REST_BENCHES[0].x, 0.0, REST_BENCHES[0].y), PI * 0.5], ["Bench", Vector3(REST_BENCHES[1].x, 0.0, REST_BENCHES[1].y), -PI * 0.5],
		# the armory lane, off the left row past the STATS block: a lamp, and river gear staged at the lean-to
		["LampPost", Vector3(-10.0, 0.0, 1450.0), 0.0],
		# the water trough in the yard below Rich & Utah's, where the farmer's donkey ends its trip into town (Ep2FarmerTrip.PARK)
		["Trough", DONKEY_TROUGH, 0.0],
		# the jailhouse yard (south edge of town, west of the road): a lamp, a hitching rail and a bench by the door
		["LampPost", Vector3(-23.2, 0.0, 1396.4), 0.0], ["HitchRail", Vector3(-22.4, 0.0, 1403.6), PI * 0.5], ["Bench", Vector3(-24.0, 0.0, 1394.4), PI * 0.5],
		["Arm_PowderKeg", Vector3(-17.0, 0.0, 1465.2), 0.0], ["Arm_PowderKeg", Vector3(-16.1, 0.0, 1465.7), 0.0],
		["River_Crate", Vector3(-14.9, 0.0, 1465.0), 0.3], ["River_Skiff", Vector3(-22.4, 0.0, 1460.0), PI * 0.5],
	]
	for d in dress:
		var s: Node3D = kit.find_child(str(d[0]), true, false) as Node3D
		if s == null:
			continue
		var n: Node3D = s.duplicate() as Node3D
		n.transform = Transform3D(Basis(Vector3.UP, float(d[2])), d[1])
		root.add_child(n)
		if Vector2((d[1] as Vector3).x, (d[1] as Vector3).z) in REST_BENCHES:
			continue                                     # someone sits ON these: a walk-around footprint would push the seat off the street graph
		props.append([Vector2((d[1] as Vector3).x, (d[1] as Vector3).z), 1.6 if str(d[0]) == "Wagon" else 0.7])
	for bp in [Vector3(-6.9, 0.0, 1427.5), Vector3(-7.3, 0.0, 1428.3), Vector3(7.0, 0.0, 1433.0), Vector3(6.6, 0.0, 1443.6), Vector3(-7.0, 0.0, 1450.0)]:
		_glb(root, BARREL, bp, bp.x * 0.7, 1.0)
		props.append([Vector2(bp.x, bp.z), 0.45])
	for cp in [Vector3(7.4, 0.0, 1434.2), Vector3(-7.1, 0.0, 1416.2), Vector3(6.9, 0.0, 1451.0)]:
		_glb(root, CRATE, cp, cp.z, 1.0)
		props.append([Vector2(cp.x, cp.z), 0.6])
	# Fort Knox on its rock hill, flags flying
	var hill := Node3D.new()
	hill.name = "FortHill"
	root.add_child(hill)
	for i in 9:
		var a: float = float(i) * 0.7
		var r: float = 14.0 + 12.0 * float(i % 3)
		_glb(hill, ROCK, FORT_POS + FORT_PLATEAU_OFFSET + Vector3(cos(a) * r, -4.0, sin(a) * r * 0.8), a, 13.0 + 3.0 * float(i % 4), Color(0.86, 0.72, 0.52))
	var plateau := MeshInstance3D.new()
	plateau.name = "FortPlateau"
	var cm := CylinderMesh.new()
	cm.top_radius = FORT_PLATEAU_TOP_R
	cm.bottom_radius = FORT_PLATEAU_BOTTOM_R
	cm.height = FORT_HILL_H
	cm.radial_segments = FORT_PLATEAU_SIDES
	plateau.mesh = cm
	plateau.material_override = _tex_mat(DESERT_ROCK_TEX, Color(0.86, 0.74, 0.60), 0.05)   # K6: natural rock, never the brick photo
	plateau.position = FORT_POS + FORT_PLATEAU_OFFSET + Vector3(0.0, FORT_HILL_H * 0.5 - 0.2, 0.0)
	hill.add_child(plateau)
	var fort_src: Node3D = kit.find_child("FortKnox", true, false) as Node3D
	if fort_src != null:
		var fort: Node3D = fort_src.duplicate() as Node3D
		fort.name = "FortKnox"
		fort.transform = Transform3D(Basis(Vector3.UP, PI), FORT_POS + Vector3(0.0, FORT_HILL_H - 0.2, 0.0))
		root.add_child(fort)
		_hang_signs(fort)
		for fa in fort.find_children("FlagAnchor*", "", true, false):
			_flag(fort, (fa as Node3D).position)
	Ep2TownLife.build(root, props)                      # horses at the rails, the river, the railway and the train
	Ep2StableYard.build(root, props, walls)              # original surface stable, shared by the quad approach and town
	if Ep2Extras.has(Ep2Extras.STOCKPILE_SITE):         # the Stockpile (east back lot) and the Reserve: streamed, same coordinates in every room
		load(Ep2Extras.STOCKPILE_SITE).build_site(root, walls, props)
	Ep2TownBridge.build(root)                            # Inferno's bridge over the river and the railway (New Fixes C5; streamed kit)
	Ep2TownPosters.build(root, props)                   # the wanted posters: notice board, shop fronts, the jail (streamed images)
	_balcony_furniture(root, kit)                       # two chairs and a little table on the saloon's balcony (its drinkers sit there)
	# the side ladder up to that balcony (founder 2026-11-21: a ladder on the outside, not an interior stair; skill ep2-saloon-roof-access)
	var ladder: Node3D = SALOON_LADDER.build(root, saloon_copy, props)
	var hotel: Ep2GrandHotel = null
	if interiors:
		_furnish(root, kit, a2, props)
		if kit_v2:
			hotel = Ep2GrandHotel.build(root, kit, props)      # FIX THE SHIT 4 J4: the Grand Hotel's room, doors and lamps
	kit.free()
	if a2 != null:
		a2.free()
	if jl != null:
		jl.free()
	return {"walls": walls, "props": props, "doors": doors, "ladder": ladder, "hotel": hotel}


## The saloon's batwings as real hinged leaves (Ep2SwingDoor, founder 2026-11-05: "saloon doors don't swing; characters walk straight
## through them"). The streamed kit baked its pair into the building mesh standing half open, so those triangles are taken out of this
## copy first; the shipped kit drew an open doorway, and gets the same pair. Same boards, same dark wood and brass as the kit's.
static func _hang_batwings(saloon: Node3D, kit: Node3D) -> Ep2SwingDoor:
	var wood: Material = Ep2SwingDoor.find_material(saloon, "DarkWood")
	var brass: Material = Ep2SwingDoor.find_material(saloon, "Brass")
	if wood == null:
		wood = Ep2SwingDoor.find_material(kit, "DarkWood")
	if brass == null:
		brass = Ep2SwingDoor.find_material(kit, "Brass")
	if wood == null:
		var w := StandardMaterial3D.new()
		w.albedo_color = Color(0.24, 0.15, 0.09)
		w.roughness = 0.8
		wood = w
	if brass == null:
		var br := StandardMaterial3D.new()
		br.albedo_color = Color(0.78, 0.6, 0.28)
		br.metallic = 0.8
		br.roughness = 0.35
		brass = br
	var hw: float = float(FOOTPRINT["Bldg_Saloon"][2])
	Ep2SwingDoor.strip_baked_leaves(saloon, AABB(Vector3(-hw + 0.02, 0.7, -0.6), Vector3(2.0 * hw - 0.04, 1.1, 1.2)), ["DarkWood", "Brass"])
	return Ep2SwingDoor.batwings(saloon, hw, wood, brass)


## Every swinging door the town has, stepped with the bodies near it (call from the room's tick).
static func step_doors(info: Dictionary, delta: float, bodies: Array) -> void:
	for d in info.get("doors", []):
		if is_instance_valid(d):
			(d as Ep2SwingDoor).step(delta, bodies)


## The two-storey Armory scene from the streamed extras (null when they are not loadable yet: the kit's shop is drawn instead).
## Also reads its Arm2_Nav empties into armory_spots / armory_blocks / armory_lights.
static func _load_armory2() -> Node3D:
	armory_v2 = false
	armory_spots = {}
	armory_blocks = []
	armory_lights = []
	if not Ep2Extras.has(Ep2Extras.ARMORY):
		return null
	var ps: PackedScene = load(Ep2Extras.ARMORY) as PackedScene
	if ps == null:
		return null
	var a2: Node3D = ps.instantiate() as Node3D
	if a2.find_child("Bldg_Armory2", true, false) == null:
		a2.free()
		return null
	_apply_mats(a2)
	Ep2Pbr.dress(a2)             # the Armory's cases, racks, counter, guns and fittings: photo-scanned walnut, blued steel, brass, leather
	var nav: Node = a2.find_child("Arm2_Nav", true, false)
	if nav != null:
		for c in nav.get_children():
			var n3 := c as Node3D
			if n3 == null:
				continue
			var nm: String = String(n3.name)
			if nm.begins_with("Spot_"):
				armory_spots[nm.trim_prefix("Spot_")] = n3.position
			elif nm.begins_with("Block_"):
				armory_blocks.append([Vector2(n3.position.x, n3.position.z), Vector2(absf(n3.scale.x), absf(n3.scale.z))])
	var bld: Node = a2.find_child("Bldg_Armory2", true, false)
	for c in bld.find_children("LightAnchor_*", "", true, false):
		armory_lights.append((c as Node3D).position)
	armory_v2 = true
	return a2


## The jailhouse scene from the streamed extras (null when it is not loadable: nothing is drawn). Reads Jail_Nav into
## jail_spots / jail_blocks and the lamp anchors into jail_lights.
static func _load_jail() -> Node3D:
	jail_v1 = false
	jail_spots = {}
	jail_blocks = []
	jail_lights = []
	if not Ep2Extras.has(Ep2Extras.JAIL):
		return null
	var ps: PackedScene = load(Ep2Extras.JAIL) as PackedScene
	if ps == null:
		return null
	var j: Node3D = ps.instantiate() as Node3D
	if j.find_child("Bldg_Jail", true, false) == null:
		j.free()
		return null
	_apply_mats(j)
	_texture_dark_wood(j)
	var nav: Node = j.find_child("Jail_Nav", true, false)
	if nav != null:
		for c in nav.get_children():
			var n3 := c as Node3D
			if n3 == null:
				continue
			var nm: String = String(n3.name)
			if nm.begins_with("Spot_"):
				jail_spots[nm.trim_prefix("Spot_")] = n3.position
			elif nm.begins_with("Block_"):
				jail_blocks.append([Vector2(n3.position.x, n3.position.z), Vector2(absf(n3.scale.x), absf(n3.scale.z))])
	for c in (j.find_child("Bldg_Jail", true, false) as Node).find_children("LightAnchor_*", "", true, false):
		jail_lights.append((c as Node3D).position)
	jail_v1 = true
	return j


## Rectangular walk blockers [centre Vector2(x, z), half extents Vector2] in a building's local frame -> world wall segments.
static func _blocks_to_walls(blocks: Array, xf: Transform3D) -> Array:
	var out: Array = []
	for bl in blocks:
		var c: Vector2 = bl[0]
		var h: Vector2 = bl[1]
		var pts: Array = [Vector3(c.x - h.x, 0, c.y - h.y), Vector3(c.x + h.x, 0, c.y - h.y), Vector3(c.x + h.x, 0, c.y + h.y), Vector3(c.x - h.x, 0, c.y + h.y)]
		for i in 4:
			var a: Vector3 = xf * (pts[i] as Vector3)
			var b: Vector3 = xf * (pts[(i + 1) % 4] as Vector3)
			out.append([Vector2(a.x, a.z), Vector2(b.x, b.z)])
	return out


## The Armory's shop-floor blockers (counter, cases, stair, shelves, kegs, gallery posts) as wall segments, so Lil Blunt walks round
## them like walls (collide()).
static func _armory2_block_walls(xf: Transform3D) -> Array:
	var out: Array = []
	for bl in armory_blocks:
		var c: Vector2 = bl[0]
		var h: Vector2 = bl[1]
		var pts: Array = [Vector3(c.x - h.x, 0, c.y - h.y), Vector3(c.x + h.x, 0, c.y - h.y), Vector3(c.x + h.x, 0, c.y + h.y), Vector3(c.x - h.x, 0, c.y + h.y)]
		for i in 4:
			var a: Vector3 = xf * (pts[i] as Vector3)
			var b: Vector3 = xf * (pts[(i + 1) % 4] as Vector3)
			out.append([Vector2(a.x, a.z), Vector2(b.x, b.z)])
	return out


## The kit's named materials -> textured, world-triplanar ones (one material per name, shared by every instance).
static func _apply_mats(kit: Node) -> void:
	var mats: Dictionary = {
		"Siding": _tex_mat("tex_siding.jpg", Color(0.92, 0.84, 0.74), 0.45, PLANK_TEX),
		"Trim": _tex_mat("tex_siding.jpg", Color(0.55, 0.42, 0.30), 0.8, TIMBER_TEX),
		"Roof": _tex_mat("tex_roof.jpg", Color(0.85, 0.82, 0.78), 0.35, ""),
		"Sandstone": _tex_mat("tex_sandstone.jpg", Color(1.0, 0.95, 0.86), 0.35, ""),
		"FortStone": _tex_mat("tex_fortstone.jpg", Color(0.95, 0.90, 0.82), 0.12, ""),
		"PaintWhite": _tex_mat("tex_siding.jpg", Color(1.35, 1.32, 1.25), 0.45, PLANK_TEX),
		"Planks": _tex_mat("", Color(0.80, 0.72, 0.62), 0.7, PLANK_TEX),
	}
	(mats["Roof"] as StandardMaterial3D).metallic = 0.35
	Ep2TownGlass.dress_materials(mats)          # P3-B: transparent window glass + a lit room behind panes with no interior
	for mi in kit.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for si in m.mesh.get_surface_count():
			var src: Material = m.mesh.surface_get_material(si)
			var key: String = String(src.resource_name) if src != null else ""
			if mats.has(key):
				m.mesh.surface_set_material(si, mats[key])


## The jail's furniture (desk, chair, cots, the privy box, the rifle rack) came out of the glTF as flat brown "DarkWood"; give it real
## grain - the timber texture, darkened - so it stops reading as painted cardboard (founder 2026-10-24: interiors look low quality).
## The jail and the walk-in shops only: the kit's other rooms and the Armory's DarkWood stay exactly as approved.
static func _texture_dark_wood(n: Node) -> void:
	var dw: StandardMaterial3D = _tex_mat("", Color(0.50, 0.36, 0.26), 0.9, TIMBER_TEX)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for si in m.mesh.get_surface_count():
			var src: Material = m.mesh.surface_get_material(si)
			if src != null and String(src.resource_name) == "DarkWood":
				m.mesh.surface_set_material(si, dw)


## THE STREET'S CAD TRIM (founder 2026-10-25: "Town exterior - better facades/openings"). The streamed kit (build_town_kit.py
## --cad-trim) leaves an empty where its box porch posts, cornice brackets, window heads and balcony balusters were; the CAD pieces
## (tools/ep2_cad/town_interior_cad.py: a chamfered post with its plinth, capital and two sawn scroll brackets; a scrolled corbel; an
## Italianate window hood; a turned baluster) hang there - one MultiMesh per piece for the whole street, in the kit's own Trim and
## PaintWhite materials. The shipped fallback kit keeps its boxes and has no anchors.
const TRIM := {"PostAnchor": "Twn_PorchPost", "CorbelAnchor": "Twn_Corbel", "HoodAnchor": "Twn_WindowHood", "BalusterAnchor": "Twn_Baluster"}
## The old box each trim replaced, for a stand-in if the CAD piece cannot be loaded: [size, centre offset in the anchor's frame].
## The last build's trim placements (kind -> [Transform3D in the town root's frame]), for tests: a headless run's dummy renderer does not
## keep MultiMesh transforms.
static var trim_placed: Dictionary = {}
const TRIM_BOX := {"PostAnchor": [Vector3(0.18, 2.9, 0.18), Vector3(0.0, 1.45, 0.0)], "CorbelAnchor": [Vector3(0.14, 0.24, 0.3), Vector3(0.0, -0.08, 0.06)],
	"HoodAnchor": [Vector3(1.19, 0.10, 0.12), Vector3(0.0, 0.05, 0.04)], "BalusterAnchor": [Vector3(0.06, 0.9, 0.06), Vector3(0.0, 0.45, 0.0)]}


## Every trim anchor of building `b` (placed), as a world transform, by kind.
static func _collect_trim(b: Node3D, into: Dictionary) -> void:
	for kind in TRIM:
		for an in b.find_children(str(kind) + "*", "", true, false):
			var xf := Transform3D.IDENTITY
			var c: Node = an
			while c != null and c != b:
				if c is Node3D:
					xf = (c as Node3D).transform * xf
				c = c.get_parent()
			if not into.has(kind):
				into[kind] = []
			(into[kind] as Array).append(b.transform * xf)


## One MultiMesh per trim kind under `root` (the CAD piece, or the old box as a stand-in).
static func _build_trim(root: Node3D, trims: Dictionary) -> void:
	trim_placed = trims
	if trims.is_empty():
		return
	var mats: Dictionary = {"Trim": _tex_mat("tex_siding.jpg", Color(0.55, 0.42, 0.30), 0.8, TIMBER_TEX),
		"PaintWhite": _tex_mat("tex_siding.jpg", Color(1.35, 1.32, 1.25), 0.45, PLANK_TEX)}      # = _apply_mats' Trim / PaintWhite
	for kind in trims:
		var xfs: Array = trims[kind]
		var mesh: Mesh = null
		var inner := Transform3D.IDENTITY
		var raw: Array = Ep2KitProps.raw_mesh(str(TRIM[kind]))
		if not raw.is_empty():
			mesh = (raw[0] as Mesh).duplicate() as Mesh
			inner = raw[1]
			for si in mesh.get_surface_count():
				var sm: Material = mesh.surface_get_material(si)
				var nm: String = String(sm.resource_name).get_slice(".", 0) if sm != null else ""
				if mats.has(nm):
					mesh.surface_set_material(si, mats[nm])
		else:
			var bm := BoxMesh.new()                    # the kit's old box, until the CAD piece can be loaded
			bm.size = TRIM_BOX[kind][0]
			bm.material = mats["PaintWhite" if kind == "HoodAnchor" else "Trim"]
			mesh = bm
			inner = Transform3D(Basis.IDENTITY, TRIM_BOX[kind][1])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = xfs.size()
		for i in xfs.size():
			mm.set_instance_transform(i, (xfs[i] as Transform3D) * inner)
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Trim_" + str(TRIM[kind]).trim_prefix("Twn_")
		mmi.multimesh = mm
		root.add_child(mmi)


## A world-triplanar material from a town texture (falls back to `fallback`, then to a flat colour) - tinted.
static func _tex_mat(file: String, tint: Color, uv_scale: float, fallback: String = "") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = 0.88
	var path: String = TEX_DIR + file if file != "" else ""
	if path == "" or not ResourceLoader.exists(path):
		path = fallback
	if path != "" and ResourceLoader.exists(path):
		m.albedo_texture = load(path)
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * uv_scale
	return m


## Hang the painted board on every SignAnchor_<WORD> of a building.
static func _hang_signs(b: Node3D) -> void:
	for an in b.find_children("SignAnchor_*", "", true, false):
		var word: String = String(an.name).trim_prefix("SignAnchor_")
		var hang: bool = word.ends_with("_hang")             # a small board hung under a porch awning (the two-storey Armory)
		word = word.trim_suffix("_hang")
		var path: String = TEX_DIR + "sign_%s.png" % word
		if word == "JAIL":
			path = Ep2Extras.JAIL_SIGN                      # the jail's sign ships with its streamed extras
		if not ResourceLoader.exists(path):
			continue
		var q := MeshInstance3D.new()
		q.name = "Sign_" + word
		var qm := QuadMesh.new()
		var w: float = 6.0 if word != "FORTKNOX" else 5.6
		if word in ["ASSAY", "STATS"]:
			w = 4.6
		if hang:
			w = 2.4
		qm.size = Vector2(w, w * 180.0 / 1024.0)
		q.mesh = qm
		var sm := StandardMaterial3D.new()
		sm.albedo_texture = load(path)
		sm.roughness = 0.9
		q.material_override = sm
		(an as Node3D).add_child(q)


## The building's walls as ground-plane segments (the door gap left open on the enterable ones), for collision.
static func _walls_of(piece: String, xf: Transform3D) -> Array:
	var fp: Array = FOOTPRINT.get(piece, [8.0, 9.0, 0.0])
	var w: float = float(fp[0]) * 0.5
	var d: float = float(fp[1])
	var door: float = float(fp[2])
	if piece in KIT2_SHOPS and not kit_v2:
		door = 0.0                      # the fallback kit draws these doors shut
	var local: Array = []
	if door > 0.0:
		local.append([Vector3(-w, 0, 0), Vector3(-door, 0, 0)])
		local.append([Vector3(door, 0, 0), Vector3(w, 0, 0)])
	else:
		local.append([Vector3(-w, 0, 0), Vector3(w, 0, 0)])
	local.append([Vector3(-w, 0, 0), Vector3(-w, 0, -d)])
	local.append([Vector3(w, 0, 0), Vector3(w, 0, -d)])
	local.append([Vector3(-w, 0, -d), Vector3(w, 0, -d)])
	var out: Array = []
	for s in local:
		var a: Vector3 = xf * (s[0] as Vector3)
		var b: Vector3 = xf * (s[1] as Vector3)
		out.append([Vector2(a.x, a.z), Vector2(b.x, b.z)])
	return out


## Push a body of radius `r` at ground point `p` out of every wall segment and prop circle.
static func collide(p: Vector2, r: float, walls: Array, props: Array) -> Vector2:
	var q := p
	for s in walls:
		var a: Vector2 = s[0]
		var ab: Vector2 = (s[1] as Vector2) - a
		var t: float = clampf((q - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		var c: Vector2 = a + ab * t
		var dv: Vector2 = q - c
		var dl: float = dv.length()
		if dl < r:
			q = c + (dv / dl if dl > 1e-5 else Vector2(-ab.y, ab.x).normalized()) * r
	for pr in props:
		var cp: Vector2 = pr[0]
		var rr: float = float(pr[1]) + r
		var dv2: Vector2 = q - cp
		if dv2.length() < rr:
			q = cp + (dv2.normalized() if dv2.length() > 1e-5 else Vector2(1, 0)) * rr
	return q


static func _glb(parent: Node3D, path: String, pos: Vector3, yaw: float, scale: float, tint: Color = Color(1, 1, 1)) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var n: Node3D = (load(path) as PackedScene).instantiate() as Node3D
	n.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), pos)
	parent.add_child(n)
	if tint != Color(1, 1, 1):
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var sm := StandardMaterial3D.new()
			sm.albedo_color = tint
			var src: Material = m.mesh.surface_get_material(0) if m.mesh and m.mesh.get_surface_count() > 0 else null
			if src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture != null:
				sm.albedo_texture = (src as BaseMaterial3D).albedo_texture
			sm.roughness = 0.95
			m.material_override = sm
	return n


## A cloth flag on a pole top (a quad that ripples in the shader-free way: a slow rotation wobble driven by the owner, if any).
static func _flag(parent: Node3D, pos: Vector3) -> void:
	var q := MeshInstance3D.new()
	q.name = "Flag"
	var qm := QuadMesh.new()
	qm.size = Vector2(1.8, 1.1)
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.82, 0.62, 0.18)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material_override = m
	q.position = pos
	parent.add_child(q)


## THE TOWN'S CAD FURNITURE (founder 2026-10-25: "Town interiors - more furnished furniture and subtle details (Certificate, Saloon,
## Armory, Jail as touched)"; "do not ship grey boxes or low-poly placeholders where CAD can replace them"). The kit pieces it replaces
## (Ep2Extras.TOWN_FURNITURE, tools/ep2_cad/town_interior_cad.py) keep the same origin, footprint and heights, so every seat, drinker's
## place, counter wall and story mark stays where it was. Until the streamed pack is mounted the old piece stands in (Ep2KitProps.place)
## and turns into the CAD one when it is.
const CAD_FURNITURE := {"Int_Counter": "Twn_Counter", "Int_Shelves": "Twn_Pigeonholes", "Int_Desk": "Twn_Desk", "Int_Stove": "Twn_Stove",
	"Bar_Counter": "Twn_Bar", "Bar_BackShelf": "Twn_BackBar", "Bar_Piano": "Twn_Piano", "Bar_Table": "Twn_Table", "Bar_Chair": "Twn_Chair"}
## The rooms keep the tone they had (measured in tools/ep2_shots/interiors_shot captures, before vs after). Every room's kit furniture
## shows the Ep2Pbr dark wood (the kit is dressed in build() before _furnish, and the dressing is a surface override, so the saloon's
## old _texture_dark_wood grain never showed): the CAD bodies, the saloon's tables and the bentwood chairs are that same DarkWood,
## untoned. The walnut panels, tops and turned parts (GunWood, authored 0.62 / 0.45 / 0.29 shown) are toned to the old fronts'
## measured brightness - the office's counter front was 56 / 20 / 2 on screen (CAD: 61 / 23 / 2), the saloon bar's 82 / 34 / 8.
const TOWN_TONE := {"GunWood": ["wood_walnut", 0.40, 0.0, 0.85, Color(0.38, 0.24, 0.12)]}
## What the rooms never had (CAD only: nothing stands in while the pack is not mounted). In each building's local frame:
## [building, prop, position, yaw, floor footprint (Vector2 across x / along z of the prop, for the walk; ZERO = on a wall, a table
## top, overhead or too small to walk into), lean (radians about the prop's own z; optional)]. Every one is clear of the story's marks
## and the townspeople's routes (tests/ep2_town_furniture_test).
const ROOM_DETAIL: Array = [
	# the saloon: cuspidors at the bar rail between the drinkers' places, the hall tree by the door, the regulator on the left wall, the
	# piano's stool, a poker spread and two rounds of drinks on the tables
	["Bldg_Saloon", "Twn_Spittoon", Vector3(-4.4, 0.0, -8.25), 0.0, Vector2.ZERO], ["Bldg_Saloon", "Twn_Spittoon", Vector3(-2.9, 0.0, -8.25), 0.6, Vector2.ZERO],
	["Bldg_Saloon", "Twn_Spittoon", Vector3(-1.5, 0.0, -8.25), 1.9, Vector2.ZERO], ["Bldg_Saloon", "Twn_Spittoon", Vector3(1.6, 0.0, -8.25), 2.7, Vector2.ZERO],
	["Bldg_Saloon", "Twn_HatRack", Vector3(-2.6, 0.0, -0.55), 0.4, Vector2(0.5, 0.5)],
	["Bldg_Saloon", "Twn_Clock", Vector3(-5.86, 1.55, -6.0), PI * 0.5, Vector2.ZERO],
	["Bldg_Saloon", "Twn_PianoStool", Vector3(4.15, 0.0, -10.6), 0.3, Vector2(0.48, 0.48)],
	["Bldg_Saloon", "Twn_TableDrinks", Vector3(-3.2, 0.785, -3.6), 0.8, Vector2.ZERO], ["Bldg_Saloon", "Twn_PokerSet", Vector3(3.6, 0.785, -3.0), -0.5, Vector2.ZERO],
	["Bldg_Saloon", "Twn_TableDrinks", Vector3(3.8, 0.785, -6.8), 2.6, Vector2.ZERO],
	# the certificate office: the desk's captain's chair and lamp, the safe in the back corner, a waiting bench under the clock on the
	# left wall, the hall tree by the door, stove wood, a cuspidor at the counter's end
	["Bldg_Certificates", "Twn_DeskChair", Vector3(-2.3, 0.0, -7.75), 0.0, Vector2(0.5, 0.48)],
	["Bldg_Certificates", "Twn_DeskLamp", Vector3(-1.7, 0.81, -7.2), 0.4, Vector2.ZERO],
	["Bldg_Certificates", "Twn_Safe", Vector3(3.05, 0.0, -8.45), 0.0, Vector2(0.7, 0.7)],
	["Bldg_Certificates", "Twn_Bench", Vector3(-3.55, 0.0, -4.4), PI * 0.5, Vector2(1.6, 0.45)],
	["Bldg_Certificates", "Twn_Clock", Vector3(-3.86, 1.75, -4.4), PI * 0.5, Vector2.ZERO],
	["Bldg_Certificates", "Twn_HatRack", Vector3(1.6, 0.0, -0.5), -0.3, Vector2(0.5, 0.5)],
	["Bldg_Certificates", "Twn_WoodBox", Vector3(-3.45, 0.0, -1.55), PI * 0.5, Vector2(0.62, 0.42)],
	["Bldg_Certificates", "Twn_Spittoon", Vector3(2.4, 0.0, -3.95), 1.0, Vector2.ZERO],
	# the jail (only when it is drawn): a lantern on the desk, the keys on the wall by it, coffee on the stove, a water bucket, the
	# prisoner's supper inside cell A, a broom in the corner, a cuspidor, the regulator
	["Bldg_Jail", "Twn_Lantern", Vector3(1.15, 0.85, -2.45), 0.3, Vector2.ZERO],
	["Bldg_Jail", "Twn_KeyRing", Vector3(3.52, 1.6, -3.45), -PI * 0.5, Vector2.ZERO],
	["Bldg_Jail", "Twn_Clock", Vector3(3.52, 1.7, -4.3), -PI * 0.5, Vector2.ZERO],
	["Bldg_Jail", "Twn_CoffeePot", Vector3(-2.78, 0.75, -0.95), 2.2, Vector2.ZERO],
	["Bldg_Jail", "Twn_Bucket", Vector3(-3.25, 0.0, -0.35), 0.7, Vector2(0.34, 0.34)],
	["Bldg_Jail", "Twn_TinPlate", Vector3(-1.15, 0.0, -5.3), 0.4, Vector2.ZERO],
	["Bldg_Jail", "Twn_Broom", Vector3(3.15, 0.0, -0.32), -0.4, Vector2.ZERO, -0.21],
	["Bldg_Jail", "Twn_Spittoon", Vector3(2.75, 0.0, -3.25), 0.5, Vector2.ZERO],
	# Rich & Utah's two-storey Armory (only when it is drawn; founder: "more furniture, cases, racks, subtle detail; denser but readable"):
	# a gunsmith's bench with its vise and a barrel in the jaws under the back gallery (its lamp hangs over it), a crate with an ammo box
	# and a powder keg under the stair, a lantern on the cleaning bench, a hall tree by the door (the open floor in front of the counter
	# is Rich and Utah's: nothing stands on the lines between their waypoints - tests/ep2_town_furniture_test)
	["Bldg_Armory", "Twn_Workbench", Vector3(2.6, 0.0, -10.35), 0.0, Vector2(1.8, 0.65)],
	["Bldg_Armory", "Kit_Crate", Vector3(4.12, 0.0, -7.35), 0.15, Vector2(1.0, 1.0)],
	["Bldg_Armory", "Kit_AmmoBox", Vector3(4.1, 1.05, -7.3), -0.3, Vector2.ZERO],
	["Bldg_Armory", "Kit_Keg", Vector3(4.15, 0.0, -6.35), 0.4, Vector2(0.5, 0.5)],
	["Bldg_Armory", "Twn_Lantern", Vector3(-2.5, 0.92, -9.75), 0.6, Vector2.ZERO],
	["Bldg_Armory", "Twn_HatRack", Vector3(-1.8, 0.0, -0.7), 0.2, Vector2(0.5, 0.5)],
	# a board of six CAD Colts on the right wall by the door, over the barrel of long guns (clear of the stair foot)
	["Bldg_Armory", "Twn_GunBoard", Vector3(4.84, 2.2, -1.25), -PI * 0.5, Vector2.ZERO],
]
## The saloon's wagon-wheel chandelier and the harp lamps hang from the ceiling, their flames where the rooms' warm lights already are:
## [building, prop, the light's position, how far the flame hangs below the prop's origin].
const HANGING: Array = [["Bldg_Saloon", "Twn_Chandelier", Vector3(-2.0, 3.2, -4.0), 0.76], ["Bldg_Saloon", "Twn_HangLamp", Vector3(3.0, 3.2, -8.0), 0.47],
	["Bldg_Certificates", "Twn_HangLamp", Vector3(0.0, 3.0, -4.0), 0.47]]
const CEILING_Y := 7.16                      # the two-storey rooms' ceiling (build_town_kit.py shell(): h - 0.04)
## The rooms' plank floors stand proud of the street level: the kit's interiors 0.06 (shell()), the jail's 0.05 (build_jailhouse.py).
## The kit's old furniture stands at 0 (its feet in the boards, as approved); the new floor detail stands ON the boards.
const ROOM_FLOOR := {"Bldg_Jail": 0.05, "Bldg_Armory": 0.05}             # (the two-storey Armory's boards: build_armory2.py)
const KIT_FLOOR := 0.06
const CLOCK_PIVOT := Vector3(0.0, 0.70, 0.05)   # the regulator's pendulum pivot in the clock's frame (town_interior_cad.py build_clock)


## The two rooms Lil Blunt walks into: the certificate office (counter, pigeonholes, desk, stove, lamps) and the saloon (the long bar,
## the back shelf of bottles round a mirror, tables and chairs, a piano, oil lamps). Positions are in each building's local frame.
## `props` takes the walk footprints of the new floor pieces (Ep2GoldTown.collide).
static func _furnish(root: Node3D, kit: Node3D, a2: Node3D = null, props: Array = []) -> void:
	var rooms: Array = [
		["Bldg_Certificates", "Int_Counter", Vector3(0.6, 0.0, -4.6), 0.0], ["Bldg_Certificates", "Int_Shelves", Vector3(0.6, 0.0, -8.42), 0.0],
		["Bldg_Certificates", "Int_Desk", Vector3(-2.3, 0.0, -7.0), 0.0], ["Bldg_Certificates", "Int_Stove", Vector3(-3.0, 0.0, -2.4), 0.0],
		["Bldg_Saloon", "Bar_Counter", Vector3(-1.0, 0.0, -9.0), 0.0], ["Bldg_Saloon", "Bar_BackShelf", Vector3(-1.0, 0.0, -11.44), 0.0],
		["Bldg_Saloon", "Bar_Piano", Vector3(4.9, 0.0, -10.6), -PI * 0.5],
		["Bldg_Saloon", "Bar_Table", Vector3(-3.2, 0.0, -3.6), 0.0], ["Bldg_Saloon", "Bar_Table", Vector3(3.6, 0.0, -3.0), 0.0],
		["Bldg_Saloon", "Bar_Table", Vector3(3.8, 0.0, -6.8), 0.0],
		# the armory: counter, wall racks, a revolver case, the lit long-rifle case, a powder keg
		# the walk-in shops (streamed kit only: these pieces exist in town_kit2): general store, hotel, assay office
		# (New Fixes C2: the back-wall fittings and the General store's floor goods sat flush with or proud of the outside wall faces -
		# their plank backs read as boarded windows in image09; moved in to the inner faces, tests/ep2_town_roofs_test)
		["Bldg_A", "Gen_Counter", Vector3(1.2, 0.0, -4.0), 0.0], ["Bldg_A", "Gen_Shelves", Vector3(0.0, 0.0, -7.42), 0.0],
		["Bldg_A", "Gen_FloorGoods", Vector3(-1.88, 0.0, -2.0), 0.0],
		["Bldg_B", "Hotel_Desk", Vector3(-1.4, 0.0, -5.4), 0.0], ["Bldg_B", "Hotel_Stairs", Vector3(2.95, 0.0, -2.0), 0.0],
		["Bldg_B", "Hotel_Lounge", Vector3(-2.3, 0.0, -2.1), PI * 0.5],
		# FIX THE SHIT 4 J4: the Grand Hotel (Bldg_F) - the same desk, stair and lounge (its upper floor is the building's own
		# storey, laid by Ep2GrandHotel.build, not a fitting)
		["Bldg_F", "Hotel_Desk", Ep2GrandHotel.DESK_AT, 0.0], ["Bldg_F", "Hotel_Stairs", Ep2GrandHotel.STAIR_AT, 0.0],
		["Bldg_F", "Hotel_Lounge", Ep2GrandHotel.LOUNGE_AT, PI * 0.5],
		["Bldg_C", "Assay_Counter", Vector3(0.0, 0.0, -3.8), 0.0], ["Bldg_C", "Assay_Furnace", Vector3(-1.85, 0.0, -6.7), 0.0],
		["Bldg_C", "Assay_Shelves", Vector3(1.4, 0.0, -7.42), 0.0],
		["Bldg_Armory", "Arm_Counter", Vector3(0.6, 0.0, -4.4), 0.0], ["Bldg_Armory", "Arm_Rack", Vector3(-3.4, 0.0, -7.4), PI * 0.5],
		["Bldg_Armory", "Arm_Rack", Vector3(3.4, 0.0, -7.4), -PI * 0.5], ["Bldg_Armory", "Arm_Case", Vector3(-1.4, 0.0, -6.6), 0.0],
		["Bldg_Armory", "Arm_SniperCase", Vector3(1.8, 0.0, -7.8), 0.0], ["Bldg_Armory", "Arm_PowderKeg", Vector3(-3.2, 0.0, -2.2), 0.0],
	]
	for rm in rooms:
		if a2 != null and str(rm[0]) == "Bldg_Armory":
			continue                    # the two-storey Armory brings its own fit-out (below)
		var src: Node3D = kit.find_child(str(rm[1]), true, false) as Node3D
		if src == null:
			continue
		var xf: Transform3D = building_xform(entry(str(rm[0]))) * Transform3D(Basis(Vector3.UP, float(rm[3])), rm[2])
		var nm: String = str(rm[1]) + "_" + str(rm[0])
		if CAD_FURNITURE.has(str(rm[1])):
			_cad_piece(root, str(CAD_FURNITURE[str(rm[1])]), xf, src, str(rm[0]) == "Bldg_Saloon").name = nm
			continue
		var n: Node3D = src.duplicate() as Node3D
		n.transform = xf
		n.name = nm
		root.add_child(n)
		if str(rm[0]) in WALKIN_SHOPS or str(rm[0]) == "Bldg_F":
			_texture_dark_wood(n)          # the shops' counters, shelves and furniture in real grain, like the jail's
	var chair: Node3D = kit.find_child("Bar_Chair", true, false) as Node3D
	if chair != null:
		for tp in SALOON_TABLES:            # three bentwood chairs round each table (the kit's box chair until the pack is mounted)
			for k in 3:
				var a: float = float(k) * TAU / 3.0 + tp.x
				_cad_piece(root, "Twn_Chair", building_xform(entry("Bldg_Saloon")) * Transform3D(Basis(Vector3.UP, a + PI), tp + Vector3(sin(a), 0, cos(a)) * 0.95), chair)
	_room_detail(root, props)
	# warm oil lamps in both rooms
	var lamps: Array = [["Bldg_Certificates", Vector3(0.0, 3.0, -4.0), 4.5], ["Bldg_Saloon", Vector3(-2.0, 3.2, -4.0), 6.0], ["Bldg_Saloon", Vector3(3.0, 3.2, -8.0), 6.0]]
	if kit_v2:                         # one warm lamp in each walk-in shop
		lamps.append_array([["Bldg_A", Vector3(0.0, 3.0, -4.0), 4.5], ["Bldg_B", Vector3(-0.8, 3.0, -4.2), 4.5], ["Bldg_C", Vector3(0.0, 3.0, -4.2), 4.0]])
	if a2 == null:
		lamps.append(["Bldg_Armory", Vector3(0.0, 3.0, -5.0), 5.0])
	else:
		# the two-storey Armory: its fit-out at the building's transform, and a warm lamp at each hanging oil lamp (<= 4 lights)
		var fit: Node3D = a2.find_child("Arm2_Fit", true, false) as Node3D
		if fit != null:
			var f: Node3D = fit.duplicate() as Node3D
			f.transform = building_xform(entry("Bldg_Armory"))
			f.name = "Arm2_Fit_Bldg_Armory"
			root.add_child(f)
		Ep2ArmoryRacks.fill(root, a2, building_xform(entry("Bldg_Armory")))      # the founder's own guns on every rack, case and board
		var shp: Node3D = a2.find_child("Arm2_Sharps", true, false) as Node3D        # the Sharps in the lit case: its own node, Rich lifts it out
		if shp != null:
			var sn: Node3D = shp.duplicate() as Node3D
			sn.transform = building_xform(entry("Bldg_Armory"))
			sn.name = "Arm2_Sharps_Bldg_Armory"
			root.add_child(sn)
		var lid: Node3D = a2.find_child("Arm2_CaseLid", true, false) as Node3D     # the case's glass lid: Rich lifts it (Ep2SharpsCase)
		if lid != null:
			var ln: Node3D = lid.duplicate() as Node3D
			ln.transform = building_xform(entry("Bldg_Armory"))
			ln.name = "Arm2_CaseLid_Bldg_Armory"
			root.add_child(ln)
		for i in mini(armory_lights.size(), 4):
			lamps.append(["Bldg_Armory", armory_lights[i], 4.5])
	if jail_v1:
		for i in mini(jail_lights.size(), 2):
			lamps.append(["Bldg_Jail", jail_lights[i], 4.0])
		if jail_spots.has("privy"):                      # the flies over the cell's privy, and their buzz (founder 2026-10-24)
			var flies := Ep2JailFlies.new()
			flies.name = "JailFlies"
			flies.position = local_to_world("Bldg_Jail", jail_spots["privy"])
			flies.rotation.y = building_xform(entry("Bldg_Jail")).basis.get_euler().y
			root.add_child(flies)
	for lp in lamps:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.42)
		l.light_energy = 1.8
		l.omni_range = float(lp[2]) * 2.0
		l.position = local_to_world(str(lp[0]), lp[1])
		root.add_child(l)


## Gold-rush country light (`k` 0 = the woods' golden hour, 1 = the open desert by the town): a warm low sun ahead, amber sky, thin
## warm haze so the mesas and Fort Knox read at distance. Interpolated by road distance as the quad leaves the trees - never a cut.
static func apply_desert_grade(env: Environment, sun: DirectionalLight3D, k: float) -> void:
	k = clampf(k, 0.0, 1.0)
	if env.sky == null:
		env.background_mode = Environment.BG_SKY
		env.sky = Sky.new()
		env.sky.sky_material = ProceduralSkyMaterial.new()
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.fog_enabled = true
		env.adjustment_enabled = true
		env.glow_enabled = true
		env.glow_intensity = 0.5
		env.glow_hdr_threshold = 1.0
	var psm := env.sky.sky_material as ProceduralSkyMaterial
	if psm != null:
		psm.sky_top_color = Color(0.46, 0.52, 0.62).lerp(Color(0.42, 0.52, 0.66), k)
		psm.sky_horizon_color = Color(0.92, 0.80, 0.62).lerp(Color(0.98, 0.80, 0.55), k)
		psm.ground_horizon_color = Color(0.40, 0.32, 0.22).lerp(Color(0.66, 0.52, 0.36), k)
		psm.ground_bottom_color = Color(0.30, 0.24, 0.17)
		psm.sky_energy_multiplier = lerpf(1.6, 1.45, k)
		psm.sun_angle_max = 18.0
	env.fog_light_color = Color(0.60, 0.58, 0.48).lerp(Color(0.86, 0.70, 0.50), k)
	env.fog_density = lerpf(0.0095, 0.0022, k)
	env.fog_sun_scatter = 0.35
	env.fog_sky_affect = 0.3
	env.ambient_light_color = Color(0.50, 0.52, 0.46).lerp(Color(0.62, 0.54, 0.44), k)
	env.ambient_light_energy = lerpf(0.55, 0.62, k)
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0
	env.adjustment_saturation = lerpf(1.0, 1.05, k)
	env.adjustment_contrast = lerpf(1.22, 1.15, k)
	sun.rotation_degrees = Vector3(lerpf(-14.0, -16.0, k), 160.0, 0.0)
	sun.light_color = Color(1.0, 0.82, 0.62).lerp(Color(1.0, 0.80, 0.56), k)
	sun.light_energy = lerpf(2.0, 2.3, k)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0


## Dry tan wagon-road dirt, world-tiled.
static func desert_ground_mat() -> StandardMaterial3D:
	var m: StandardMaterial3D = _tex_mat("tex_desert.jpg", Color(0.92, 0.82, 0.66), 0.22, "res://src/episode2/assets/textures/tex_gravel.jpg")
	m.roughness = 0.97
	return Ep2Pbr.relief(m, "bank_dry")


# --- the desert around the town (built identically by the woods and the town chamber) -------------------------------------

static func _hash01(x: float, z: float, k: float) -> float:
	var h: float = sin(x * 12.9898 * k + z * 78.233) * 43758.5453
	return h - floor(h)


static func _road_dist(p: Vector2, road: Array) -> float:
	var best: float = 1e9
	for i in range(road.size() - 1):
		var a: Vector2 = road[i]
		var b: Vector2 = road[i + 1]
		if maxf(a.y, b.y) < p.y - 60.0 or minf(a.y, b.y) > p.y + 60.0:
			continue
		var ab: Vector2 = b - a
		var t: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		best = minf(best, p.distance_to(a + ab * t))
	return best


## Gold-rush country from the last pines (forest_end_z - 100) to world_end_z: dry sage scrub in 60 m slices with draw distances,
## boulders, and mesas / rock hills on the horizon. Deterministic (hashed), so two rooms building it get the very same desert.
static func build_desert(parent: Node3D, road: Array, forest_end_z: float, world_end_z: float, scrub_mesh: Mesh, rock_mesh: Mesh,
		scrub_mat: Material, rock_mat: Material, z_from: float = -1e9, also_clear: Array = []) -> void:
	# also_clear: more roads (arrays of Vector2) the scrub and rocks keep off - the auction fork's branch (New Fixes C7)
	var rocks: Array = []
	var sp_clear: bool = Ep2Extras.has(Ep2Extras.STOCKPILE)
	var z: float = forest_end_z - 100.0
	while z < world_end_z:
		if z + 60.0 < z_from:
			z += 60.0
			continue
		var xf_s: Array = []
		var x: float = -160.0
		while x <= 160.0:
			var h1: float = _hash01(x, z, 11.3)
			var h2: float = _hash01(z, x, 13.7)
			var p := Vector2(x + (h1 - 0.5) * 6.0, z + (h2 - 0.5) * 6.0)
			var near_road: float = _road_dist(p, road)
			for extra in also_clear:
				near_road = minf(near_road, _road_dist(p, extra))
			var in_town: bool = (absf(p.x) < 26.0 and p.y > TOWN_Z - 6.0 and p.y < TOWN_Z + 90.0) \
				or (p.y > RIVER_Z - RIVER_W and p.y < TRACK_Z + 8.0) \
				or JAIL_CLEAR.has_point(p) or (sp_clear and STOCKPILE_CLEAR.has_point(p)) \
				or Ep2StableYard.PADDOCK.grow(6.0).has_point(p) or Ep2StableYard.ACCESS_CLEAR.has_point(p)
			var open_k: float = clampf((p.y - (forest_end_z - 100.0)) / 120.0, 0.0, 1.0)      # scrub takes over as the pines thin
			if near_road > 3.5 and not in_town and h1 < 0.55 * open_k:
				var sc: float = 0.6 + 0.9 * h2
				xf_s.append(Transform3D(Basis(Vector3.UP, h1 * TAU) * Basis.from_scale(Vector3(sc, sc * (0.6 + 0.5 * h1), sc)), Vector3(p.x, -0.05, p.y)))
			if near_road > 6.0 and not in_town and h2 > 0.965:
				rocks.append(Transform3D(Basis(Vector3.UP, h2 * TAU) * Basis.from_scale(Vector3.ONE * (0.8 + 2.6 * h1)), Vector3(p.x, -0.3, p.y)))
			x += 4.0
		if scrub_mesh != null and not xf_s.is_empty():
			var mm := _multi(parent, scrub_mesh, xf_s, scrub_mat, 150.0)
			mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mm.name = "DesertScrub_%d" % int(z)
		z += 60.0
	if rock_mesh != null and not rocks.is_empty():
		_multi(parent, rock_mesh, rocks, rock_mat, 220.0).name = "DesertRocks"
	# mesas and rock hills on the horizon (no draw distance: they ARE the horizon)
	if rock_mesh != null:
		_multi(parent, rock_mesh, mesa_transforms(rock_mesh.get_aabb()), rock_mat, 0.0).name = "Mesas"


## MESAS NEVER STAND ON A ROAD (FIX THE SHIT 4 J14, founder 2026-12-14: "I told you not to put the fucking mountain in the road and if
## you do make it a tunnel"). The desert's mesas are scatter, not a landform the map draws, so the founder's rule is "misplaced -> move
## it", never a tunnel. Mesa 3 of the old layout (town (281, 1281), 16.5 m tall, 86 x 69 m) stood across the auction road 100-150 m past
## the fork: the trail carries the town's own visuals from Dude's (LakeTrailChamber.adopt_departure) and the auction road carries the
## trail's (AuctionRoadChamber.adopt_trail), so in a continuous run it rose out of the road beside him. A playtest preset builds the trail
## without the town, so the F9 sweep never saw it. Now every mesa is pushed off every road in the town's frame - the woods ride, the lake
## trail, and the whole auction road out to the porch with the 24 m either side he may roam - until its footprint is ROAD_CLEAR_M clear.
## Deterministic (the town and the woods build the very same desert). The gate is tests/ep2_mountain_off_road_test.
const MESA_ROAD_CLEAR_M := 30.0
static func mesa_transforms(rock_box: AABB) -> Array:
	var mesas: Array = []
	for k in 16:
		var side: float = -1.0 if k % 2 == 0 else 1.0
		var mz: float = 1050.0 + float(k) * 70.0 + 30.0 * _hash01(float(k), 3.0, 2.0)
		var mx: float = side * (190.0 + 160.0 * _hash01(float(k), 7.0, 5.0))
		var sc2: float = 26.0 + 30.0 * _hash01(float(k), 1.0, 9.0)
		mesas.append(Transform3D(Basis(Vector3.UP, float(k)) * Basis.from_scale(Vector3(sc2 * 1.6, sc2 * 0.55, sc2 * 1.2)), Vector3(mx, -sc2 * 0.12, mz)))
	for k in 6:
		var sc3: float = 60.0 + 25.0 * float(k % 3)
		mesas.append(Transform3D(Basis(Vector3.UP, float(k) * 1.3) * Basis.from_scale(Vector3(sc3 * 1.8, sc3 * 0.5, sc3)), Vector3(-260.0 + 105.0 * float(k), -sc3 * 0.1, 2050.0)))
	var roads: Array = town_frame_roads()
	for i in mesas.size():
		var xf: Transform3D = mesas[i]
		for step in 80:
			var near: Vector2 = mesa_road_hit(xf, rock_box, roads, MESA_ROAD_CLEAR_M)
			if near.x == INF:
				break
			var away := Vector2(xf.origin.x - near.x, xf.origin.z - near.y)
			away = away.normalized() if away.length() > 0.01 else Vector2(1, 0)
			xf.origin += Vector3(away.x, 0.0, away.y) * 5.0
		mesas[i] = xf
	return mesas


## Every road in the town's frame, as lines of Vector2 (x, z) sampled every 2 m: the woods ride into town (WoodsQuadChamber.RIDE_TRAIL),
## the lake trail from Dude's (Ep2LakeRoad.POINTS + ORIGIN) and the auction road from the fork to past the porch (the road room's line).
static func town_frame_roads() -> Array:
	var ride: Array = WoodsQuadChamber.RIDE_TRAIL.duplicate()
	var trail: Array = []
	for p in Ep2LakeRoad.POINTS:
		trail.append(Vector2((p as Vector2).x + Ep2LakeRoad.ORIGIN.x, (p as Vector2).y + Ep2LakeRoad.ORIGIN.z))
	var auction: Array = []
	var f: Vector3 = Ep2LakeRoad.fork_point() + Ep2LakeRoad.ORIGIN
	for k in range(0, 441, 20):
		auction.append(Vector2(f.x + sin(Ep2LakeRoad.FORK_YAW) * float(k), f.z + cos(Ep2LakeRoad.FORK_YAW) * float(k)))
	return [_dense(ride), _dense(trail), _dense(auction)]


static func _dense(line: Array) -> Array:
	var out: Array = []
	for i in range(1, line.size()):
		var a: Vector2 = line[i - 1]
		var b: Vector2 = line[i]
		var n: int = maxi(1, int(ceil(a.distance_to(b) / 2.0)))
		for j in n:
			out.append(a.lerp(b, float(j) / float(n)))
	if not line.is_empty():
		out.append(line[-1])
	return out


## The first road point (x, z) within `clear` metres of the mesa's footprint (its rock box, grown by `clear` in world metres on every
## horizontal side), or Vector2(INF, INF) when every road is clear of it.
static func mesa_road_hit(xf: Transform3D, rock_box: AABB, roads: Array, clear: float) -> Vector2:
	var sc: Vector3 = xf.basis.get_scale()
	var grown := AABB(rock_box.position - Vector3(clear / sc.x, 0.0, clear / sc.z), rock_box.size + Vector3(2.0 * clear / sc.x, 0.0, 2.0 * clear / sc.z))
	var inv: Transform3D = xf.affine_inverse()
	var best := Vector2(INF, INF)
	var best_d := INF
	for line in roads:
		for q in line:
			var local: Vector3 = inv * Vector3((q as Vector2).x, 0.0, (q as Vector2).y)
			if local.x >= grown.position.x and local.x <= grown.end.x and local.z >= grown.position.z and local.z <= grown.end.z:
				var dd: float = (q as Vector2).distance_to(Vector2(xf.origin.x, xf.origin.z))
				if dd < best_d:
					best_d = dd
					best = q
	return best


static func _multi(parent: Node3D, mesh: Mesh, xforms: Array, mat: Material, draw_dist: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	if draw_dist > 0.0:
		mmi.visibility_range_end = draw_dist
		mmi.visibility_range_end_margin = 12.0
	parent.add_child(mmi)
	return mmi


## The desert scrub: the founder's sage card (Muapi, keyed) on the wind shader, else the woods' fern card tinted dry.
static func scrub_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/episode2/art/ep2_foliage_wind.gdshader")
	var card: String = TEX_DIR + "card_sage.png"
	var fern: String = "res://src/episode2/assets/woods/tex_woods_fern.png"
	if ResourceLoader.exists(card):
		m.set_shader_parameter("albedo_tex", load(card))
		m.set_shader_parameter("tint", Color(1.0, 1.0, 1.0))
	else:
		if ResourceLoader.exists(fern):
			m.set_shader_parameter("albedo_tex", load(fern))
		m.set_shader_parameter("tint", Color(0.95, 0.82, 0.52))
	m.set_shader_parameter("sway", 0.05)
	m.set_shader_parameter("speed", 1.4)
	m.set_shader_parameter("bend_height", 1.0)
	m.set_shader_parameter("flutter", 0.012)
	return m


## K6 (founder 2026-12-15, image3: "Make the mountain an actual mountain. Not bricked. Remove the bricks."): the mesas, rocks and the
## plateau wore tex_sandstone.jpg, which is a photo of a laid brick wall (mortar and all). They now wear tex_desert_rock.jpg, a natural
## weathered sandstone (tools/ep2_forge/make_desert_rock_tex.py). tex_sandstone stays only on real masonry ("Sandstone" kit walls).
## Gate: tests/ep2_fix5_world_sense_test (no natural rock uses the brick photo).
const DESERT_ROCK_TEX := "tex_desert_rock.jpg"
static func desert_rock_mat() -> StandardMaterial3D:
	return _tex_mat(DESERT_ROCK_TEX, Color(0.96, 0.82, 0.66), 0.06, "res://src/episode2/assets/woods/tex_woods_floor.jpg")


## The kit meshes the desert needs, from the woods' kit (the same meshes the woods use): [scrub card mesh, rock mesh].
static func desert_meshes() -> Array:
	var fern: Mesh = null
	var rock: Mesh = null
	var fk: String = "res://src/episode2/assets/woods/forest_kit.glb"
	if ResourceLoader.exists(fk):
		var r: Node = (load(fk) as PackedScene).instantiate()
		var mi: MeshInstance3D = r.find_child("Fern", true, false) as MeshInstance3D
		if mi != null:
			fern = mi.mesh
		r.free()
	if ResourceLoader.exists(ROCK):
		var rr: Node = (load(ROCK) as PackedScene).instantiate()
		for n in rr.find_children("*", "MeshInstance3D", true, false):
			if (n as MeshInstance3D).mesh != null:
				rock = (n as MeshInstance3D).mesh
				break
		rr.free()
	return [fern, rock]
