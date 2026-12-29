class_name Ep2AuctionFar
extends Node3D
## The auction grounds on the skyline of the town: the hall, its smoke, pennants and gate where AuctionRoadChamber builds them.
## The lake trail and the auction road draw their own; while the town's visuals are lent to one of them this copy hides itself.

const NAME := "AuctionOnTheSkyline"

var _rig: AuctionRoadChamber                       # used as the builder of its own pieces; never in the tree


func _init() -> void:
	name = NAME
	transform = Transform3D(Basis.IDENTITY, Ep2LakeRoad.ORIGIN) * AuctionRoadChamber.trail_xform().affine_inverse()


## The porch in the town's frame, on the ground.
static func porch_in_town() -> Vector3:
	return Ep2LakeRoad.ORIGIN + Ep2LakeRoad.fork_point() + Vector3(sin(AuctionRoadChamber.ROAD_YAW), 0.0, cos(AuctionRoadChamber.ROAD_YAW)) * AuctionRoadChamber.PORCH_S


func _enter_tree() -> void:
	visible = _own_room()


func _own_room() -> bool:
	var n: Node = get_parent()
	while n != null:
		if n is LakeTrailChamber or n is AuctionRoadChamber:
			return false
		n = n.get_parent()
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_drop_rig()


func build() -> void:
	if not Ep2Extras.has(Ep2AuctionHouse.KIT):
		return
	await Ep2Slice.warm(Ep2AuctionHouse.KIT)
	_rig = AuctionRoadChamber.new()
	_rig._visuals = self
	_rig._far_markers()
	if Ep2Slice.due(): await Ep2Slice.next()
	_rig._build_gate()
	if Ep2Slice.due(): await Ep2Slice.next()
	var hall: Node3D = Ep2AuctionHouse.far_shell()
	hall.name = "AuctionHouse"
	hall.position = _rig.at(AuctionRoadChamber.PORCH_S)
	hall.rotation.y = AuctionRoadChamber.ROAD_YAW
	add_child(hall)
	for mi in find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drop_rig()


func _drop_rig() -> void:
	if is_instance_valid(_rig):
		_rig._visuals = null
		_rig.free()
	_rig = null
