extends Node
## The ranch cow alone under the town's light: cropping, chewing, looking up and struggling, from the side, the front quarter and the front.
##   xvfb-run -a godot --rendering-driver opengl3 --path . res://tools/ep2_shots/cow_studio.tscn -- out=<dir>
const VIEWS := {"side": Vector3(0.35, 0.85, 3.0), "quarter": Vector3(2.5, 1.1, 2.0), "front": Vector3(3.4, 0.9, 0.0), "chest": Vector3(1.9, 0.75, 1.25)}
const POSES := [["graze", 2.0], ["graze", 11.0], ["sky", 2.0], ["alert", 2.0]]
var _out := ".farm/cow"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	var vp := SubViewport.new()
	vp.size = Vector2i(960, 640)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	vp.add_child(sun)
	Ep2GoldTown.apply_desert_grade(env.environment, sun, 1.0)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	(ground.mesh as PlaneMesh).size = Vector2(60, 60)
	ground.material_override = Ep2GoldTown.desert_ground_mat()
	vp.add_child(ground)
	var cow: Node3D = (load(Ep2UfoAbduction.cow_model()) as PackedScene).instantiate()
	vp.add_child(cow)
	var cam := Camera3D.new()
	cam.fov = 50.0
	vp.add_child(cam)
	for p in POSES:
		var rig := Ep2CowRig.attach(cow, 0.0)
		for i in int(float(p[1]) * 60.0):
			var t: float = i / 60.0
			if p[0] == "alert":
				rig.alert(t, 1.0)
			else:
				rig.call(p[0], t)
			rig.commit(1.0 / 60.0, true)
		for v: String in VIEWS:
			cam.look_at_from_position(VIEWS[v], Vector3(0.75 if v == "chest" else 0.35, 0.72, 0.0))
			for i in 2:
				await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png("%s/%s_%d_%s.png" % [_out, p[0], int(p[1]), v])
	print("COW_STUDIO done ", _out)
	get_tree().quit()
