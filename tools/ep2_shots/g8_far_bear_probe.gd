extends Node
## G8 (FIX THE SHIT 2): "shooting one of the bears from a distance. It only dies when you get closer. If a bear is shot it should
## react period." Fires ONE aimed round (down the sights, no sway) at a real woods bear standing at 10..165 m and logs what the bear
## does on that frame and the next second: hp, awareness, pose, blood, and how far its body moved. Run:
##   .godot-cache/Godot_v4.3-stable_linux.x86_64 --headless --path . res://tools/ep2_shots/g8_far_bear_probe.tscn
const WOODS := preload("res://src/episode2/chamber/woods_quad.tscn")
const RANGES := [10.0, 25.0, 50.0, 80.0, 100.0, 120.0, 150.0, 165.0]


func _aim(w: WoodsQuadChamber, br: Ep2BearBrain) -> void:
	var eye: Vector3 = w._player_pos + Vector3(0.0, w.eye_height, 0.0)
	var t: Vector3 = br.actor.position + Vector3(0.0, br.actor.height_m * 0.55, 0.0) - eye
	w._look_yaw = atan2(t.x, t.z)
	w._look_pitch = atan2(t.y, Vector2(t.x, t.z).length())


func _ready() -> void:
	var name: String = "Grizz"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("bear="): name = a.substr(5)
	var rows: Array = []
	for d in RANGES:
		var w: WoodsQuadChamber = WOODS.instantiate() as WoodsQuadChamber
		add_child(w)
		w.setup(0, [], 0)
		await get_tree().process_frame
		var br: Ep2BearBrain = w.get_bear(name)
		# a clear lane: the player and the bear on the open logging road, nothing else awake
		w._player_pos = Vector3(0.0, 0.0, 40.0)
		br.actor.stop()
		br.actor.position = w._player_pos + Vector3(0.0, 0.0, d)
		br.aware = Ep2BearBrain.Aware.UNAWARE
		Ep2BearKit.pose(br.actor, "idle")
		for o in w.get_bears():
			if o != br: (o as Ep2BearBrain).actor.position += Vector3(400.0, 0.0, 0.0)
		w._tree_grid = {}
		w.set_aim(true)
		for i in 40: w.step(1.0 / 30.0)    # settle into the sights
		var hp0: int = br.hp
		var p0: Vector3 = br.actor.position
		_aim(w, br)
		w.set("_rng", RandomNumberGenerator.new())
		var fired: bool = w.shoot()
		var hp1: int = br.hp
		var pose1: String = Ep2BearKit.pose_name(br.actor)
		var aware1: int = br.aware
		var moved: float = 0.0
		for i in 30:
			w.step(1.0 / 30.0)
			moved = maxf(moved, br.actor.position.distance_to(p0))
		var row := "d=%5.0f m fired=%s visible=%s hp %d->%d aware %s pose '%s' | after 1 s: aware %s pose '%s' moved %.2f m" % [d, fired,
			br.actor.visible, hp0, hp1, Ep2BearBrain.Aware.keys()[aware1], pose1, Ep2BearBrain.Aware.keys()[br.aware],
			Ep2BearKit.pose_name(br.actor), moved]
		print("G8 ", row)
		rows.append(row)
		w.queue_free()
		await get_tree().process_frame
	get_tree().quit(0)
