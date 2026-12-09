extends Node3D
## F9 (2026-12-09): how much of a landmark oak's crown is actually drawn at each distance - the "half appearing" trees of image6, measured
## exactly instead of by sky contrast. One oak on a flat plain under a dusk sky, the camera at the mounted eye (2.18 m), 1280x720. At each
## distance the frame is rendered with the oak and without it; the crown's coverage is the share of pixels inside the crown's own screen box
## (upper two thirds) that differ. A crown that loses its leaves with distance (alpha-scissor cards thinning out down the mip chain) shows
## as coverage falling against the same crown up close; a solid silhouette holds its share.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-method gl_compatibility --resolution 1280x720 --path . \
##     res://tools/ep2_shots/f9_oak_coverage.tscn -- out=.farm/f9/cov keep=0.45
## keep= overrides the oak's mip_alpha_keep (0 = the leaves as they were before F9) so the two runs compare on one board.
const OAK := "res://src/episode2/extras/auction/oak/auction_oak.gd"
const DISTS := [30.0, 45.0, 60.0, 80.0, 100.0, 125.0, 150.0, 175.0, 200.0, 250.0]
var _out := ".farm/f9/cov"
var _keep: float = -1.0
var _seed: int = 1129


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		elif a.begins_with("keep="): _keep = float(a.substr(5))
		elif a.begins_with("seed="): _seed = int(a.substr(5))
	DirAccess.make_dir_recursive_absolute(_out)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = AuctionRoadChamber.DUSK_SKY_TOP
	sky.sky_horizon_color = AuctionRoadChamber.DUSK_SKY_HORIZON
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = AuctionRoadChamber.DUSK_AMBIENT
	env.ambient_light_energy = 0.42
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-7.0), deg_to_rad(-20.0), 0)
	sun.light_color = AuctionRoadChamber.DUSK_SUN
	sun.light_energy = 0.62
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1200, 1200)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.55, 0.40, 0.27)
	ground.material_override = gm
	add_child(ground)
	var oak: Node3D = (load(OAK) as GDScript).new()
	add_child(oak)
	oak.call("build", _seed, 1.0)
	var crown := oak.get_node("OakCrown") as MeshInstance3D
	if _keep >= 0.0 and crown.material_override is ShaderMaterial:
		(crown.material_override as ShaderMaterial).set_shader_parameter("mip_alpha_keep", _keep)
	var cam := Camera3D.new()
	cam.fov = 75.0
	add_child(cam)
	cam.make_current()
	var rows: Array = []
	for d in DISTS:
		cam.position = Vector3(0, AuctionRoadChamber.MOUNTED_EYE, d)
		cam.look_at(Vector3(0, oak.get("height") * 0.55, 0))
		oak.visible = true
		await _frames(4)
		var with_oak: Image = get_viewport().get_texture().get_image()
		oak.visible = false
		await _frames(4)
		var without: Image = get_viewport().get_texture().get_image()
		var r: Rect2i = _box(cam, crown)
		var top := Rect2i(r.position, Vector2i(r.size.x, maxi(1, r.size.y * 2 / 3)))
		var hit: int = 0
		var n: int = 0
		for y in range(maxi(0, top.position.y), mini(with_oak.get_height(), top.end.y)):
			for x in range(maxi(0, top.position.x), mini(with_oak.get_width(), top.end.x)):
				n += 1
				var a: Color = with_oak.get_pixel(x, y)
				var b: Color = without.get_pixel(x, y)
				if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.06:
					hit += 1
		with_oak.save_png("%s/oak_%03d.png" % [_out, int(d)])
		rows.append({"dist_m": d, "box": [r.position.x, r.position.y, r.end.x, r.end.y], "coverage": snappedf(float(hit) / maxf(1.0, n), 0.001)})
		print("F9_OAK_COVERAGE %3d m: %.3f (%d px box)" % [int(d), rows[-1].coverage, n])
	var f := FileAccess.open(_out + "/coverage.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"seed": _seed, "keep": _keep, "rows": rows}, "  "))
	f.close()
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in n:
		await RenderingServer.frame_post_draw


func _box(cam: Camera3D, mi: MeshInstance3D) -> Rect2i:
	var box: AABB = mi.mesh.get_aabb()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in 8:
		var q: Vector2 = cam.unproject_position(mi.global_transform * box.get_endpoint(i))
		lo = lo.min(q)
		hi = hi.max(q)
	return Rect2i(Vector2i(lo.floor()), Vector2i((hi - lo).ceil()))
