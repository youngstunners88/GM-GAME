extends Node
## Lil Blunt's certificate in his hand beside his hands on the guns, same camera and light: proof it is the same glove.
##   xvfb-run -a -s "-screen 0 1280x720x24" <godot> --rendering-method gl_compatibility --path . \
##       res://tools/ep2_shots/certificate_hand_shot.tscn -- out=.farm/cert_hand


func _ready() -> void:
	var out := ".farm/cert_hand"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.5, 0.38)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.75, 0.7)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.5, 0.0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 68.0
	cam.near = 0.03
	add_child(cam)
	cam.current = true
	var cert := Ep2CertificateShow.new()
	cam.add_child(cert)
	cert.show_for(100.0)
	for step in [0.25, 0.4, 1.0]:
		while cert.amount < step:
			cert.step(0.02)
		await _shot(out, "cert_%03d" % int(step * 100.0))
	cert.free()
	for id in [Ep2ArmoryState.BORCH, Ep2ArmoryState.BUFF]:
		var gun: Node3D = Ep2ArmoryGunView.make(id)
		cam.add_child(gun)
		gun.scale = Vector3.ONE * Ep2Viewmodel.VM_SCALE
		gun.position = Ep2Viewmodel.VM_HIP_POS + Vector3(gun.get_meta("hip_offset"))
		gun.rotation = gun.get_meta("hip_rotation")
		await _shot(out, "gun_" + id)
		gun.free()
	get_tree().quit()


func _shot(out: String, label: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, label])
