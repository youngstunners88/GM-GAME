extends Node
## One raven of the woods, close: a full wingbeat, a glide from above and below, a banked turn, and how it lies when shot.
##   godot --rendering-method gl_compatibility --path . res://tools/ep2_shots/raven_shot.tscn -- out=<dir>
var _out := ".farm/raven/shots"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.55, 0.62, 0.66)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.5, 0.52, 0.46)
	world.environment.ambient_light_energy = 0.55
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, -35.0, 0.0)
	sun.light_energy = 1.8
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 32.0
	add_child(cam)
	cam.current = true
	var bird := Ep2Raven.build(Vector3.ZERO, 9.0, 0.0)
	add_child(bird)
	for k in 8:
		bird._phase = TAU * float(k) / 8.0
		bird.pose()
		await _shot(cam, Vector3(1.1, 0.5, -2.2), "beat_%d" % k)
	bird._effort = 0.0
	bird.pose()
	await _shot(cam, Vector3(0.3, 2.3, 0.6), "glide_above")
	await _shot(cam, Vector3(0.5, -2.1, -0.9), "glide_below")
	await _shot(cam, Vector3(0.75, 0.25, -0.75), "head")
	bird.rotation.z = 0.7
	bird.pose(1.2)
	await _shot(cam, Vector3(-0.6, 0.4, 2.3), "bank")
	bird.rotation = Vector3.ZERO
	bird.position = Vector3(0.0, 3.0, 0.0)
	bird.fall(Vector3.ZERO)
	bird.velocity = Vector3.ZERO
	for i in 180: bird.step(1.0 / 60.0)
	await _shot(cam, bird.position + Vector3(1.0, 1.1, 1.4), "lying", bird.position)
	print("RAVEN_SHOT_DONE lying y %.3f settled %s" % [bird.position.y, bird.settled])
	get_tree().quit()


func _shot(cam: Camera3D, from: Vector3, tag: String, at := Vector3.ZERO) -> void:
	cam.global_position = from
	cam.look_at(at, Vector3.UP if absf(from.normalized().y) < 0.95 else Vector3.FORWARD)
	for j in 2: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, tag])
