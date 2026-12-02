extends Node
## P1-8 (founder 2026-11-22, image2): the Reserve turned to face the church, RESERVE as a gold header above the door.
## Frames: the founder's camera (south-west of the old door, looking north-east), the new front straight on, and the view out of the door.
##   godot --rendering-method gl_compatibility --path . res://tools/ep2_shots/reserve_shot.tscn -- out=<dir> [c3=1]
## c3=1 (New Fixes C3, walk round the Reserve): also a top-down frame with the walk-round loop (green, 1 m off the plinth) and the
## room's old flat east edge x 40 (red, which cut through the plinth), and two eye-level frames from behind the Reserve.
const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
var _out := ".farm/reserve"
var _c3 := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		if a == "c3=1": _c3 = true
	DirAccess.make_dir_recursive_absolute(_out)
	var town: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(town)
	town.set_physics_process(false)
	town.setup(0, [], 0)
	town.set_process(false)
	var cam := Camera3D.new()
	cam.fov = 75.0
	add_child(cam)
	cam.current = true
	var xf: Transform3D = SITE.reserve_xform()
	var door: Vector3 = xf.origin
	var out_dir: Vector3 = xf.basis * Vector3(0.0, 0.0, 1.0)
	var church: Vector3 = Ep2GoldTown.local_to_world("Church", Vector3.ZERO)
	for v in [["founder", Vector3(30.5, 1.6, 1499.5), Vector3(39.0, 1.9, 1486.0)],
			["front", door + out_dir * 9.0 + Vector3(0.0, 1.6, 0.0), door + Vector3(0.0, 3.0, 0.0)],
			["door_out", xf * SITE.RESERVE_INSPECT + Vector3(0.0, 1.6, 0.0), church + Vector3(0.0, 4.0, 0.0)]]:
		cam.global_position = v[1]
		cam.look_at(v[2], Vector3.UP)
		for j in 6:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, v[0]])
	if _c3:
		_walk_round_marks()
		for v in [["c3_topdown", Vector3(38.0, 30.0, 1485.6), Vector3(38.0, 0.0, 1485.5)],
				["c3_behind_north", Vector3(42.9, 1.6, 1479.0), Vector3(42.9, 1.4, 1492.0)],
				["c3_behind_south", Vector3(42.9, 1.6, 1492.0), Vector3(42.9, 1.4, 1479.0)]]:
			cam.global_position = v[1]
			cam.look_at(v[2], Vector3.FORWARD if v[0] == "c3_topdown" else Vector3.UP)
			for j in 6:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, v[0]])
	print("RESERVE_SHOT_DONE ", _out)
	get_tree().quit()


## The walk-round loop the stockpile test walks (green posts every metre) and the old room edge x 40 (red), for the top-down frame.
func _walk_round_marks() -> void:
	var green := StandardMaterial3D.new()
	green.albedo_color = Color(0.1, 0.9, 0.2)
	green.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.95, 0.1, 0.1)
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var loop: Array = [Vector2(33.1, 1480.1), Vector2(42.9, 1480.1), Vector2(42.9, 1490.9), Vector2(33.1, 1490.9), Vector2(33.1, 1480.1)]
	for i in loop.size() - 1:
		var a: Vector2 = loop[i]
		var b: Vector2 = loop[i + 1]
		for k in int(a.distance_to(b)) + 1:
			_post(a.lerp(b, float(k) / a.distance_to(b)), green, 0.25)
	for k in 19:
		_post(Vector2(40.0, 1476.0 + k), red, 0.18)


func _post(at: Vector2, mat: Material, r: float) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(r, 0.3, r)
	m.mesh = bm
	m.material_override = mat
	m.position = Vector3(at.x, 0.15, at.y)
	add_child(m)
