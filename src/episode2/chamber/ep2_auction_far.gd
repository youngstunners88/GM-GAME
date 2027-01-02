class_name Ep2AuctionFar
extends Node3D
## The auction grounds on the skyline of the town: the hall, its smoke and gate where AuctionRoadChamber builds them.
## The lake trail and the auction road draw their own; while the town's visuals are lent to one of them this copy hides itself.

const NAME := "AuctionOnTheSkyline"

var _rig: AuctionRoadChamber                       # used as the builder of its own pieces; never in the tree


func _init() -> void:
	name = NAME
	transform = Transform3D(Basis.IDENTITY, Ep2LakeRoad.ORIGIN) * AuctionRoadChamber.trail_xform().affine_inverse()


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
	set_process(false)
	AuctionRoadChamber.add_far_markers(self, true)
	if not Ep2Extras.has(Ep2AuctionHouse.KIT):
		set_process(true)
		return
	await _build_hall()


func _process(_delta: float) -> void:
	if Ep2Extras.state() == "ready":
		set_process(false)
		if Ep2Extras.has(Ep2AuctionHouse.KIT):
			_build_hall()


func _build_hall() -> void:
	await Ep2Slice.warm(Ep2AuctionHouse.KIT)
	_rig = AuctionRoadChamber.new()
	_rig._visuals = self
	if Ep2Slice.due(): await Ep2Slice.next()
	_rig._build_gate()
	if Ep2Slice.due(): await Ep2Slice.next()
	var hall: Node3D = Ep2AuctionHouse.far_shell(false)
	hall.name = "AuctionHouse"
	hall.transform = AuctionRoadChamber.porch_transform()
	add_child(hall)
	var beyond := Node3D.new()
	beyond.transform = AuctionRoadChamber.porch_transform()
	add_child(beyond)
	await Ep2Cemetery.build(beyond, true)
	await Ep2TrainStation.build_road(beyond, true)
	Ep2TrainStation.build_far(beyond)
	for mi in find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drop_rig()


func _drop_rig() -> void:
	if is_instance_valid(_rig):
		_rig._visuals = null
		_rig.free()
	_rig = null
