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
	return pieces.filter(func(p: MeshInstance3D) -> bool: return p.layers != Ep2LookWarm.HIDDEN_LAYER).size()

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

## Two pieces of one material, one of them in reach of a lamp, need two shaders: two looks, not one.
func _lamps() -> void:
	var stage := Node3D.new()
	add_child(stage)
	var plain := StandardMaterial3D.new()
	var near := _box(stage, Vector3(0, 0, -5), plain)
	var far := _box(stage, Vector3(0, 0, -40), plain)
	var lamp := OmniLight3D.new()
	lamp.omni_range = 3.0
	stage.add_child(lamp)
	lamp.global_position = Vector3(0, 0, -4)
	var cam := Camera3D.new()
	stage.add_child(cam)
	var warm := Ep2LookWarm.new()
	warm.begin(stage)
	warm.aim(cam)
	warm.reveal()
	check("a piece a lamp reaches is a look of its own", _shown([near, far]) == 1)
	warm.reveal()
	check("...and both are shown after two looks", _shown([near, far]) == 2)
	warm.finish()
	stage.queue_free()

## Runs after every other node of the frame: notes a new look that the hidden view is not going to draw.
class DrawWatch extends Node:
	var session: Ep2SessionRoot
	var shown: int = 0
	var drawn: int = 0
	var lost: int = 0
	func _ready() -> void:
		process_priority = 1000
	func _process(_delta: float) -> void:
		var room := session._pb_node as Ep2Interlude
		if room == null or room._pb_looks == null or room._pb_looks._seen.size() == shown:
			return
		shown = room._pb_looks._seen.size()
		if session._pb_vp.render_target_update_mode == SubViewport.UPDATE_ONCE: drawn += 1
		else: lost += 1

## Rooms under the open sky light the held gun while they load, not in the frame he enters.
func _sunlit_rooms() -> void:
	for id: String in ["gold_town", "lake_trail", "logans_lake", "river_cover", "woods_quad", "auction_road"]:
		var room := (Ep2SessionRoot.CHAMBER_SCENES[id] as PackedScene).instantiate() as Ep2Interlude
		check("%s lights the gun in a build step" % id, room._gun_in_the_sun())
		room.free()

## What he sees first in the town is made behind the bar, not in the frame he enters.
func _town_entry() -> void:
	Ep2LookWarm.forced = true
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.configure(Episode2Tracks.LEGS, false)
	s.begin_playtest_build(Ep2Playtest.PRESET)
	var watch := DrawWatch.new()
	watch.session = s
	add_child(watch)
	var calls: int = 0
	while s.advance_section_build(40.0) < 1.0 and calls < 4000:
		calls += 1
		await get_tree().process_frame
	check("every look shown behind the bar is drawn there, though two callers drive the build", watch.drawn > 20 and watch.lost == 0, "%d drawn, %d lost" % [watch.drawn, watch.lost])
	watch.queue_free()
	Ep2LookWarm.forced = false
	var town := s._pb_node as GoldTownChamber
	var cart: Ep2RoadCart = town._entry_cart
	check("the farmer's cart is built before he enters the town", town.is_prebuilt() and is_instance_valid(cart) and cart.get_child_count() > 0)
	check("...and the gun in his hands already has its light", town._vm._shadows_set and not town._vm._shadows_on and is_instance_valid(town._vm._key_light))
	s.start_playtest(Ep2Playtest.PRESET)
	check("...he enters that town and the farmer drives that cart", s.get_active() == town and s.farmer_trip.cart == cart and town._entry_cart == null)
	check("...the only one there", town.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is Ep2RoadCart).size() == 1)
	s.queue_free()
	await get_tree().process_frame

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
	var probe := OmniLight3D.new()
	var lamp_mask: int = probe.light_cull_mask
	probe.free()
	check("no camera draws the hidden layer, every lamp reaches it", (cam.cull_mask & Ep2LookWarm.HIDDEN_LAYER) == 0 and (lamp_mask & Ep2LookWarm.HIDDEN_LAYER) != 0)
	check("a piece behind the camera waits", behind.layers == Ep2LookWarm.HIDDEN_LAYER)
	warm.finish()
	check("each piece gets its own layers back", a.layers == 1 and b.layers == 5 and c.layers == 1 and behind.layers == 1)
	stage.queue_free()
	_lamps()
	_sunlit_rooms()
	await _town_entry()
	var straight: Dictionary = await _build(false)
	var sliced: Dictionary = await _build(true)
	Ep2LookWarm.forced = false
	check("the lift built look by look is finished", bool(sliced.done) and sliced.partly > 4 and straight.partly == 0, "%d calls part-shown" % sliced.partly)
	check("...its progress never runs backwards", not sliced.back)
	check("...no piece stays hidden and none changes its layers", sliced.layers == straight.layers, "%d pieces" % sliced.layers.size())
	check("...and its camera has its own reach", is_equal_approx(sliced.far, straight.far))
	print("EP2_LOOK_WARM: %s" % ("ALL PASS" if _failed == 0 else "%d FAIL" % _failed), " (%d checks)" % _checks)
	get_tree().quit(1 if _failed > 0 else 0)
