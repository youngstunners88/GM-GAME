extends Node
## FIX THE SHIT 7 M2 copy (founder 2026-12-18: "the connection of his shoulder is missing the roundness and there is like a gold
## coloration issue"): front views of both shoulder caps, the founder's angle (in front, a little below) and close tops.
## Original: FIX THE SHIT 4 J1 (founder 2026-12-14, "Inferno's side delts are still fucked. The texture is off"): Inferno at the hideout range from
## the founder's two angles - j01a (the range: Inferno side-on at ~3 m, the near shoulder) and j01b (the lift: close, from below, his
## right upper arm and deltoid) - plus a straight side and a back view of the same shoulder. Real renderer (gl_compatibility).
##   xvfb-run -a -s "-screen 0 1280x720x24" .godot-cache/Godot_v4.3-stable_linux.x86_64 --rendering-method gl_compatibility \
##       --resolution 1200x600 --path . res://tools/ep2_shots/inferno_delts_shot.tscn -- out=.farm/j1/after
const SMELT := preload("res://src/episode2/chamber/smelting_facility.tscn")
var _cam: Camera3D


func _ready() -> void:
	var out := ".farm/j1"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	var f: SmeltingFacilityChamber = SMELT.instantiate()
	f.intro_film = false
	add_child(f)
	f.setup(0, [], 0)
	f.set_physics_process(false)
	await get_tree().process_frame
	f._on_video_film_finished()
	f.debug_skip_lesson()
	var bull: Node3D = f.get_bull()
	_cam = Camera3D.new()
	_cam.near = 0.05
	f.add_child(_cam)
	for i in 60: f.step(1.0 / 60.0)
	var bp: Vector3 = bull.global_position
	var fwd: Vector3 = bull.global_transform.basis.z.normalized()        # the way he faces
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()             # his right (the model faces +z)
	# name, eye offset from his feet (right, up, forward), look at height on him, pitch is from the look-at
	var views := [
		["m2_front", Vector3(0.4, 0, 2.6), 1.35, 1.7, 50.0],        # the founder's saloon frame: in front, a little below his chest
		["m2_front_right_cap", Vector3(1.0, 0, 1.3), 1.9, 1.85, 40.0],
		["m2_front_left_cap", Vector3(-1.0, 0, 1.3), 1.9, 1.85, 40.0],
		["m2_top_right", Vector3(0.9, 0, 0.6), 2.5, 1.8, 40.0],
		["m2_top_left", Vector3(-0.9, 0, 0.6), 2.5, 1.8, 40.0],
	]
	for v in views:
		# the player stays where he stood (Inferno turns to face him, so moving him would turn Inferno too): only the camera moves
		for i in 20: f.step(1.0 / 60.0)
		bp = bull.global_position
		fwd = bull.global_transform.basis.z.normalized()
		right = fwd.cross(Vector3.UP).normalized()
		var eye: Vector3 = bp + right * (v[1] as Vector3).x + fwd * (v[1] as Vector3).z
		var at: Vector3 = bp + Vector3(0, float(v[3]), 0)
		# a camera of our own at the founder's eye for this view (the room puts its own back every frame)
		var from := Vector3(eye.x, float(v[2]), eye.z)
		_cam.fov = float(v[4]) if v.size() > 4 else 60.0
		_cam.global_transform = Transform3D(Basis.looking_at(at - from, Vector3.UP), from)
		for i in 4:
			_cam.make_current()
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, v[0]])
		print("M2 shot ", v[0])
	get_tree().quit()
