class_name Ep2TownBridge
extends RefCounted
## INFERNO'S ROAD TO BLONDIE'S AND HIS BRIDGE (New Fixes C5, founder 2026-11-29: "Inferno arrives through the Reserve. What the fuck he
## must drive around it. I'm assuming that he is also driving through it to go to Blondie. He must drive over a bridge that crosses the
## river and railway and the bridge must be on the map.")
##
## The old road ran (16, 1478) -> (70, 1500): straight across the Reserve's plinth (x 34.1..41.9, z 1481.1..1489.9). The road now leaves
## the street between the church and the Reserve (x 16), runs BEHIND both (z 1496, the walkable town ends at z 1495), and turns south
## onto a timber trestle at x 96 that climbs over the river (z 1511..1533) to a deck 6 m above the rails (z 1546) and comes down beyond
## them, clear of Fort Knox's hill (its foot reaches x 80). Blondie's lies on down that road. One road for both legs: the drop-off
## ride-off out of the woods room (WoodsQuadChamber) and the ride back in and out again in the town (GoldTownChamber).
##
## The bridge is a kit (tools/ep2_cad/bridge_cad.py -> tools/ep2_blender/build_bridge.py -> extras/town/bridge_kit.glb, streamed): a 4 m
## deck bay, trestle bents 2 / 4 / 7 m tall, an 8 m girder bay over the rails, a stone abutment. build() instances them along the deck
## profile below, so the drawn deck and the road's heights are one function (deck_y) and the quad's wheels sit on the planks.

const KIT := "res://src/episode2/extras/town/bridge_kit.glb"
const X := 96.0                       # the crossing's centre line
const Z_NORTH := 1497.0               # the town-side abutment (deck end)
const Z_SOUTH := 1597.0               # the far abutment
const Z_TOP_N := 1538.0               # the deck levels out here (north)...
const Z_TOP_S := 1556.0               # ...and starts down here (south)
const DECK_TOP := 6.0                 # plank top over the rails (the train's stack clears it)
const DECK_FOOT := 0.25               # plank top on the abutments
const RAIL_SPAN := Vector2(1542.0, 1550.0)   # the girder bay over the track (TRACK_Z 1546): no bent stands on the rails
const BAY := 4.0
const BENTS := [2, 4, 7]              # bent heights in the kit (posts below the cap); a taller bent is sunk into the ground

## Town -> Blondie's (the drop-off ride-off and the ride back out). QUAD_IN is the same road reversed, up to the street.
const ROAD_OUT: Array = [Vector3(0.0, 0.0, 1440.0), Vector3(2.0, 0.0, 1466.0), Vector3(16.0, 0.0, 1478.0), Vector3(16.0, 0.0, 1496.0),
	Vector3(60.0, 0.0, 1496.0), Vector3(X, 0.0, 1494.0), Vector3(X, DECK_FOOT, Z_NORTH), Vector3(X, DECK_TOP, Z_TOP_N),
	Vector3(X, DECK_TOP, Z_TOP_S), Vector3(X, DECK_FOOT, Z_SOUTH), Vector3(X, 0.0, 1600.0), Vector3(X, 0.0, 1660.0), Vector3(X, 0.0, 1760.0)]

static var drawn: bool = false


## The plank top's height at z on the crossing (0 off it).
static func deck_y(z: float) -> float:
	if z < Z_NORTH or z > Z_SOUTH:
		return 0.0
	if z <= Z_TOP_N:
		return lerpf(DECK_FOOT, DECK_TOP, (z - Z_NORTH) / (Z_TOP_N - Z_NORTH))
	if z <= Z_TOP_S:
		return DECK_TOP
	return lerpf(DECK_TOP, DECK_FOOT, (z - Z_TOP_S) / (Z_SOUTH - Z_TOP_S))


## Draw the bridge into `root` (every room that draws the town calls this through Ep2GoldTown.build, so they agree). Streamed: where the
## extras are not mounted nothing is drawn (the road still runs; nobody can walk out there, the town ends at z 1495).
static func build(root: Node3D) -> void:
	drawn = false
	if not ResourceLoader.exists(KIT):
		return
	var kit: Node3D = (load(KIT) as PackedScene).instantiate() as Node3D
	var bridge := Node3D.new()
	bridge.name = "InfernoBridge"
	root.add_child(bridge)
	# deck bays, segment by segment so a bay never bends across a change of slope
	for seg in [[Z_NORTH, Z_TOP_N], [Z_TOP_N, Z_TOP_S], [Z_TOP_S, Z_SOUTH]]:
		var za: float = seg[0]
		var zb: float = seg[1]
		var ya: float = deck_y(za)
		var yb: float = deck_y(zb)
		var run: float = Vector2(zb - za, yb - ya).length()
		var n: int = maxi(1, int(ceil(run / BAY - 0.05)))
		var pitch: float = -atan2(yb - ya, zb - za)
		for i in n:
			var z0: float = lerpf(za, zb, float(i) / float(n))
			_put(bridge, kit, "Bridge_Deck", Transform3D(Basis(Vector3.RIGHT, pitch) * Basis.from_scale(Vector3(1.0, 1.0, run / (float(n) * BAY))),
				Vector3(X, lerpf(ya, yb, float(i) / float(n)), z0)))
	# bents at the bay joints (every 4 m), except on the track's span, which a girder bay carries
	var z: float = Z_NORTH + BAY
	while z < Z_SOUTH - 0.5:
		var y: float = deck_y(z)
		var need: float = y - 0.84                      # post length from the cap down to the ground
		if need > 0.3 and (z < RAIL_SPAN.x - 0.1 or z > RAIL_SPAN.y + 0.1):
			var h: int = BENTS[BENTS.size() - 1]
			for b in BENTS:
				if float(b) >= need:
					h = b
					break
			_put(bridge, kit, "Bridge_Bent_%d" % h, Transform3D(Basis.IDENTITY, Vector3(X, y, z)))
		z += BAY
	for zr in [RAIL_SPAN.x, RAIL_SPAN.y]:
		_put(bridge, kit, "Bridge_Bent_7", Transform3D(Basis.IDENTITY, Vector3(X, DECK_TOP, zr)))
	_put(bridge, kit, "Bridge_Girder", Transform3D(Basis.IDENTITY, Vector3(X, DECK_TOP, RAIL_SPAN.x)))
	_put(bridge, kit, "Bridge_Abut", Transform3D(Basis(Vector3.UP, PI), Vector3(X, DECK_FOOT, Z_NORTH)))    # under the north ramp's foot
	_put(bridge, kit, "Bridge_Abut", Transform3D(Basis.IDENTITY, Vector3(X, DECK_FOOT, Z_SOUTH)))           # under the south ramp's foot
	Ep2GoldTown._apply_mats(bridge)
	kit.free()
	drawn = true


static func _put(parent: Node3D, kit: Node3D, piece: String, xf: Transform3D) -> void:
	var src: Node3D = kit.find_child(piece, true, false) as Node3D
	if src == null:
		return
	var n: Node3D = src.duplicate() as Node3D
	n.name = "%s_%d" % [piece, parent.get_child_count()]
	n.transform = xf
	parent.add_child(n)
