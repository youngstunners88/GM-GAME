extends Node
## The Stockpile and its crew alone (no town), stepped at a fixed 30 Hz and captured at chosen seconds: a quick look at the work.
## xvfb-run -a godot --path . --fixed-fps 30 --rendering-driver opengl3 res://tools/ep2_shots/stockpile_crew_shot.tscn -- <out_dir> <view,view> <s,s,s>
## A view "breaker-Left" is a close-up of that man's hand.
const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const CREW := preload("res://src/episode2/extras/stockpile/stockpile_workers.gd")
const VIEWS := {                          # local eye, local target, fov
	"front": [Vector3(-1.0, 2.0, 12.5), Vector3(-0.6, 1.5, 0.0), 62.0], "break": [Vector3(-4.6, 1.6, 6.4), Vector3(-5.4, 0.9, 2.1), 50.0],
	"load": [Vector3(-1.2, 1.6, 6.6), Vector3(-3.6, 0.8, 4.0), 50.0], "push": [Vector3(1.6, 1.4, 6.0), Vector3(-1.6, 0.8, 3.8), 55.0],
	"scale": [Vector3(1.6, 1.7, 5.9), Vector3(2.6, 0.95, 2.2), 50.0], "carry": [Vector3(1.6, 1.6, -1.0), Vector3(4.6, 1.0, -2.6), 60.0],
	"beam": [Vector3(1.9, 1.75, 4.1), Vector3(2.7, 1.2, 1.8), 45.0], "pour": [Vector3(3.0, 1.8, -2.6), Vector3(4.6, 1.0, -4.0), 60.0],
	"heap": [Vector3(-5.6, 1.5, 5.0), Vector3(-5.6, 0.7, 2.0), 50.0], "lift": [Vector3(1.4, 1.4, 4.4), Vector3(2.9, 0.7, 2.6), 50.0],
	"inside": [Vector3(0.2, 1.7, 1.6), Vector3(-1.2, 1.3, -6.0), 68.0], "dig": [Vector3(6.6, 1.7, 7.4), Vector3(9.2, 0.8, 3.9), 50.0], "digc": [Vector3(7.6, 1.5, 6.6), Vector3(8.6, 0.85, 3.75), 50.0], "digs": [Vector3(5.9, 1.5, 3.3), Vector3(8.4, 0.9, 3.75), 48.0], "tip": [Vector3(-6.4, 1.7, 7.6), Vector3(-9.4, 0.8, 4.2), 55.0],
	"count": [Vector3(0.9, 1.7, 0.2), Vector3(-0.8, 0.9, -3.4), 62.0], "yard": [Vector3(0.0, 6.5, 17.5), Vector3(0.0, 0.0, 2.5), 62.0], "pick": [Vector3(-6.0, 1.55, 7.2), Vector3(-6.7, 0.75, 3.1), 46.0],
	"smoke": [Vector3(-2.2, 1.6, 7.0), Vector3(-3.9, 1.25, 4.85), 36.0], "smoke2": [Vector3(-3.0, 1.62, 5.75), Vector3(-3.85, 1.42, 4.85), 38.0], "founder": [Vector3(-8.2, 1.7, 9.6), Vector3(-5.0, 0.9, 2.6), 62.0], "dirt": [Vector3(9.6, 1.7, 7.2), Vector3(9.7, 0.5, 4.9), 45.0], "high": [Vector3(-1.0, 8.0, 9.5), Vector3(-1.0, 0.0, 1.5), 60.0],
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
	if a.size() > 3:
		await _by_job(crew, vp, cam, a[0], a[3].split(","))
		get_tree().quit()
		return
	var t: float = 0.0
	# nothing is drawn between shots: needs --fixed-fps 30, and must go if the yard gets GPU particles
	RenderingServer.render_loop_enabled = false
	for s in a[2].split(","):
		while t < float(s):
			crew.tick(1.0 / 30.0)
			t += 1.0 / 30.0
			if t > float(s) - 4.0:
				await get_tree().process_frame                      # the arm solvers and the smoke run once a frame
		RenderingServer.render_loop_enabled = true
		for v in a[1].split(","):
			var at: Array = _hand_view(crew, v) if v.contains("-") else VIEWS[v]
			cam.fov = at[2]
			cam.global_position = SITE.to_world(at[0])
			cam.look_at(SITE.to_world(at[1]))
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_jpg(a[0].path_join("%s_%05.1f.jpg" % [v, float(s)]), 0.88)
		RenderingServer.render_loop_enabled = false
		print("t %.1f " % t, crew.workers.map(func(w) -> String: return "%s:%s" % [w.id, w.state]))
	get_tree().quit()


## With a 4th argument "breaker:swing:0.1,hauler:push:2": each man's hands the first time he is that many seconds into that job.
func _by_job(crew: Node3D, vp: SubViewport, cam: Camera3D, out: String, jobs: PackedStringArray) -> void:
	var left: Array = Array(jobs)
	for i in 30 * 170:
		crew.tick(1.0 / 30.0)
		await get_tree().process_frame
		for j in left.duplicate():
			var w = crew.by_id[j.get_slice(":", 0)]
			if w.state != j.get_slice(":", 1) or w.t < float(j.get_slice(":", 2)): continue
			left.erase(j)
			for side in ["Left", "Right"]:
				var at: Array = _hand_view(crew, "%s-%s" % [w.id, side])
				cam.fov = at[2]
				cam.global_position = SITE.to_world(at[0])
				cam.look_at(SITE.to_world(at[1]))
				vp.render_target_update_mode = SubViewport.UPDATE_ONCE
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				vp.get_texture().get_image().save_jpg(out.path_join("%s_%s_%s.jpg" % [w.id, w.state, side]), 0.9)
		if left.is_empty(): break
	print("not seen: ", left)


## "breaker-Left": close on that man's hand, from outside and a little in front of it.
func _hand_view(crew: Node3D, v: String) -> Array:
	var w = crew.by_id[v.get_slice("-", 0)]
	var side: String = v.get_slice("-", 1)
	var sk: Skeleton3D = w.folk.skel
	var at: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(side + "HandMiddle1")).origin
	if w.folk.ik[side].reach_weight > 0.5: at = w.folk.ik[side].target_world              # the posed hand is there; the bone reads the clip
	var out: Vector3 = w.folk.global_basis.x.normalized() * (1.0 if side == "Left" else -1.0)
	var eye: Vector3 = at + out * 0.62 + w.folk.global_basis.z.normalized() * 0.42 + Vector3.UP * 0.30
	var inv: Transform3D = SITE.xform().affine_inverse()
	return [inv * eye, inv * at, 32.0]
