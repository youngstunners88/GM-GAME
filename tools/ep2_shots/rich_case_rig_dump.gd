extends Node
## Writes what tools/ep2_blender/author_rich_case.py authors against: Rich's runtime skeleton (rests, model transform), the poses the
## clips must start and end on (Counter, SharpsCounter, as installed at runtime), the rifle in his hand, and the case.
##   godot --headless --path . res://tools/ep2_shots/rich_case_rig_dump.tscn -- out=tools/ep2_blender/rich_case_rig.json
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const POSE := preload("res://src/episode2/actors/ep2_armory_pose.gd")


func _ready() -> void:
	var out := "tools/ep2_blender/rich_case_rig.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	var c: GoldTownChamber = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	await get_tree().process_frame
	c.set_process(false)
	var rich: Ep2TownFolk = c.get_rich()
	var cs: Ep2SharpsCase = c.get("_case")
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(rich.model)
	var ap: AnimationPlayer = rich.anim_player()
	var path := str(ap.get_node(ap.root_node).get_path_to(sk))
	var bones := []
	for b in sk.get_bone_count():
		bones.append({"name": sk.get_bone_name(b), "parent": sk.get_bone_parent(b), "rest": _xf(sk.get_bone_rest(b))})
	var poses := {}
	for clip in ["Counter", "SharpsCounter", "Idle"]:
		var an: Animation = ap.get_animation(clip)
		var pose := {}
		for b in sk.get_bone_count():
			var np := NodePath("%s:%s" % [path, sk.get_bone_name(b)])
			var tr := an.find_track(np, Animation.TYPE_ROTATION_3D)
			var tp := an.find_track(np, Animation.TYPE_POSITION_3D)
			var q: Quaternion = an.rotation_track_interpolate(tr, 0.0) if tr >= 0 else sk.get_bone_rest(b).basis.get_rotation_quaternion()
			var p: Vector3 = an.position_track_interpolate(tp, 0.0) if tp >= 0 else sk.get_bone_rest(b).origin
			pose[sk.get_bone_name(b)] = [q.x, q.y, q.z, q.w, p.x, p.y, p.z]
		poses[clip] = pose
	var inv: Transform3D = cs._xf.affine_inverse()
	var d := {"bones": bones, "poses": poses, "track_path": path,
		"skeleton_in_folk": _xf(rich.global_transform.affine_inverse() * sk.global_transform),
		"rifle_in_hand": _xf(rich.get_meta("sharps_hand_transform")),
		"wrist_right": _v(POSE.wrist_on_rifle("Right")), "wrist_left": _v(POSE.wrist_on_rifle("Left")),
		"rifle_rest": _xf(inv * cs._rest), "hinge": _v(cs._hinge), "pull": _v(Ep2SharpsCase.PULL), "building": _xf(cs._xf),
		"floor_y": (inv * rich.global_position).y, "player": _v(GoldTownChamber.ARMORY_SPOT)}
	for man in [c.get_rich(), c.get_utah()]:
		var msk: Skeleton3D = Ep2SpatialFit.skeleton_of(man.model)
		var map: AnimationPlayer = man.anim_player()
		var mup: Vector3 = (msk.global_basis.inverse() * Vector3.UP).normalized()
		var mright: Vector3 = (msk.global_basis.inverse() * man.global_basis.z).normalized().cross(mup).normalized()
		var line := ""
		for clip in map.get_animation_list(): line += " %s=%.0f" % [clip, POSE._side_lean_deg(map, msk, map.get_animation(clip), mright, mup)]
		print("SIDE_LEAN ", man.name, line)
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	print("RICH_CASE_RIG ", out, " bones ", bones.size(), " building ", cs._xf, " rest ", inv * cs._rest)
	get_tree().quit()


func _xf(x: Transform3D) -> Array:
	var b := x.basis
	return [b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z, x.origin.x, x.origin.y, x.origin.z]


func _v(v: Vector3) -> Array:
	return [v.x, v.y, v.z]
