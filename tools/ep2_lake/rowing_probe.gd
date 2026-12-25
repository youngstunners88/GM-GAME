extends Node
## Measures how Logan's boat carries its weight, frame by frame: speed, turning, sideways slide, blades in the water, hull trim, palms.
##   <godot> --headless --path . res://tools/ep2_lake/rowing_probe.tscn -- [csv=<file>] [fps=60]
var csv: FileAccess = null


func _ready() -> void:
	var fps: float = 60.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("csv="): csv = FileAccess.open(a.trim_prefix("csv="), FileAccess.WRITE)
		if a.begins_with("fps="): fps = float(a.trim_prefix("fps="))
	var dt: float = 1.0 / fps
	var c: LogansLakeChamber = load("res://src/episode2/chamber/logans_lake.tscn").instantiate()
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(Ep2ArmoryState.new())
	c.setup(0, [], 0)
	await get_tree().process_frame
	var b: Ep2LoganSkiff = c._skiff
	c._staged = true
	var guard := 0
	while b.state != b.State.ROW and guard < 6000:
		c.step(dt)
		guard += 1
		if b.state in [b.State.WALK_TO_BOAT, b.State.MOORED]: b.actor.anim_player().advance(dt)
	if csv != null: csv.store_line("t,state,x,z,speed,yaw,yaw_rate,crab_deg,pitch_deg,roll_deg,lean,phase,wet_l,wet_r,slip_l,slip_r,palm")
	_leg(b, c, dt, [b.State.ROW, b.State.SETTLE], "OUT")
	var off: float = 0.0
	var t := 0.0
	var corners := {}
	while t < 420.0:                                         # rowing and fishing by turns, right round the route
		b.advance(1.0 / 30.0, true)
		t += 1.0 / 30.0
		corners[b._route_i] = true
		var near: float = INF
		for i in b._route.size():
			var p: Vector3 = Geometry3D.get_closest_point_to_segment(b.boat.position * Vector3(1, 0, 1), b._route[i], b._route[(i + 1) % b._route.size()])
			near = minf(near, p.distance_to(b.boat.position * Vector3(1, 0, 1)))
		if t > 60.0: off = maxf(off, near)
	print("ROUTE 420 s: steered for %d of %d corners, never more than %.2f m off the line" % [corners.size(), b._route.size(), off])
	b.call_ashore()
	while b.state != b.State.ROW_HOME and guard < 12000:
		b.advance(dt, true)
		guard += 1
	_leg(b, c, dt, [b.State.ROW_HOME], "HOME")
	get_tree().quit()


func _leg(b: Ep2LoganSkiff, c: LogansLakeChamber, dt: float, states: Array, label: String) -> void:
	var at: Vector3 = b.boat.position
	var yaw: float = b.boat.rotation.y
	var v0: Vector3 = Vector3.ZERO
	var w0: float = 0.0
	var blades: Array = [b.blades[0].global_position, b.blades[1].global_position]
	var worst := {"accel": 0.0, "yaw_rate": 0.0, "yaw_accel": 0.0, "crab_deg": 0.0, "pitch_deg": 0.0, "palm": 0.0, "seat": 0.0, "speed": 0.0}
	var when := {}
	var far: float = 0.0
	var t: float = 0.0
	var drive_wet: int = 0
	var drive: int = 0
	var back_wet: int = 0
	var back: int = 0
	var slip: float = 0.0
	while b.state in states and t < 90.0:
		if label == "OUT": c.step(dt)
		else: b.advance(dt, true)
		if not b.state in states: break
		t += dt
		var v: Vector3 = (b.boat.position - at) / dt
		v.y = 0.0
		var w: float = wrapf(b.boat.rotation.y - yaw, -PI, PI) / dt
		var head := Vector3(sin(b.boat.rotation.y), 0, cos(b.boat.rotation.y))
		var crab: float = 0.0
		if v.length() > 0.1:
			crab = rad_to_deg(acos(clampf(absf(v.normalized().dot(head)), 0.0, 1.0)))
		var wet: Array = [false, false]
		var slide: Array = [0.0, 0.0]
		for i in 2:
			var p: Vector3 = b.blades[i].global_position
			wet[i] = b.to_local(p).y < b.WATER_Y
			var m: Vector3 = (p - (blades[i] as Vector3)) / dt
			slide[i] = Vector2(m.x, m.z).length()
			blades[i] = p
		var palm: float = maxf(b.palm_position("Left").distance_to(b.grips[0].global_position), b.palm_position("Right").distance_to(b.grips[1].global_position))
		var row: bool = b.state == b.State.ROW
		var now := {"accel": (v - v0).length() / dt, "yaw_rate": absf(w), "yaw_accel": absf(w - w0) / dt, "crab_deg": crab, "pitch_deg": absf(rad_to_deg(b.boat.rotation.x)),
			"palm": palm if b.state != b.State.SETTLE else 0.0, "seat": b.seat_error(), "speed": v.length()}
		for k in now:
			if float(now[k]) > float(worst[k]):
				worst[k] = now[k]
				when[k] = snappedf(t, 0.01)
		if row:
			if b.stroke_phase > 0.08 and b.stroke_phase < 0.5:
				drive += 1
				drive_wet += int(wet[0] and wet[1])
				slip += (float(slide[0]) + float(slide[1])) * .5
			elif b.stroke_phase > 0.62 and b.stroke_phase < 0.95:
				back += 1
				back_wet += int(wet[0] or wet[1])
		if csv != null:
			csv.store_line("%.3f,%s,%.4f,%.4f,%.4f,%.4f,%.4f,%.2f,%.3f,%.3f,%.3f,%.3f,%d,%d,%.3f,%.3f,%.4f" % [t, b.State.keys()[b.state], b.boat.position.x, b.boat.position.z, v.length(), b.boat.rotation.y, w,
				crab, rad_to_deg(b.boat.rotation.x), rad_to_deg(b.boat.rotation.z), b._lean, b.stroke_phase, int(wet[0]), int(wet[1]), slide[0], slide[1], palm])
		far += v.length() * dt
		at = b.boat.position
		yaw = b.boat.rotation.y
		v0 = v
		w0 = w
	print("%s %.1f s, %.2f m, mean %.3f m/s" % [label, t, far, far / t])
	for k in worst: print("  worst %-10s %8.3f at %s s" % [k, worst[k], str(when.get(k, "-"))])
	if drive > 0: print("  drive: both blades wet %d%%, blade slides through the water %.2f m/s; recovery: a blade wet %d%%" % [100 * drive_wet / drive, slip / drive, 100 * back_wet / maxi(1, back)])
