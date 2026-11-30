extends Node
## B5 (founder 2026-11-29, image13: "Why are they floating and not making contact with the ground"): low cameras on the boots of three
## townspeople standing still, after the crowd has run 12 s. Prints each one's measured sole-to-floor gap with the shot.
##   godot --rendering-method gl_compatibility --path . res://tools/ep2_shots/town_feet_shot.tscn -- out=<dir> tag=<before|after>
var _out := ".farm/town_feet"
var _tag := "after"


func _save(name: String) -> void:
	for j in 5:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_out, _tag, name])


func _sole_gap(f: Ep2TownFolk) -> float:
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(f)
	if sk == null:
		return NAN
	var low: float = INF
	for b in Ep2SpatialFit.foot_bones(sk):
		low = minf(low, (sk.global_transform * sk.get_bone_global_pose(b)).origin.y)
	return (low - Ep2SpatialFit.sole_offset(sk) - Ep2GoldTown.ground_y(f.position)) * 100.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		if a.begins_with("tag="): _tag = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	var town: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(town)
	town.set_physics_process(false)
	town.setup(0, [], 0)
	town.set_process(false)
	for i in 30 * 12:
		town._tick_people(1.0 / 30.0)
		await get_tree().process_frame
	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	cam.current = true
	var n := 0
	for p in town._people.people:
		var f: Ep2TownFolk = p.folk
		if n >= 3 or not is_instance_valid(f) or not f.is_visible_in_tree() or f.is_walking() or f.use_height or "sit" in f.current_clip().to_lower():
			continue
		# hold him still in the pose he is in, so the shot is the measured pose
		p.state = "pause"
		p.timer = 9999.0
		for k in 20:
			town._tick_people(1.0 / 30.0)
			await get_tree().process_frame
		var at: Vector3 = f.global_position
		var side: Vector3 = Vector3(cos(f.facing), 0, -sin(f.facing))
		cam.global_position = Vector3(at.x, Ep2GoldTown.ground_y(at), at.z) + side * 1.6 + Vector3(0, 0.25, 0)
		cam.look_at(Vector3(at.x, Ep2GoldTown.ground_y(at) + 0.12, at.z), Vector3.UP)
		print("TOWNFEET %s %s %s clip %s sole gap %.1f cm" % [_tag, str(p.id), str(f.position), f.current_clip(), _sole_gap(f)])
		await _save("%d_%s" % [n, str(p.id)])
		n += 1
	get_tree().quit()
