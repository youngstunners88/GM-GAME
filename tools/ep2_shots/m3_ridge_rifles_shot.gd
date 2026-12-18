extends Node
## FIX THE SHIT 7 M3 (founder 2026-12-18: "holding the rifles upside down ... more of hammer's men here on top that have winchesters"):
## the ridge men through the real session (Ep2Playtest.RIDGE), the camera beside a Winchester man and a Sharps man at the first overlook,
## in both baked poses (Idle = low ready, Draw = aimed), plus the ridge top from the overlook (all nine posts in the world).
##   xvfb-run -a godot --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --resolution 1280x720 \
##     --path . res://tools/ep2_shots/m3_ridge_rifles_shot.tscn -- out=docs/captures/fix-the-shit-7/m3
var _out := "docs/captures/fix-the-shit-7/m3"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.configure(Episode2Tracks.LEGS, true)
	s.armory.restore(Ep2ArmoryState.new().snapshot())
	s.start_playtest(Ep2Playtest.RIDGE)
	for i in 40:
		await get_tree().process_frame
	var c: RiverCoverChamber = s.get_active() as RiverCoverChamber
	s.set_process(false)
	if c != null:
		c.set_process(false)
		c.set_physics_process(false)
	var cam := Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	cam.make_current()
	var men: Array = c.get_watchers() if c != null else []
	print("M3_RIDGE_SHOT: %d men" % men.size())
	var picks: Dictionary = {}
	for w in men:
		if not picks.has(str(w["gun"])):
			picks[str(w["gun"])] = w
	for gun in picks.keys():
		var folk: Ep2TownFolk = picks[gun]["folk"]
		for pose in ["idle", "draw"]:
			folk.set_pose(pose)
			await _frames(3)
			# beside the gun itself: 1.3 m out to its side (horizontal, square to the barrel), level with it, looking at its middle
			var wrap: Node3D = null
			for n in [Ep2HammerLoadout.HELD_WIN, Ep2HammerLoadout.HELD_SHARPS]:
				for node in folk.model.find_children(n, "Node3D", true, false):
					if (node as Node3D).is_visible_in_tree():
						wrap = node
			if wrap == null:
				continue
			var along: Vector3 = wrap.global_transform.basis.z.normalized()
			var mid: Vector3 = wrap.global_transform.origin + along * 0.6
			var across: Vector3 = Vector3(along.x, 0, along.z).cross(Vector3.UP).normalized()
			if across.dot(Vector3(sin(folk.facing), 0, cos(folk.facing)).cross(Vector3.UP)) < 0.0:
				across = -across
			cam.global_position = mid + across * 1.3 + Vector3(0, 0.15, 0)
			cam.look_at(mid)
			await _frames(6)
			get_viewport().get_texture().get_image().save_png("%s/m3_%s_%s.png" % [_out, gun.to_lower(), pose])
			print("M3_RIDGE_SHOT: %s %s" % [gun, pose])
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in n:
		await RenderingServer.frame_post_draw
