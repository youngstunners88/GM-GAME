extends Node3D
## Film of Utah's walk: past the camera side-on and towards it on a metre grid, then (part=shop) his real stairs in the Armory, up and down.
##   xvfb-run -a godot --path . --resolution 960x540 --fixed-fps 30 --write-movie /abs/x.avi res://tools/ep2_shots/utah_walk_film.tscn -- part=ground [old=1]
const POSE := preload("res://src/episode2/actors/ep2_armory_pose.gd")
var cam := Camera3D.new()


func _ready() -> void:
	var a := {"part": "ground", "old": "0"}
	for s in OS.get_cmdline_user_args():
		if "=" in s: a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	add_child(cam)
	cam.fov = 40.0
	if a.part == "ground": await _ground(a.old == "1")
	else: await _shop()
	get_tree().quit()


func _ground(old: bool) -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.66, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	for x in range(-8, 9):
		for z in range(-3, 9):
			var tile := MeshInstance3D.new()
			tile.mesh = BoxMesh.new()
			tile.mesh.size = Vector3(1, 0.1, 1)
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.5, 0.42, 0.33) if (x + z) % 2 == 0 else Color(0.62, 0.54, 0.43)
			tile.mesh.material = m
			tile.position = Vector3(x, -0.05, z)
			add_child(tile)
	var f := Ep2TownFolk.new()
	add_child(f)
	f.setup(Ep2Extras.UTAH, GoldTownChamber.UTAH2_HEIGHT)
	POSE.install(f)
	var speed := 0.86 if old else 1.3
	if old: Ep2GroundedWalk.install(f)
	else:
		Ep2StrideWalk.install(f, speed)
		f.ease_m = 0.35
	f.max_turn_deg_s = 300.0
	f.hold_clip("Idle")
	f.place(Vector3(-3.2, 0, 0))
	f.rotation.y = PI * 0.5
	f.facing = PI * 0.5
	var legs := [Vector3(3.0, 0, 0), Vector3(0, 0, 0.6), Vector3(0, 0, 4.6)]
	var n := 0
	var wait := 0.6
	for i in 30 * 22:
		if not f._walking:
			wait -= 1.0 / 30.0
			if wait <= 0.0:
				if n >= legs.size(): break
				f.walk_to(legs[n], speed)
				n += 1
				wait = 0.0 if n == 2 else 0.8
		f.step(1.0 / 30.0)
		if n <= 1: cam.look_at_from_position(Vector3(f.position.x * 0.8, 1.0, 4.4), Vector3(f.position.x, 0.9, 0))
		else: cam.look_at_from_position(Vector3(0.9, 1.1, 8.6), Vector3(f.position.x, 0.9, f.position.z))
		await get_tree().process_frame


func _shop() -> void:
	var c: GoldTownChamber = preload("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(c)
	c.setup(0, [], 0)
	await get_tree().process_frame
	var xf: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Armory"))
	c._player_pos = xf * Vector3(0, 0, -1.0)
	await get_tree().process_frame
	c.process_mode = Node.PROCESS_MODE_DISABLED
	var utah: Ep2TownFolk = c.get_utah()
	var brain: Ep2ArmoryBrain = c._utah_brain
	utah.anim_player().process_mode = Node.PROCESS_MODE_ALWAYS
	var goals := ["stair_bottom", "stair_top", "stair_bottom", "front_mid"]
	brain.spot = "case_right"
	utah.place(xf * Vector3(1.6, 0, -1.7))
	brain.direct(goals[0], "Idle")
	var n := 0
	cam.fov = 58.0
	for l in c.find_children("*", "CanvasLayer", true, false): l.visible = false
	for i in 30 * 45:
		brain.step(1.0 / 30.0, xf * Vector3(0, 0, 40))
		if brain.state == "work":
			n += 1
			if n >= goals.size(): break
			brain.direct(goals[n], "Idle")
		cam.current = true
		var l: Vector3 = xf.affine_inverse() * utah.position
		cam.look_at_from_position(xf * Vector3(0.2, 1.7 + l.y * 0.75, clampf(l.z * 0.8, -7.0, -1.6)), xf * (l + Vector3(0, 0.85, 0)))
		await get_tree().process_frame
