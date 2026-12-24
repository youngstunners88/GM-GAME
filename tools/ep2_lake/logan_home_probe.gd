extends Node
## Calls Logan ashore from every part of his routine and prints how he gets home: each state's time, the largest one-frame moves and the ramp's clearance.
##   <godot> --headless --path . res://tools/ep2_lake/logan_home_probe.tscn -- [from=ROW:4 ...]
const DT := 1.0 / 30.0
var chamber: LogansLakeChamber

func _ready() -> void:
	chamber = load("res://src/episode2/chamber/logans_lake.tscn").instantiate()
	add_child(chamber)
	chamber.set_physics_process(false)
	chamber.bind_armory(Ep2ArmoryState.new())
	chamber.setup(0, [], 0)
	await get_tree().process_frame
	var picks: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("from="): picks.append(a.substr(5))
	if picks.is_empty(): picks = ["WALK_TO_BOAT:2", "BOARD:2.5", "ROW:3", "ROW:15", "SETTLE:2.5", "FISH:6", "FISH:18"]
	for p in picks: _run(str(p).get_slice(":", 0), float(str(p).get_slice(":", 1)))
	get_tree().quit()

func _go(b: Ep2LoganSkiff) -> void:
	b.actor.step(DT)
	b.advance(DT, true)
	if not b._contact_state(): b.actor.anim_player().advance(DT)

func _run(from: String, wait: float) -> void:
	var b: Ep2LoganSkiff = chamber._skiff
	b.reset_routine()
	var guard := 0
	while b.State.keys()[b.state] != from and guard < 4000: _go(b); guard += 1
	for i in int(wait / DT): _go(b)
	b.call_ashore()
	var t := 0.0
	var log := []
	var was := -1
	var since := 0.0
	var worst := {"boat": 0.0, "yaw": 0.0, "hips": 0.0, "hand": 0.0, "palm": 0.0, "oar": 0.0}
	var hips: Vector3 = b._pose_world("Hips").origin
	var hand: Vector3 = b._pose_world("RightHand").origin
	var at: Vector3 = b.boat.position
	var yaw: float = b.boat.rotation.y
	var oar: Vector3 = b.oars[0].rotation
	var when := {}
	while b.state != b.State.MOORED and t < 120.0:
		if b.state != was:
			if was >= 0: log.append("%s %.1f" % [b.State.keys()[was], t - since])
			was = b.state
			since = t
		_go(b); t += DT
		var now := {"boat": b.boat.position.distance_to(at), "yaw": absf(wrapf(b.boat.rotation.y - yaw, -PI, PI)), "hips": b._pose_world("Hips").origin.distance_to(hips),
			"hand": b._pose_world("RightHand").origin.distance_to(hand), "oar": (b.oars[0].rotation - oar).length(),
			"palm": b.palm_position("Left").distance_to(b.grips[0].global_position) if b.state == b.State.ROW_HOME else 0.0}
		for k in now:
			if float(now[k]) > float(worst[k]): worst[k] = now[k]; when[k] = "%s@%.1f" % [b.State.keys()[b.state], t]
		hips = b._pose_world("Hips").origin; hand = b._pose_world("RightHand").origin; at = b.boat.position; yaw = b.boat.rotation.y; oar = b.oars[0].rotation
	print("HOME from %s+%.1f in %.1f s: %s" % [from, wait, t, str(log)])
	print("   worst per frame ", worst, " when ", when, " ends ", b.actor.position, " ashore=", b.is_ashore())
