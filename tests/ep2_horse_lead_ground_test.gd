extends Node
## EP2 HORSE LEAD GROUND: on the horse's first walk from where he slid off to the water, every hoof stays on the ground that is drawn
## (the lake terrain mesh, or the lake bed under the water), never sunk into it or floating over it.
## Run: godot --headless res://tests/ep2_horse_lead_ground_test.tscn
const LAKE := preload("res://src/episode2/chamber/logans_lake.tscn")
const DT := 1.0 / 30.0
const HOOVES := ["FL_ho", "FR_ho", "HL_ho", "HR_ho"]
var failures := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	print("EP2_HORSE_LEAD_GROUND")
	for start in [Vector3(-8, 0, -13), Vector3(-4, 0, -6), Vector3(-10, 0, 2)]:
		await _walk_from(start)
	print("EP2_HORSE_LEAD_GROUND: %s" % ("ALL PASS" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(1 if failures > 0 else 0)


## The ground a hoof at `p` is seen standing on.
func _drawn(p: Vector3) -> float:
	return Ep2LakeLandform.drawn_height(p.x, p.z)


func _walk_from(start: Vector3) -> void:
	var c: LogansLakeChamber = LAKE.instantiate() as LogansLakeChamber
	c.handoff = {"arrived_mounted": true, "lake_player": start, "lake_horse_yaw": 0.6}
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(Ep2ArmoryState.post_hideout())
	c.setup(0, [], 0)
	await get_tree().process_frame
	var horse: Node3D = c.get_horse_node()
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(horse)
	var sole: float = Ep2SpatialFit.sole_offset(horse)
	var worst_sink: float = 0.0
	var worst_float: float = 0.0
	var where: String = ""
	var frames: int = 0
	for i in 30 * 25:
		c.step(DT)
		await get_tree().process_frame
		if c.get_horse_state() != "lead":
			break
		frames += 1
		if sk == null:
			continue
		for name in HOOVES:
			var b: int = sk.find_bone(name)
			if b < 0:
				continue
			var p: Vector3 = Ep2SpatialFit.bone_world(sk, b).origin
			var gap: float = (p.y - sole - _drawn(p)) * 100.0
			if gap < worst_sink:
				worst_sink = gap
				where = "%s at (%.1f, %.1f) frame %d clip %s" % [name, p.x, p.z, i, c.get_horse_clip()]
			worst_float = maxf(worst_float, gap)
	print("  from %s: %d frames walking, deepest %.1f cm (%s), highest %.1f cm" % [str(start), frames, worst_sink, where, worst_float])
	check("from %s the horse walks to the water and drinks" % str(start), c.get_horse_state() == "drink", c.get_horse_state())
	check("...no hoof sinks into the ground on the way (deepest %.1f cm)" % worst_sink, worst_sink > -6.0, where)
	check("...no hoof walks on air (highest %.1f cm)" % worst_float, worst_float < 14.0)
	c.queue_free()
	await get_tree().process_frame
