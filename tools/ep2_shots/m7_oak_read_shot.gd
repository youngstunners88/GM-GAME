extends Node3D
## FIX THE SHIT 7 M7 (founder 2026-12-18, 4th ask: "huge rounded and have fucking red apples"): what the landmark oaks look like from HIS
## frame - riding up the road to the auction grounds at dusk - measured in pixels, not in code counts. The two oaks stand where
## Ep2AuctionHouse.OAKS puts them (gate at z -44), the camera rides at the mounted eye on the road centre, `dist` metres out from the gate,
## looking at the hall. Each frame is drawn with and without the oaks: the pixels that change are each crown's mask. Per tree:
##   width_px      the crown mask's width (huge)
##   fill          mask area / the ellipse inscribed in its box (rounded: a full dome fills >= 0.75 of it)
##   aspect        box width / box height of the crown part (above the trunk)
##   red_blobs     connected blobs (>= 3 px) of apple red (R > 150, R > 1.8 G, R > 1.8 B, 0-255) inside the mask
## Run (also used by tests/ep2_m7_oak_read_test.tscn through the same static `measure`):
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-method gl_compatibility --resolution 1280x720 --path . \
##     res://tools/ep2_shots/m7_oak_read_shot.tscn -- out=docs/captures/fix-the-shit-7/m7 light=dusk dist=45
const OAK := "res://src/episode2/extras/auction/oak/auction_oak.gd"
const GATE_Z := -44.0
var _out := "docs/captures/fix-the-shit-7/m7"
var _light := "dusk"
var _dists: Array = [45.0, 20.0]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		elif a.begins_with("light="): _light = a.substr(6)
		elif a.begins_with("dist="):
			_dists = []
			for d in a.substr(5).split(","):
				_dists.append(float(d))
	DirAccess.make_dir_recursive_absolute(_out)
	var rows: Array = []
	for d in _dists:
		var r: Dictionary = await measure(self, float(d), _light, "%s/m7_oaks_%s_%dm.png" % [_out, _light, int(d)])
		rows.append(r)
		print("M7_OAK_READ %s %d m: %s" % [_light, int(d), JSON.stringify(r.trees)])
	var f := FileAccess.open("%s/m7_oaks_%s.json" % [_out, _light], FileAccess.WRITE)
	f.store_string(JSON.stringify(rows, "  "))
	f.close()
	get_tree().quit(0)


## Builds the stage under `host`, renders at `dist` m from the gate, returns {dist, light, trees: [{width_px, fill, aspect, red_blobs}]}.
static func measure(host: Node, dist: float, light: String, save_path: String = "") -> Dictionary:
	var stage := Node3D.new()
	host.add_child(stage)
	var dusk: bool = light != "noon"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = AuctionRoadChamber.DUSK_SKY_TOP if dusk else Color(0.35, 0.55, 0.85)
	sky.sky_horizon_color = AuctionRoadChamber.DUSK_SKY_HORIZON if dusk else Color(0.75, 0.82, 0.9)
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = AuctionRoadChamber.DUSK_AMBIENT if dusk else Color(0.7, 0.72, 0.75)
	env.ambient_light_energy = 0.42 if dusk else 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	var sun := DirectionalLight3D.new()
	# his frame: the sun low BEHIND the hall (backlit crowns) at dusk; high and to the side at noon
	sun.rotation = Vector3(deg_to_rad(-7.0), deg_to_rad(180.0), 0) if dusk else Vector3(deg_to_rad(-55.0), deg_to_rad(-30.0), 0)
	sun.light_color = AuctionRoadChamber.DUSK_SUN if dusk else Color(1, 0.97, 0.9)
	sun.light_energy = 0.62 if dusk else 1.0
	stage.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1200, 1200)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.45, 0.30, 0.2)
	ground.material_override = gm
	stage.add_child(ground)
	var oaks: Array = []
	for row in Ep2AuctionHouse.OAKS:
		var oak: Node3D = (load(OAK) as GDScript).new()
		stage.add_child(oak)
		oak.position = row[0]
		oak.rotation.y = float(int(row[1]) % 628) / 100.0
		oak.call("build", int(row[1]), float(row[2]))
		oaks.append(oak)
	var cam := Camera3D.new()
	cam.fov = 75.0
	stage.add_child(cam)
	cam.make_current()
	cam.position = Vector3(0, AuctionRoadChamber.MOUNTED_EYE, GATE_Z + dist)
	cam.look_at(Vector3(0, 6.0, GATE_Z - 10.0))
	var tree: SceneTree = host.get_tree()
	var vp: Viewport = host.get_viewport()
	for o in oaks:
		o.visible = true
	await _frames(tree, 6)
	var with_all: Image = vp.get_texture().get_image()
	if save_path != "":
		with_all.save_png(save_path)
	# one frame with NO oak: the leaves sway (shader TIME), so each tree's mask is "differs from the empty frame", split by tree
	for o in oaks:
		o.visible = false
	await _frames(tree, 4)
	var without: Image = vp.get_texture().get_image()
	var res: Array = []
	for i in oaks.size():
		# the screen columns that belong to this tree: halfway to the neighbouring tree's trunk
		var xs: Array = []
		for o in oaks:
			xs.append(cam.unproject_position((o as Node3D).global_position).x)
		var x0: float = 0.0
		var x1: float = float(with_all.get_width())
		for j in oaks.size():
			if j != i:
				if xs[j] < xs[i]: x0 = maxf(x0, (xs[i] + xs[j]) * 0.5)
				else: x1 = minf(x1, (xs[i] + xs[j]) * 0.5)
		res.append(_tree_metrics(with_all, without, cam, oaks[i], int(x0), int(x1)))
	stage.queue_free()
	await _frames(tree, 2)
	return {"dist": dist, "light": light, "trees": res}


