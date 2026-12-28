extends Node
## Rooms built a slice per frame: a step stays near its budget, ends with exactly what a straight build makes, and
## survives its room being freed half-way.
## Run: godot --headless --path . res://tests/ep2_build_slice_test.tscn

var _fails: int = 0


func check(what: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", what, detail])
	if not ok:
		_fails += 1


class Work extends Node:
	var done: int = 0
	func build() -> void:
		for i in 40:
			if Ep2Slice.due(): await Ep2Slice.next()
			var until: int = Time.get_ticks_usec() + 2000
			while Time.get_ticks_usec() < until: pass
			done += 1
	func whole() -> int:
		Ep2Slice.hold()
		build()
		Ep2Slice.release()
		return done


func _ready() -> void:
	_contract()
	_freed_half_way()
	_ground()
	await _town()
	await _auction_road()
	_herd()
	print("EP2_BUILD_SLICE_TEST: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## Turns of `budget_ms` until the step is done.
func _drive(slice: Ep2Slice, step: Callable, budget_ms: float) -> int:
	var turns: int = 1
	while not slice.advance(step, budget_ms) and turns < 200000:
		turns += 1
	return turns


func _contract() -> void:
	var work := Work.new()
	add_child(work)
	var turns: int = _drive(Ep2Slice.new(), work.build, 6.0)
	check("an 80 ms step is spread over many frames", turns >= 10, "turns=%d" % turns)
	check("it does all its work, once", work.done == 40, "done=%d" % work.done)
	work.done = 0
	work.build()
	check("called directly, it finishes before returning", work.done == 40)
	work.done = 0
	var got: Array = [0]
	var once: int = _drive(Ep2Slice.new(), func() -> void: got[0] = work.whole(), 1.0)
	check("a builder that returns a value never pauses inside a step", once == 1 and got[0] == 40, "turns=%d got=%d" % [once, got[0]])
	check("the gate is shut again outside a step", not Ep2Slice.due())
	work.free()


func _freed_half_way() -> void:
	var work := Work.new()
	add_child(work)
	var slice := Ep2Slice.new()
	var step: Callable = work.build
	check("a step pauses when its share is used", not slice.advance(step, 4.0))
	var at: int = work.done
	work.free()
	check("a room freed while paused leaves no work running", at < 40 and not Ep2Slice.due())


func _ground() -> void:
	var sliced := Ep2LakeLandscape.new()
	var turns: int = _drive(Ep2Slice.new(), sliced._compute_ground, 5.0)
	var a: Array = sliced._ground.surface_get_arrays(0)
	var whole := Ep2LakeLandscape.new()
	whole._compute_ground()
	var b: Array = whole._ground.surface_get_arrays(0)
	check("the lake ground is built over many frames", turns > 10, "turns=%d" % turns)
	check("and is the same mesh", a == b, "corners=%d" % (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())


func _digest(root: Node, at: String, out: PackedStringArray) -> void:
	for i in root.get_child_count():
		var n: Node = root.get_child(i)
		var path: String = "%s/%d:%s" % [at, i, n.get_class()]
		var line: String = path
		if n is Node3D:
			line += " %s %s" % [(n as Node3D).transform, (n as Node3D).visible]
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			line += " %d %s" % [(n as MeshInstance3D).mesh.get_surface_count(), (n as MeshInstance3D).mesh.get_aabb()]
		out.append(line)
		_digest(n, path, out)


func _town() -> void:
	var digests: Array = []
	var surveys: Array = []
	var turns: int = 0
	for sliced in [true, false]:
		var parent := Node3D.new()
		add_child(parent)
		var survey: Dictionary = {}
		for step in Ep2GoldTown.build_steps(parent, true, true, survey):
			if sliced:
				turns += _drive(Ep2Slice.new(), step, 7.0)
			else:
				step.call()
		var out := PackedStringArray()
		_digest(parent, "", out)
		digests.append(out)
		surveys.append([(survey["walls"] as Array).size(), str(survey["props"]).hash(), (survey["doors"] as Array).size()])
		parent.free()
		await get_tree().process_frame
	check("the town is built over many frames", turns > 40, "turns=%d" % turns)
	var first: String = ""
	for i in mini(digests[0].size(), digests[1].size()):
		if digests[0][i] != digests[1][i]:
			first = "%s | %s" % [digests[0][i], digests[1][i]]
			break
	check("and holds the same nodes in the same places", digests[0] == digests[1], "nodes=%d/%d %s" % [digests[0].size(), digests[1].size(), first])
	check("with the same walls, solids and doors", surveys[0] == surveys[1], str(surveys))


## The auction road and its hall: the same rooms, people and props whether built in small pieces on the ride or all at once.
func _auction_road() -> void:
	var digests: Array = []
	var turns: int = 0
	for sliced in [true, false]:
		seed(7)
		var room: AuctionRoadChamber = load("res://src/episode2/chamber/auction_road.tscn").instantiate()
		var vp := SubViewport.new()
		vp.own_world_3d = true
		add_child(vp)
		if sliced:
			room.prebuild_begin()
			vp.add_child(room)
			while room.is_prebuilding() and turns < 200000:
				room.prebuild_step(0.0)
				turns += 1
		else:
			room.prebuild_begin()
			vp.add_child(room)
			room.prebuild_finish()
		var out := PackedStringArray()
		_digest(room, "", out)
		digests.append(out)
		vp.free()
		await get_tree().process_frame
	check("the auction road is built in many small pieces", turns > 500, "turns=%d" % turns)
	var first: String = ""
	var differ: int = 0
	for i in mini(digests[0].size(), digests[1].size()):
		if digests[0][i] != digests[1][i]:
			differ += 1
			if first == "": first = "%s | %s" % [digests[0][i], digests[1][i]]
	check("and holds the same nodes in the same places", digests[0] == digests[1], "nodes=%d/%d differ=%d %s" % [digests[0].size(), digests[1].size(), differ, first])


## The bison made ahead of the run are the herd that a run without them builds.
func _herd() -> void:
	var digests: Array = []
	for ahead in [true, false]:
		var herd := Ep2Stampede.new()
		add_child(herd)
		if ahead:
			for i in Ep2Stampede.COUNT + 3: herd.ready_one()
			check("made ahead, the bison stand hidden", herd.get_child_count() == Ep2Stampede.COUNT and not (herd.get_child(0) as Node3D).visible)
		herd.begin(Vector3(5, 0, 40), Vector3(0, 0, 1), -1.0)
		var out := PackedStringArray()
		_digest(herd, "", out)
		digests.append(out)
		herd.free()
	check("and run as the same herd", digests[0] == digests[1], "nodes=%d/%d" % [digests[0].size(), digests[1].size()])
