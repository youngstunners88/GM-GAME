extends Node
## EP2 STRIDE: Lil Blunt's footfalls, panting and remarks about running, in the real woods room and on the component.
## - walking and running are heard as different feet: cadence, recordings, level; nothing standing still, in the air or on the quad
## - panting starts only after a long run, gets faster and heavier, eases after he stops
## - a very long run gets one spoken remark, stopping afterwards a sigh; never over another line, never a sigh with a bear on him
## Run: godot --headless res://tests/ep2_stride_test.tscn
const WOODS := preload("res://src/episode2/chamber/woods_quad.tscn")
const DT := 1.0 / 30.0
var failures := 0
var checks := 0


func check(label: String, ok: bool, detail: Variant = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, str(detail)])
	if not ok:
		failures += 1


func _ready() -> void:
	print("EP2_STRIDE")
	_test_takes()
	_test_effort()
	await _test_woods()
	_test_smelter_wired()
	print("EP2_STRIDE: %d checks, %d failed" % [checks, failures])
	if failures == 0:
		print("EP2_STRIDE: ALL PASS")
	get_tree().quit(1 if failures > 0 else 0)


func _test_takes() -> void:
	var missing: Array = []
	for s in ["leaf", "dirt", "wood", "stone"]:
		for g in ["walk", "run"]:
			for i in range(1, Ep2Stride.TAKES + 1):
				missing.append("step_%s_%s_%d" % [s, g, i])
	for b in ["pant_light", "pant_heavy"]:
		for i in range(1, Ep2Stride.TAKES + 1):
			missing.append("%s_%d" % [b, i])
	missing.append_array(Ep2Stride.TIRED + Ep2Stride.REST + Ep2Stride.SIGH)
	missing = missing.filter(func(id: String) -> bool: return Ep2Stride.stream(id) == null)
	check("every footfall, breath and line has a recording", missing.is_empty(), missing)


## Drives the component in a straight line at `speed` for `secs`; returns the lines it asked for.
func _go(s: Ep2Stride, at: Array, speed: float, run: bool, secs: float, talk: bool = true, calm: bool = true) -> Array:
	var said: Array = []
	for i in int(secs / DT):
		at[0] += Vector3(0.0, 0.0, speed * DT)
		var id: String = s.step(DT, at[0], 0.0, true, run, "leaf", true, talk, calm)
		if id != "":
			said.append([float(i) * DT, id])
	return said


func _test_effort() -> void:
	print("-- the component")
	Ep2Stride.rest_fully()
	var s := Ep2Stride.new()
	add_child(s)
	var at: Array = [Vector3.ZERO]
	_go(s, at, 3.4, false, 60.0)
	check("a minute of walking never makes him pant", s.breaths == 0 and Ep2Stride.effort == 0.0, s.breaths)
	var said: Array = _go(s, at, 5.6, true, 10.0)
	check("ten seconds of running: no panting yet", s.breaths == 0 and said.is_empty(), s.breaths)
	said = _go(s, at, 5.6, true, 8.0)
	var light: int = s.breaths
	check("...then he starts to breathe hard", light > 0 and s.last_breath.begins_with("pant_light"), [light, s.last_breath])
	said += _go(s, at, 5.6, true, 8.0, false)
	check("...then he pants, faster", s.last_breath.begins_with("pant_heavy") and s.breaths - light > light, [s.last_breath, light, s.breaths - light])
	said += _go(s, at, 5.6, true, 16.0, false)
	check("no remark while somebody else is talking", said.is_empty(), said)
	said = _go(s, at, 5.6, true, 30.0)
	check("a very long run gets exactly one remark", said.size() == 1 and Ep2Stride.TIRED.has(said[0][1]), said)
	said = _go(s, at, 0.0, false, 3.0, true, false)
	check("he does not stop to sigh with something after him", said.is_empty(), said)
	said = _go(s, at, 0.0, false, 3.0)
	check("he sighs once when he can stop", said.size() == 1 and (Ep2Stride.SIGH + Ep2Stride.REST).has(said[0][1]), said)
	check("...and is still panting", s.panting)
	said = _go(s, at, 0.0, false, 25.0)
	var done: int = s.breaths
	said += _go(s, at, 0.0, false, 5.0)
	check("he gets his breath back", not s.panting and s.breaths == done and said.is_empty(), [s.breaths, done, said])
	s.free()


func _test_woods() -> void:
	print("-- the bear woods")
	Ep2Stride.rest_fully()
	var c: WoodsQuadChamber = WOODS.instantiate() as WoodsQuadChamber
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(Ep2ArmoryState.post_hideout())
	c.setup(0, [], 0)
	for b in c.get_bears():
		b.hp = 0
		b.aware = Ep2BearBrain.Aware.DEAD
	for i in 600:
		if c.has_player_control() and not c.is_show_active():
			break
		c.step(DT)
	check("he has the controls in the woods", c.has_player_control())
	c._player_pos = Vector3(0.0, 0.0, WoodsQuadChamber.EXIT_BRIDGE_END_Z + 6.0)
	c.step(DT)
	var s: Ep2Stride = c.stride
	var n: int = s.steps
	for i in 60:
		c.step(DT)
	check("standing still is silent", s.steps == n, s.steps - n)
	var walk: Array = _pace(c, false)
	var run: Array = _pace(c, true)
	check("walking on the forest floor: leaf footfalls, about two a second", walk[0] >= 6 and walk[0] <= 9 and str(walk[1]).begins_with("step_leaf_walk"), walk)
	check("running: the running recordings, about three a second", run[0] >= 10 and run[0] <= 14 and str(run[1]).begins_with("step_leaf_run"), run)
	c.set_move_input(Vector2.ZERO)
	c.step(DT)
	n = s.steps
	var lands: int = s.landings
	c.jump()
	for i in 60:
		c.step(DT)
	check("a jump lands once", s.landings == lands + 1 and s.steps == n, [s.landings - lands, s.steps - n])
	c._riding = true
	n = s.steps
	for i in 60:
		c._player_pos.z += 0.3
		c.step(DT)
	check("no footfalls on the quad", s.steps == n, s.steps - n)
	c.queue_free()
	await get_tree().process_frame


## Footfalls in four seconds of open ground held at the walk or the run, and the last recording used.
func _pace(c: WoodsQuadChamber, run: bool) -> Array:
	var s: Ep2Stride = c.stride
	var from: int = s.steps
	c._look_yaw = 0.0
	c.set_move_input(Vector2(0.0, 1.0), run)
	for i in int(4.0 / DT):
		c._player_pos = Vector3(0.0, 0.0, maxf(c._player_pos.z, 0.0))
		c.step(DT)
	return [s.steps - from, s.last_step]


func _test_smelter_wired() -> void:
	var src: String = FileAccess.get_file_as_string("res://src/episode2/chamber/smelting_facility.gd")
	check("the smelting facility has his feet too", src.contains("_tick_stride(delta)"))
