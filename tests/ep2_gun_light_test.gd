extends Node
## The glove on the held gun stays olive and its steel stays readable in every direction he turns, under each outdoor room's own sun, sky and grade,
## in the town and its saloon, and halfway along the road into town. Needs a renderer:
##   xvfb-run -a -s "-screen 0 960x540x24" godot --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy \
##       --resolution 960x540 --path . res://tests/ep2_gun_light_test.tscn -> "EP2_GUN_LIGHT: ALL PASS"
const GLOVE := Rect2i(515, 330, 85, 100)
const STEEL := Rect2i(730, 430, 80, 60)
const GLOVE_MAX_R := 160          # above this the olive reads pale yellow
const GLOVE_MIN_R := 80
const STEEL_MIN := 90
const STEEL_MAX := 180
## Rooms without a grade first: going from a graded room to a plain one in one process brightens the picture.
const ROOMS := {
	"logans_lake": ["res://src/episode2/chamber/logans_lake.gd", "_light", 0.82],
	"river_cover": ["res://src/episode2/chamber/river_cover.gd", "_light", 0.85],
	"woods_quad": ["res://src/episode2/chamber/woods_quad.gd", "_apply_light", 0.82],
}
const WOODS_EXPOSURE := 0.82
const TOWN_EXPOSURE := 0.8        # the saloon has the town's sun, sky and grade
var failures := 0
var checks := 0
var cam: Camera3D
var world: WorldEnvironment
var sun: DirectionalLight3D


func check(label: String, ok: bool, detail: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "  ", detail)


func _median(img: Image, r: Rect2i) -> Color:
	var a := [[], [], []]
	for y in range(r.position.y, r.end.y, 3):
		for x in range(r.position.x, r.end.x, 3):
			var c := img.get_pixel(x, y)
			for i in 3: a[i].append(c[i] * 255.0)
	for i in 3: a[i].sort()
	return Color(a[0][a[0].size() / 2], a[1][a[1].size() / 2], a[2][a[2].size() / 2])


## [glove, steel] for each eighth of a turn, from the view straight at the sun.
## `light` is the room's own lighting of the held gun; without one it gets the open country's.
func _turn(exposure: float, light: Callable = Callable()) -> Array:
	var vm := Ep2Viewmodel.new()
	add_child(vm)
	vm.bind_armory(Ep2ArmoryState.post_hideout())
	vm.attach(cam)
	vm.set_exposure(exposure)
	vm.set_world_shadows(false)
	vm.set_own_light(Ep2SharedFacts.VM_KEY_ENERGY, sun)
	if world.name in ["logans_lake", "river_cover"]: vm.match_scene(world.environment)
	if light.is_valid(): light.call(vm)
	if world.name == "river_cover": _every_gun_dimmed(vm)
	var out: Array = []
	for d in range(0, 360, 45):
		cam.rotation = Vector3(-0.05, vm._sun_toward_yaw + deg_to_rad(d) + PI, 0.0)
		for i in (40 if d == 0 else 2):
			vm.step(1.0 / 60.0, false, false, 0.0)
			if i % 4 == 0: await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		if OS.has_environment("SHOT_OUT"): img.save_jpg("%s/gun_light_%s_%03d.jpg" % [OS.get_environment("SHOT_OUT"), world.name, d])
		out.append([_median(img, GLOVE), _median(img, STEEL)])
	for n in cam.get_children(): n.free()
	vm.free()
	return out


## Whatever he holds at the ridge gives back less light, so no gun or glove bleaches in the brighter picture.
func _every_gun_dimmed(vm: Ep2Viewmodel) -> void:
	var missed: Array = []
	for id in [Ep2ArmoryState.SNIPER, Ep2ArmoryState.BUFF, Ep2ArmoryState.PICK]:
		vm._ensure_armory_gun(id)
	for id in vm._weapon_views:
		for m in vm._weapon_views[id].find_children("*", "MeshInstance3D", true, false):
			for i in (m.mesh.get_surface_count() if m.mesh != null else 0):
				var mat: Material = m.get_active_material(i)
				if mat is BaseMaterial3D and mat.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and not mat.has_meta(Ep2Viewmodel.SCENE_BASE):
					missed.append("%s/%s" % [id, m.name])
	check("every gun he can hold is matched to the ridge's exposure (%d guns)" % vm._weapon_views.size(), missed.is_empty(), str(missed))


func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = Ep2Interlude.FPS_FOV
	add_child(cam)
	for id in ROOMS:
		var room: Node = (load(ROOMS[id][0]) as GDScript).new()
		_fresh(id)
		room._env_node = world
		room._sun = sun
		room.call(ROOMS[id][1])
		_judge(id, await _turn(ROOMS[id][2]))
		room.free()
	_fresh("road_to_town")
	var woods := WoodsQuadChamber.new()
	woods._env_node = world
	woods._sun = sun
	woods._apply_light()
	_judge("road_to_town", await _turn(WOODS_EXPOSURE, func(vm: Ep2Viewmodel) -> void:
		woods._vm = vm
		woods._grade_desert((WoodsQuadChamber.FOREST_END_Z - 120.0 + WoodsQuadChamber.DESERT_FULL_Z) * 0.5)))
	check("the road was halfway into the desert light", absf(woods._desert_k - 0.5) < 0.01, "%.2f" % woods._desert_k)
	woods.free()
	_fresh("gold_town")
	Ep2GoldTown.apply_desert_grade(world.environment, sun, 1.0)
	var town := GoldTownChamber.new()
	town._sun = sun
	_judge("gold_town", await _turn(TOWN_EXPOSURE, func(vm: Ep2Viewmodel) -> void:
		town._vm = vm
		town._light_viewmodel()))
	town.free()
	print("EP2_GUN_LIGHT: %s (%d checks, %d failed)" % ["ALL PASS" if failures == 0 else "FAILED", checks, failures])
	get_tree().quit(1 if failures else 0)


func _judge(id: String, seen: Array) -> void:
	for k in 8:
		var g: Color = seen[k][0]
		var s: Color = seen[k][1]
		check("%s, %d deg off the sun: the glove is olive, not pale" % [id, k * 45], g.r <= GLOVE_MAX_R and g.r >= GLOVE_MIN_R and g.b < 0.8 * g.g, "%.0f,%.0f,%.0f" % [g.r, g.g, g.b])
		check("%s, %d deg off the sun: the steel is readable, not white" % [id, k * 45], s.g >= STEEL_MIN and s.g <= STEEL_MAX, "%.0f,%.0f,%.0f" % [s.r, s.g, s.b])


func _fresh(id: String) -> void:
	if world != null:
		world.free()
		sun.free()
	world = WorldEnvironment.new()
	world.name = id
	world.environment = Environment.new()
	add_child(world)
	sun = DirectionalLight3D.new()
	add_child(sun)