static func _tree_metrics(img: Image, without: Image, cam: Camera3D, oak: Node3D, x0: int, x1: int) -> Dictionary:
	var w: int = img.get_width()
	var h: int = img.get_height()
	# the crown starts above the fork; project the crown's lowest leaf height to screen so the trunk does not count
	var crown_floor: float = float(oak.get("crown_floor")) if oak.get("crown_floor") != null else 4.0
	var floor_px: int = int(cam.unproject_position(oak.global_transform * Vector3(0, crown_floor, 0)).y)
	var mask := PackedByteArray()
	mask.resize(w * h)
	var lo := Vector2i(w, h)
	var hi := Vector2i(-1, -1)
	var area := 0
	for y in range(0, mini(h, floor_px)):
		for x in range(maxi(0, x0), mini(w, x1)):
			var a: Color = img.get_pixel(x, y)
			var b: Color = without.get_pixel(x, y)
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.06:
				mask[y * w + x] = 1
				area += 1
				lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
				hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
	if area == 0:
		return {"width_px": 0, "fill": 0.0, "aspect": 0.0, "red_blobs": 0}
	var bw: float = float(hi.x - lo.x + 1)
	var bh: float = float(hi.y - lo.y + 1)
	var fill: float = float(area) / (PI * bw * 0.5 * bh * 0.5)
	# red blobs: 4-connected components of apple-red pixels inside the mask, counted when >= 3 px
	var seen := PackedByteArray()
	seen.resize(w * h)
	var blobs := 0
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var i: int = y * w + x
			if mask[i] == 0 or seen[i] == 1 or not _red(img.get_pixel(x, y)):
				continue
			var stack: Array = [Vector2i(x, y)]
			seen[i] = 1
			var n := 0
			while not stack.is_empty():
				var p: Vector2i = stack.pop_back()
				n += 1
				for dlt in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = p + dlt
					if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h:
						continue
					var j: int = q.y * w + q.x
					if seen[j] == 0 and mask[j] == 1 and _red(img.get_pixel(q.x, q.y)):
						seen[j] = 1
						stack.append(q)
			if n >= 3:
				blobs += 1
	return {"width_px": int(bw), "height_px": int(bh), "fill": snappedf(fill, 0.001), "aspect": snappedf(bw / bh, 0.01), "red_blobs": blobs}


static func _red(c: Color) -> bool:
	return c.r * 255.0 > 150.0 and c.r > 1.8 * c.g and c.r > 1.8 * c.b


static func _frames(tree: SceneTree, n: int) -> void:
	for i in n:
		await RenderingServer.frame_post_draw
