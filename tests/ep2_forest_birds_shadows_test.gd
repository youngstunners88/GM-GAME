extends Node
## The ravens of the woods are feathered, jointed birds that fly like birds, and a far tree's shadow lies whole on the ground he walks on,
## near and far, under every outdoor room's own sun. Needs a renderer:
##   xvfb-run -a godot --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --resolution 480x270 \
##       --path . res://tests/ep2_forest_birds_shadows_test.tscn -> "EP2_FOREST_BIRDS_SHADOWS: ALL PASS"
const DT := 1.0 / 60.0
const CASTER_AT := 60.0           # m toward the sun from the spot: farther than the near zone is wide
const TRUNKS := [Vector3(0.0, -20.0, 1.2), Vector3(9.0, 8.0, 1.0), Vector3(-14.0, 15.0, 1.3), Vector3(18.0, -12.0, 1.1), Vector3(-20.0, -9.0, 1.2)]
## room -> [script, its light builder, how far off the shadow must still be whole]
const ROOMS := {
	"woods": ["woods_quad", "_apply_light", 90.0],
	"town": ["gold_town", "_step_light", 90.0],
	"trail": ["lake_trail", "_step_light", 75.0],
	"lake": ["logans_lake", "_light", 45.0],
	"ridge": ["river_cover", "_light", 90.0],
	"auction road": ["auction_road", "_light", 90.0],
}
var failures := 0
var checks := 0
var cam: Camera3D


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok: failures += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "  ", detail)


func _ready() -> void:
	cam = Camera3D.new()
	cam.far = 500.0
	add_child(cam)
	cam.current = true
	_birds()
	await _shadows()
	print("EP2_FOREST_BIRDS_SHADOWS: %s (%d checks)" % ["ALL PASS" if failures == 0 else "%d FAILED" % failures, checks])
	get_tree().quit(0 if failures == 0 else 1)


func _birds() -> void:
	var life := Ep2Wildlife.new()
	add_child(life)
	life.trunk_in_way = _trunk_in_way
	life.setup(cam, Vector3.ZERO, Vector2(45.0, 45.0), 34.0, false)
	var plain: int = 0
	var feathered: int = 0
	for mi in life.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).mesh is PrimitiveMesh: plain += 1
		elif (mi as MeshInstance3D).get_active_material(0) is StandardMaterial3D and (mi as MeshInstance3D).get_active_material(0).albedo_texture != null: feathered += 1
	check("every bird is a feathered model, no bare shapes", plain == 0 and feathered == Ep2Wildlife.BIRD_COUNT, "%d plain, %d feathered" % [plain, feathered])
	if plain > 0 or feathered == 0: return
	var bird: Ep2Raven = life.get_birds()[0]
	var skeleton := bird.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var tip: int = skeleton.find_bone("HandR")
	var high: float = -INF
	var low: float = INF
	var hinge: float = 0.0
	var backward: int = 0
	var leap: float = 0.0
	var lean_wrong: int = 0
	var through: int = 0
	var was := {}
	for i in 60 * 40:
		for b in life.get_birds(): was[b] = [b.position, b.rotation.y]
		life.step(DT)
		for b in life.get_birds():
			var moved: Vector3 = b.position - was[b][0]
			var flushed: bool = moved.length() > 3.0           # re-seated out of sight for a flush
			if not flushed: leap = maxf(leap, moved.length() / DT)
			if b.velocity.normalized().dot(-b.global_basis.z) < 0.8: backward += 1
			var turned: float = wrapf(b.rotation.y - was[b][1], -PI, PI) / DT
			if not flushed and absf(turned) > 1.2 and b.rotation.z * turned < -0.25: lean_wrong += 1
			for t in TRUNKS:
				if b.position.y < 30.0 and Vector2(b.position.x - t.x, b.position.z - t.y).length() < t.z: through += 1
		high = maxf(high, skeleton.get_bone_global_pose(tip).origin.y)
		low = minf(low, skeleton.get_bone_global_pose(tip).origin.y)
		hinge = maxf(hinge, skeleton.get_bone_pose_rotation(tip).get_angle())
	check("the wings beat through a full stroke", high - low > 0.25, "wrist travels %.2f m" % (high - low))
	check("the wrist bends as they beat", hinge > 0.4, "%.2f rad" % hinge)
	check("they fly bill first", backward == 0, "%d frames" % backward)
	check("they lean into a turn", lean_wrong == 0, "%d frames" % lean_wrong)
	check("nobody jumps through the air", leap < 20.0, "%.1f m/s" % leap)
	check("they fly round the trunks, not through them", through == 0, "%d frames inside a trunk" % through)
	check("flocks still rise", life.flocks_flushed > 0, "%d" % life.flocks_flushed)
	bird = life.get_birds()[0]
	var eye: Vector3 = bird.global_position + Vector3(0.0, -2.0, 8.0)
	check("a round finds the bird", life.shoot(eye, (bird.global_position - eye).normalized()) and bird.fallen)
	var fastest: float = 0.0
	for i in 60 * 8:
		life.step(DT)
		fastest = maxf(fastest, -bird.velocity.y)
	check("it falls as fast as the air lets it and lies still", bird.settled and absf(bird.position.y - Ep2Raven.LYING_Y) < 0.01 and fastest <= Ep2Raven.FALL_SPEED + 0.01,
		"y %.2f, fastest %.1f m/s" % [bird.position.y, fastest])
	life.free()


