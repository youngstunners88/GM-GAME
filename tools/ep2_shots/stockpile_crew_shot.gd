extends Node
## The Stockpile and its crew alone (no town), stepped at a fixed 30 Hz and captured at chosen seconds: a quick look at the work.
## xvfb-run -a godot --path . --rendering-driver opengl3 res://tools/ep2_shots/stockpile_crew_shot.tscn -- <out_dir> <view,view> <s,s,s> [w]
const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const CREW := preload("res://src/episode2/extras/stockpile/stockpile_workers.gd")
const VIEWS := {                          # local eye, local target, fov
	"front": [Vector3(-1.0, 2.0, 12.5), Vector3(-0.6, 1.5, 0.0), 62.0], "break": [Vector3(-4.6, 1.6, 6.4), Vector3(-5.4, 0.9, 2.1), 50.0],
	"load": [Vector3(-1.2, 1.6, 6.6), Vector3(-3.6, 0.8, 4.0), 50.0], "push": [Vector3(1.6, 1.4, 6.0), Vector3(-1.6, 0.8, 3.8), 55.0],
	"scale": [Vector3(1.6, 1.7, 5.9), Vector3(2.6, 0.95, 2.2), 50.0], "carry": [Vector3(1.6, 1.6, -1.0), Vector3(4.6, 1.0, -2.6), 60.0],
	"beam": [Vector3(1.9, 1.75, 4.1), Vector3(2.7, 1.2, 1.8), 45.0], "pour": [Vector3(3.0, 1.8, -2.6), Vector3(4.6, 1.0, -4.0), 60.0],
	"heap": [Vector3(-5.6, 1.5, 5.0), Vector3(-5.6, 0.7, 2.0), 50.0], "lift": [Vector3(1.4, 1.4, 4.4), Vector3(2.9, 0.7, 2.6), 50.0],
	"inside": [Vector3(0.2, 1.7, 1.6), Vector3(-1.2, 1.3, -6.0), 68.0], "high": [Vector3(-1.0, 8.0, 9.5), Vector3(-1.0, 0.0, 1.5), 60.0],
}


func _ready() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var world := Node3D.new()
	add_child(world)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	world.add_child(sun)
	Ep2GoldTown.apply_desert_grade(we.environment, sun, 1.0)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	g.mesh = pm
	g.material_override = Ep2GoldTown.desert_ground_mat()
	g.position = SITE.FRONT
	world.add_child(g)
	SITE.build_site(world, [], [])
	var crew: Node3D = CREW.new()
	world.add_child(crew)
	print("CREW ", crew.build([], null))
	crew.set_process(false)
	var vp := SubViewport.new()
	vp.size = Vector2i(960, 540)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.make_current()
	var t: float = 0.0
	for s in a[2].split(","):
		while t < float(s):
			crew.tick(1.0 / 30.0)
			t += 1.0 / 30.0
			if t > float(s) - 0.35:
				await get_tree().process_frame                      # the arm solvers run once a drawn frame
		for v in a[1].split(","):
			var at: Array = VIEWS[v]
			cam.fov = at[2]
			cam.global_position = SITE.to_world(at[0])
			cam.look_at(SITE.to_world(at[1]))
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_jpg(a[0].path_join("%s_%05.1f.jpg" % [v, float(s)]), 0.88)
		print("t %.1f " % t, crew.workers.map(func(w) -> String: return "%s:%s" % [w.id, w.state]))
	get_tree().quit()
