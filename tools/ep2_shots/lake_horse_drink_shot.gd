extends Node
## B8 (founder 2026-11-29: "The horse needs to go in the fucking water to drink!!!"): the lake horse at its drink spot - forefeet in the
## shallows, muzzle on the surface - from the side and from the bank path where E mounts him.
##   godot --rendering-method gl_compatibility --path . res://tools/ep2_shots/lake_horse_drink_shot.tscn -- out=<dir>
var _out := ".farm/lake_horse_drink"


func _save(name: String) -> void:
	for j in 5:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name])


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	var c: LogansLakeChamber = load("res://src/episode2/chamber/logans_lake.tscn").instantiate() as LogansLakeChamber
	c.handoff = {"arrived_mounted": true}
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(Ep2ArmoryState.post_hideout())
	c.setup(0, [], 0)
	await get_tree().process_frame
	for i in 60 * 20:
		c.step(1.0 / 60.0)
		if c.get_horse_state() == "drink" and i > 60 * 7:
			break
		await get_tree().process_frame
	for i in 60 * 3:
		c.step(1.0 / 60.0)
		await get_tree().process_frame
	print("DRINKSHOT state %s clip %s neck %.2f err %.3f" % [c.get_horse_state(), c.get_horse_clip(), c.get_horse_neck().weight, c.get_horse_neck().error_m])
	var horse: Node3D = c.get_horse_node()
	var cam := Camera3D.new()
	cam.fov = 55.0
	add_child(cam)
	cam.current = true
	var h: Vector3 = horse.global_position
	cam.global_position = h + Vector3(0.3, 1.0, -4.5)
	cam.look_at(h + Vector3(0.4, 0.4, 0.0), Vector3.UP)
	await _save("1_side")
	cam.global_position = Vector3(-4.1, 1.5, 6.5)
	cam.look_at(h + Vector3(0.0, 0.5, 0.0), Vector3.UP)
	await _save("2_from_bank")
	cam.global_position = h + Vector3(1.9, 0.5, -1.4)
	cam.look_at(h + Vector3(0.6, 0.0, 0.0), Vector3.UP)
	await _save("3_muzzle_close")
	get_tree().quit()