func _trunk_in_way(a: Vector2, b: Vector2) -> Vector3:
	for t in TRUNKS:
		var at := Vector2(t.x, t.y)
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b)) < t.z + 0.75: return t
	return Vector3.ZERO


func _shadows() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(600.0, 600.0)
	ground.mesh = plane
	add_child(ground)
	var wall := MeshInstance3D.new()
	wall.mesh = BoxMesh.new()
	add_child(wall)
	for id in ROOMS:
		var room: Node = load("res://src/episode2/chamber/%s.gd" % ROOMS[id][0]).new()
		var world := WorldEnvironment.new()
		var sun := DirectionalLight3D.new()
		add_child(world)
		add_child(sun)
		room._env_node = world
		room._sun = sun
		room.call(ROOMS[id][1])
		var ray: Vector3 = -sun.global_basis.z
		var flat := Vector3(ray.x, 0.0, ray.z).normalized()
		var tall: float = CASTER_AT * -ray.y / Vector2(ray.x, ray.z).length() + 12.0
		(wall.mesh as BoxMesh).size = Vector3(40.0, tall, 2.0)
		wall.position = -flat * CASTER_AT + Vector3(0.0, tall * 0.5, 0.0)
		wall.rotation.y = atan2(flat.x, flat.z)
		var side: Vector3 = flat.cross(Vector3.UP)
		for off in [6.0, 30.0, ROOMS[id][2]]:
			cam.global_position = side * off + flat * 0.3 + Vector3(0.0, maxf(1.7, off * 0.2), 0.0)
			cam.look_at(Vector3.ZERO)
			var keep: float = sun.shadow_opacity
			var shaded: float = await _spot()
			sun.shadow_opacity = 0.0
			var bare: float = await _spot()
			sun.shadow_opacity = keep
			check("%s: a tree %d m sunward shades the ground seen from %d m" % [id, int(CASTER_AT), int(off)], shaded < bare * 0.85, "%.3f against %.3f in the sun" % [shaded, bare])
		room.free()
		sun.free()
		world.free()


func _spot() -> float:
	for i in 2: await RenderingServer.frame_post_draw
	var im: Image = get_viewport().get_texture().get_image()
	var t: float = 0.0
	for dx in range(-1, 2): t += im.get_pixel(im.get_width() / 2 + dx, im.get_height() / 2).srgb_to_linear().get_luminance()
	return t / 3.0
