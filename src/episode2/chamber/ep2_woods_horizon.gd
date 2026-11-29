class_name Ep2WoodsHorizon
extends RefCounted
## The wood he left, still standing on the horizon of the room he is in now: the parked woods room's own forest slices and its road,
## drawn (as copies sharing the same meshes) in the town and on the horse trail. One place in the world, seen from both sides, so the
## road back to the forest never ends at the edge of a room (founder 2026-11-29: "the road must not disappear when the player mounts
## Dude's horse"; "it must remain possible to return to the forest on foot or on horse").
## The copies only draw. Walking into the wood is the real woods room again (Ep2WorldRoutes hands him over at the town line).

const NAME := "ExistingWoodsHorizon"
const PIECES := ["LoggingRoad", "SneakTrail", "LiftPad"]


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
			backdrop.add_child(child.duplicate())
	return backdrop


## The road piece of a backdrop (tests and probes read it).
static func road(into: Node3D) -> MeshInstance3D:
	var b: Node3D = into.get_node_or_null(NAME) as Node3D if into != null else null
	return b.get_node_or_null("LoggingRoad") as MeshInstance3D if b != null else null
