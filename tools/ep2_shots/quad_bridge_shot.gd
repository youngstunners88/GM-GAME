extends Node
## New Fixes C5: Inferno's road round the Reserve and over his bridge. Frames: the route from above (green posts = the ride back in,
## red = the old road through the Reserve), the bridge side-on over the river and the rails, the bridge from the town's south edge, and
## the quad on the deck over the track.
##   godot --rendering-method gl_compatibility --path . res://tools/ep2_shots/quad_bridge_shot.tscn -- out=<dir>
const TOWN := preload("res://src/episode2/chamber/gold_town.gd")
var _out := ".farm/quad_bridge"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	var town: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(town)
	town.set_physics_process(false)
	town.setup(0, [], 0)
	town.set_process(false)
	var green := _mat(Color(0.1, 0.9, 0.2))
	var red := _mat(Color(0.95, 0.1, 0.1))
	_trail(TOWN.QUAD_RETURN, green)
	_trail([Vector3(70.0, 0.0, 1500.0), Vector3(16.0, 0.0, 1478.0)], red)
	var quad := Ep2TownQuad.new()
	add_child(quad)
	quad.build()
	quad.drive(TOWN.QUAD_RETURN)
	for i in 400:                                   # ride it up onto the deck over the rails
		quad.step(1.0 / 30.0)
		if quad.position.z < Ep2GoldTown.TRACK_Z + 1.0:
			break
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 900.0
	add_child(cam)
	cam.current = true
	for v in [["route_topdown", Vector3(48.0, 150.0, 1515.0), Vector3(48.0, 0.0, 1514.0), Vector3.FORWARD],
			["bridge_side", Vector3(52.0, 3.0, 1546.0), Vector3(96.0, 3.5, 1546.0), Vector3.UP],
			["bridge_from_town", Vector3(38.0, 1.7, 1494.0), Vector3(96.0, 3.0, 1540.0), Vector3.UP],
			["quad_on_deck", quad.position + Vector3(-14.0, 3.0, 4.0), quad.position + Vector3(0.0, 1.0, 0.0), Vector3.UP]]:
		cam.global_position = v[1]
		cam.look_at(v[2], v[3])
		for j in 6:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, v[0]])
	print("QUAD_BRIDGE_SHOT_DONE ", _out, " quad at ", quad.position)
	get_tree().quit()


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _trail(pts: Array, mat: Material) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var n: int = int(a.distance_to(b) / 2.0) + 1
		for k in n:
			var m := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.9, 0.5, 0.9)
			m.mesh = bm
			m.material_override = mat
			m.position = a.lerp(b, float(k) / float(n)) + Vector3(0.0, 0.3, 0.0)
			add_child(m)
