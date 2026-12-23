extends Node
## A hidden room is drawn one new look at a time, and ends exactly as an ordinary build leaves it.

var _checks: int = 0
var _failed: int = 0

func check(label: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failed += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])

func _box(parent: Node, at: Vector3, m: Material, mask: int = 1) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = BoxMesh.new()
	n.material_override = m
	n.layers = mask
	parent.add_child(n)
	n.global_position = at
	return n

func _shown(pieces: Array) -> int:
	return pieces.filter(func(p: MeshInstance3D) -> bool: return p.layers != 0).size()

func _layers(room: Node) -> Array:
	return room.find_children("*", "GeometryInstance3D", true, false).map(func(p: GeometryInstance3D) -> int: return p.layers)

func _build(looks: bool) -> Dictionary:
	Ep2LookWarm.forced = looks
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child(vp)
	var room: Ep2Interlude = load("res://src/episode2/chamber/mine_lift.tscn").instantiate()
	room.bind_armory(Ep2ArmoryState.new())
	vp.add_child(room)
	room.prebuild_begin()
	var calls: int = 0
	var back: bool = false
	var progress: float = 0.0
	var partly: int = 0
	while not room.prebuild_step(40.0) and calls < 4000:
		calls += 1
		back = back or room.build_progress() < progress - 0.001
		progress = room.build_progress()
		if room._pb_looks != null and room._pb_looks.fraction() > 0.0 and room._pb_looks.fraction() < 1.0:
			partly += 1
		if calls % 8 == 0:
			await get_tree().process_frame
	var out: Dictionary = {"layers": _layers(room), "far": room._camera.far, "partly": partly, "back": back, "done": room.is_prebuilt()}
	vp.queue_free()
	await get_tree().process_frame
	return out

func _ready() -> void:
	print("EP2_LOOK_WARM")
	var stage := Node3D.new()
	add_child(stage)
	var plain := StandardMaterial3D.new()
	var twin := StandardMaterial3D.new()
	twin.albedo_color = Color.RED
	var glow := StandardMaterial3D.new()
	glow.emission_enabled = true
	var a := _box(stage, Vector3(0, 0, -5), plain, 1)
	var b := _box(stage, Vector3(1, 0, -5), twin, 5)
	var c := _box(stage, Vector3(-1, 0, -5), glow, 1)
	var behind := _box(stage, Vector3(0, 0, 50), glow, 1)
	var cam := Camera3D.new()
	stage.add_child(cam)
	var all: Array = [a, b, c, behind]
	var warm := Ep2LookWarm.new()
	warm.begin(stage)
	check("every piece starts hidden", _shown(all) == 0)
	warm.aim(cam)
	var steps: Array = []
	while warm.reveal():
		steps.append(_shown(all))
	check("one new look a step; a colour alone is not a new look", steps.size() == 2 and steps[0] in [1, 2] and steps[1] == 3, str(steps))
	check("a piece behind the camera waits", behind.layers == 0)
	warm.finish()
	check("each piece gets its own layers back", a.layers == 1 and b.layers == 5 and c.layers == 1 and behind.layers == 1)
	stage.queue_free()
	var straight: Dictionary = await _build(false)
	var sliced: Dictionary = await _build(true)
	Ep2LookWarm.forced = false
	check("the lift built look by look is finished", bool(sliced.done) and sliced.partly > 4 and straight.partly == 0, "%d calls part-shown" % sliced.partly)
	check("...its progress never runs backwards", not sliced.back)
	check("...no piece stays hidden and none changes its layers", sliced.layers == straight.layers, "%d pieces" % sliced.layers.size())
	check("...and its camera has its own reach", is_equal_approx(sliced.far, straight.far))
	print("EP2_LOOK_WARM: %s" % ("ALL PASS" if _failed == 0 else "%d FAIL" % _failed), " (%d checks)" % _checks)
	get_tree().quit(1 if _failed > 0 else 0)
