extends Node
## FIX THE SHIT 4 J12 capture: Logan's Lake from Lil Blunt's eye on the bank, the horse drinking in the shallows; [E] (the real
## start_rig path) and frames at 0.0 / 0.4 / 1.2 s after it. Before J12 the horse walks off with its muzzle still down; after it, it
## hears his whistle and lifts its head first, then comes.
##   xvfb-run -a ... --rendering-method gl_compatibility --path . res://tools/ep2_shots/mount_whistle_shot.tscn -- out=<dir>
const LAKE := preload("res://src/episode2/chamber/logans_lake.tscn")
const DT := 1.0 / 30.0

func _ready() -> void:
	var out := ".farm/mount_whistle"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	var c: LogansLakeChamber = LAKE.instantiate() as LogansLakeChamber
	c.handoff = {"arrived_mounted": true}
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(Ep2ArmoryState.post_hideout())
	c.setup(0, [], 0)
	for i in 300:
		c.step(DT)
		if c.get_horse_state() == "drink": break
	c._place_horse(LogansLakeChamber.HORSE_DRINK, LogansLakeChamber.HORSE_DRINK_YAW)
	c._horse_state = "drink"
	c._show_blocks_control = false
	var eye: Vector3 = c._collide(Vector3(-4.1, 0, 5.0))   # the bank path (where the founder mounts after the river)
	for i in 90:
		c._player_pos = eye
		var d: Vector3 = c._horse.position - eye
		c._look_yaw = atan2(d.x, d.z)
		c._look_pitch = -0.12
		c.step(DT)
		if i % 6 == 0: await get_tree().process_frame
	c._beat = LogansLakeChamber.Beat.ROAD
	c.start_rig("")
	var t := 0.0
	for mark in [0.0, 0.4, 1.2]:
		while t < mark - 0.001:                       # one rendered frame per step: the horse's clips move on the frame clock
			c.step(DT)
			t += DT
			await get_tree().process_frame
		for _k in 3: await get_tree().process_frame
		var path := "%s/t%02d.png" % [out, int(round(mark * 10.0))]
		get_viewport().get_texture().get_image().save_png(path)
		# and a witness camera 3.5 m off the horse's flank, so the head can be seen at the size of a board cell
		var eye_cam: Camera3D = get_viewport().get_camera_3d()
		var w := Camera3D.new()
		add_child(w)
		var hp: Vector3 = c._horse.global_position
		w.global_position = hp + Vector3(-1.2, 1.5, -3.4)
		w.look_at(hp + Vector3(0.4, 0.9, 0.0), Vector3.UP)
		w.make_current()
		for _k in 3: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(path.replace(".png", "_side.png"))
		w.queue_free()
		if eye_cam: eye_cam.make_current()
		var neck: Ep2HorseDrinkNeck = c.get_horse_neck()
		print("SHOT %s neck %.2f horse %s whistles %d" % [path, neck.weight if neck else -1.0, c._horse.position, int(c.get_meta("mount_whistles", 0))])
	get_tree().quit()
