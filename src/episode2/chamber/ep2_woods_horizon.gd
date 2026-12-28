class_name Ep2WoodsHorizon
extends RefCounted

const NAME := "ExistingWoodsHorizon"
const PIECES := ["LoggingRoad", "SneakTrail", "LiftPad"]
const EDGE_Z := 760.0
const WING := "ForestWing"


## Copy `woods`' forest and road into `into` once, at `offset` (the woods' world origin in `into`'s frame). Pieces named in `skip`
## stay out (a room with its own floor leaves the forest floor behind). Returns the backdrop node, or null without a wood.
static func adopt(into: Node3D, woods: Node3D, offset: Vector3, skip: Array = []) -> Node3D:
	if into == null or woods == null or not is_instance_valid(woods):
		return null
	var existing: Node3D = into.get_node_or_null(NAME) as Node3D
	if existing != null:
		return existing
	var src: Node3D = woods.get("_visuals") as Node3D
	if src == null:
		return null
	var backdrop := Node3D.new()
	backdrop.name = NAME
	into.add_child(backdrop)
	backdrop.position = offset
	for child in src.get_children():
		var n: String = str(child.name)
		if n in skip:
			continue
		if n.begins_with("Forest") or n in PIECES:
			var copy: Node = child.duplicate()
			if copy is MultiMeshInstance3D and woods is WoodsQuadChamber:
				(copy as MultiMeshInstance3D).multimesh = (woods as WoodsQuadChamber).own_planting(child)
			backdrop.add_child(copy)
			if copy is GeometryInstance3D and (copy as GeometryInstance3D).visibility_range_end > 0.0 and (slice_far_z(n) >= EDGE_Z or n.begins_with(WING)):
				(copy as GeometryInstance3D).visibility_range_end = 0.0
	return backdrop


## The far (town-side) end of a forest slice's trees (trunks and crowns; ferns are not seen at that distance), from its name ("ForestTrunks_13": slice 13 of the wood's CHUNK_Z-deep slices from
## FOREST_Z0); -INF for anything else. By name, not by bounds: a MultiMesh's bounds are empty in a headless run.
static func slice_far_z(slice_name: String) -> float:
	var i: int = slice_name.rfind("_")
	if not (slice_name.begins_with("ForestTrunks_") or slice_name.begins_with("ForestCrowns_")) or i < 0 or not slice_name.substr(i + 1).is_valid_int():
		return -INF
	return WoodsQuadChamber.FOREST_Z0 + float(int(slice_name.substr(i + 1)) + 1) * WoodsQuadChamber.CHUNK_Z


## The road piece of a backdrop (tests and probes read it).
static func road(into: Node3D) -> MeshInstance3D:
	var b: Node3D = into.get_node_or_null(NAME) as Node3D if into != null else null
	return b.get_node_or_null("LoggingRoad") as MeshInstance3D if b != null else null
