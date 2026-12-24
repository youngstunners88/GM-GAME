extends Node
## Prints how far Logan's palms, hips and boots are from what they should touch, second by second: boarding, settling and one fishing cycle.
##   <godot> --headless --path . res://tools/ep2_lake/logan_contact_probe.tscn
const DT := 1.0 / 30.0

func _ready() -> void:
	var c: LogansLakeChamber = load("res://src/episode2/chamber/logans_lake.tscn").instantiate()
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(Ep2ArmoryState.new())
	c.setup(0, [], 0)
	await get_tree().process_frame
	var b: Ep2LoganSkiff = c._skiff
	c._staged = true
	var last := {}
	var worst := {}
	var t := 0.0
	var shown := -1
	var slip := 0.0
	var steps := 0
	while t < 130.0:
		c.step(DT)
		t += DT
		if b.state in [b.State.WALK_TO_BOAT, b.State.MOORED]: b.actor.anim_player().advance(DT)
		var name_now: String = b.State.keys()[b.state]
		var now := {}
		for bone in ["LeftHand", "RightHand", "LeftFoot", "RightFoot", "Hips", "Head"]: now[bone] = b._pose_world(bone).origin
		if not last.is_empty():
			for bone in now:
				var key: String = name_now + "/" + bone
				var d: float = (now[bone] as Vector3).distance_to(last[bone])
				if d > float((worst.get(key, [0.0, 0.0]) as Array)[0]): worst[key] = [d, t, b.board_blend * b.BOARD_SECONDS, b._settle_t, b._fish_c]
			if b.state == b.State.WALK_TO_BOAT and b.actor.is_walking():
				var toes: Array = [b._pose_world("LeftToeBase").origin, b._pose_world("RightToeBase").origin]
				if last.has("toes"):
					var low: int = 0 if toes[0].y < toes[1].y else 1
					var move: Vector3 = toes[low] - (last["toes"] as Array)[low]
					slip += Vector2(move.x, move.z).length()
					steps += 1
				now["toes"] = toes
		last = now
		var slot: int = int(t * 2.5)
		if slot != shown and b.state in [b.State.BOARD, b.State.SETTLE, b.State.FISH] and (b.state != b.State.FISH or b._fish_c < 4.0 or b._fish_c > 14.8) and (b.casts < 2 or "all" in OS.get_cmdline_user_args()):
			shown = slot
			var line: String = "%6.2f %-7s c=%5.2f" % [t, name_now, b.board_blend * b.BOARD_SECONDS if b.state == b.State.BOARD else (b._settle_t if b.state == b.State.SETTLE else b._fish_c)]
			for i in 2:
				var side: String = "Left" if i == 0 else "Right"
				line += "  %s oar %.3f rod %.3f" % [side[0], b.palm_position(side).distance_to(b.grips[i].global_position), b.palm_position(side).distance_to(b._fish_grips[i].global_position)]
			print(line, "  seat %.3f lean %.2f  lure %s out %.2f cast %.2f" % [b.seat_error(), b._lean, str(b.boat.to_local(b.bobber_world()).snapped(Vector3.ONE * .01)), b._line_out, b._cast])
		if b.state == b.State.UNSETTLE: break
	print("WALK planted boot slips ", slip / maxf(1.0, steps) / DT, " m/s; ended ", t)
	for key in worst: print("STEP %-26s %.3f m/frame at t=%.2f board=%.2f settle=%.2f fish=%.2f" % ([key] + worst[key]))
	get_tree().quit()
