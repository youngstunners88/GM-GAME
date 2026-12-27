extends Node3D
## Inferno walking with his rifle upright in his left fist, alone on plain ground: his left upper arm from the front left, the side and behind.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-method gl_compatibility --fixed-fps 60 --resolution 700x700 --path . \
##       res://tools/ep2_forge/inferno_walk_arm_shot.tscn -- out=<dir> [dump=<file>: his joints at every moment, his own frame]
const MOMENTS := 6
const EVERY := 10                       # steps of 1/60 s between two moments: six of them are one stride
const VIEWS := {"front_left": Vector3(2.2, 1.7, 1.0), "left": Vector3(2.4, 1.7, 0.2), "back_left": Vector3(1.7, 1.75, -1.2)}


func _ready() -> void:
	var out := ".farm/walk_arm"
	var dump := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("dump="): dump = a.substr(5)
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false      # needs --fixed-fps; drawn frames only for the pictures, nothing here uses GPU particles
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.75, 0.80, 0.86)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, 130.0, 0.0)
	add_child(sun)
	var bull: Ep2Actor = walker(self)
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.fov = 30.0
	add_child(cam)
	for i in 90:
		bull.step(1.0 / 60.0)
		await get_tree().process_frame
	var poses: Array = []
	for k in MOMENTS:
		for i in EVERY:
			bull.step(1.0 / 60.0)
			await get_tree().process_frame
		poses.append(joints(bull))
		var turn := Basis(Vector3.UP, bull.facing)
		RenderingServer.render_loop_enabled = true
		for v in VIEWS:
			cam.look_at_from_position(bull.global_position + turn * VIEWS[v], bull.global_position + turn * Vector3(0.35, 1.75, -0.1))
			for f in 3: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [out, v, k])
		RenderingServer.render_loop_enabled = false
	if dump != "":
		var f := FileAccess.open(dump, FileAccess.WRITE)
		f.store_string(JSON.stringify(poses))
	get_tree().quit()


## Inferno as he walks through the woods: dressed, his own gait, the rifle in his left fist.
static func walker(parent: Node, speed := 1.4) -> Ep2Actor:
	var bull := Ep2Actor.new()
	parent.add_child(bull)
	bull.setup(SmeltingFacilityChamber.BULL_RIG_MODEL, SmeltingFacilityChamber.BULL_RIG_H, SmeltingFacilityChamber.BULL_HEIGHT,
		{"walk": SmeltingFacilityChamber.BULL_WALK_CLIP, "run": SmeltingFacilityChamber.BULL_RUN_CLIP}, [SmeltingFacilityChamber.BULL_IDLE])
	Ep2BullGait.install(bull)
	Ep2BullHero.dress(bull)
	Ep2SpatialFit.attach_tap(bull)
	bull.idle_clip = SmeltingFacilityChamber.BULL_IDLE
	bull.play(bull.idle_clip, 1.0, 0.0)
	bull.walk_to(bull.position + Vector3(0.0, 0.0, 60.0), speed)
	return bull


## Every joint's place in his own frame, metres, row by row: {name: 12 numbers}.
static func joints(bull: Ep2Actor) -> Dictionary:
	var sk: Skeleton3D = bull.skeleton
	var data: Dictionary = {}
	for b in sk.get_bone_count():
		var x: Transform3D = bull.global_transform.affine_inverse() * Ep2SpatialFit.bone_world(sk, b)
		data[sk.get_bone_name(b)] = [x.basis.x.x, x.basis.y.x, x.basis.z.x, x.origin.x, x.basis.x.y, x.basis.y.y, x.basis.z.y, x.origin.y, x.basis.x.z, x.basis.y.z, x.basis.z.z, x.origin.z]
	return data
