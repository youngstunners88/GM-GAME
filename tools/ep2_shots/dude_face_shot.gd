## H1 proof (FIX THE SHIT 3): Dude's face in the real renderer, through the same Ep2TownFolk setup the stable yard uses,
## lit like the yard at midday. Three views: front, his right cheek (3/4), his left (3/4).
##   xvfb-run -a -s "-screen 0 1280x720x24" <godot> --rendering-driver opengl3 --rendering-method gl_compatibility \
##     --resolution 1280x720 res://tools/ep2_shots/dude_face_shot.tscn -- out=<prefix>
extends Node3D

const DUDE := "res://src/episode2/assets/town/dude_stable_owner.glb"

func _ready() -> void:
	var out := "user://dude_face"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="): out = arg.substr(4)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.62, 0.72)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.7, 0.62)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 1.4
	add_child(sun)
	var folk := Ep2TownFolk.new()
	add_child(folk)
	folk.setup(DUDE, 1.85)
	folk.hold_clip("idle")
	var cam := Camera3D.new()
	cam.fov = 30.0
	add_child(cam)
	cam.current = true
	for i in 20: await get_tree().process_frame
	var head := _head(folk)
	var views := {"front": 0.0, "his_right": -40.0, "his_left": 40.0}
	for name in views:
		var fwd: Vector3 = folk.global_transform.basis.z.normalized()
		var dir := fwd.rotated(Vector3.UP, deg_to_rad(views[name]))
		cam.global_position = head + dir * 0.75
		cam.look_at(head, Vector3.UP)
		for i in 6: await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s_%s.png" % [out, name])
		print("DUDE_FACE_SHOT ", out, "_", name, ".png head ", head)
	get_tree().quit()

func _head(folk: Node) -> Vector3:
	for sk in folk.find_children("*", "Skeleton3D", true, false):
		var s: Skeleton3D = sk
		for b in s.get_bone_count():
			if s.get_bone_name(b).to_lower().contains("head"):
				return s.global_transform * s.get_bone_global_pose(b).origin + Vector3(0, 0.06, 0)
	return folk.global_position + Vector3(0, 1.7, 0)
