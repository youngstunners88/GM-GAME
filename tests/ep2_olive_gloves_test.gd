extends Node
## Both gloves are the same olive leather on every weapon he can hold: his own glove model, or a scanned glove whose colour (Lab tint of
## its dark, middle and light leather against his at the same brightness), roughness and metal are his glove's, after every pass the viewmodel puts on the gun.
## Run: godot --headless --path . res://tests/ep2_olive_gloves_test.tscn -> "EP2_OLIVE_GLOVES: ALL PASS"
const LIMIT := 3.0
## Points sure to be on a scanned glove, in the model's frame: [centre, radius] on the right hand, then the left.
const SCANNED := {
	Ep2ArmoryState.REM: [[Vector3(0.0, 0.28, -0.13), 0.06]],
	Ep2ArmoryState.WIN: [[Vector3(-0.07, 0.10, -0.45), 0.05], [Vector3(0.10, 0.19, 0.08), 0.05]],
	Ep2ArmoryState.SHOT: [[Vector3(-0.065, -0.085, -0.28), 0.04], [Vector3(-0.08, -0.08, 0.13), 0.05]],
	Ep2ArmoryState.MP18: [[Vector3(-0.055, -0.02, -0.28), 0.035], [Vector3(-0.075, -0.05, 0.07), 0.04]],
	Ep2ArmoryState.TOMMY: [[Vector3(-0.085, -0.09, -0.16), 0.04], [Vector3(-0.08, -0.06, 0.12), 0.04]],
	Ep2ArmoryState.PICK: [[Vector3(0.18, 0.22, -0.02), 0.05]],
}
## Pieces in his glove's own leather on each gun: his gloves, and on the Borchardt the inside of the finger at the trigger.
const HIS_MODEL := {Ep2ArmoryState.BORCH: 2, Ep2ArmoryState.BUFF: 2, Ep2ArmoryState.BOW: 2}
var failures: int = 0
var checks: int = 0
var _images: Dictionary = {}


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok:
		failures += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "  ", detail)


func _lab(c: Color) -> Vector3:
	var l: Color = c.srgb_to_linear()
	var xyz := Vector3(0.4124 * l.r + 0.3576 * l.g + 0.1805 * l.b, 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b, 0.0193 * l.r + 0.1192 * l.g + 0.9505 * l.b) / Vector3(0.9505, 1.0, 1.089)
	var f: Array = [xyz.x, xyz.y, xyz.z].map(func(t: float) -> float: return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0)
	return Vector3(116.0 * f[1] - 16.0, 500.0 * (f[0] - f[1]), 200.0 * (f[1] - f[2]))


func _image(t: Texture2D) -> Image:
	if not _images.has(t):
		var im: Image = t.get_image()
		if im.is_compressed():
			im.decompress()
		_images[t] = im
	return _images[t]


func _texel(t: Texture2D, uv: Vector2) -> Color:
	var im: Image = _image(t)
	return im.get_pixel(int(fposmod(uv.x, 1.0) * im.get_width()), int(fposmod(uv.y, 1.0) * im.get_height()))


## The leather a player sees on the triangles whose middle passes `wanted` (a point in `space`): its dark, middle and light colour as Lab, the
## mean roughness and metal, and how far a room dims it. Every triangle counts by its area.
func _leather(space: Node3D, wanted: Callable) -> Dictionary:
	var seen: Array = []
	var total := 0.0
	var rough := 0.0
	var metal := 0.0
	var darkest := 1.0
	for n in space.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.mesh == null or mi.name == "ArmSleeve" or mi.name == "ForearmSkin":
			continue
		var to_space := Transform3D()
		var up: Node = mi
		while up != space:
			to_space = (up as Node3D).transform * to_space
			up = up.get_parent()
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s) as BaseMaterial3D
			# a room may dim the gun evenly (Ep2Viewmodel.set_exposure): that is light, not leather; any tint stays in the colour
			var dim: float = maxf(m.albedo_color.r, maxf(m.albedo_color.g, m.albedo_color.b))
			var tint: Color = Color(m.albedo_color.r / dim, m.albedo_color.g / dim, m.albedo_color.b / dim)
			var a: Array = mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			var idx := PackedInt32Array(range(v.size())) if a[Mesh.ARRAY_INDEX] == null else a[Mesh.ARRAY_INDEX] as PackedInt32Array
			for t in range(0, idx.size() - 2, 3):
				var p: Array = [to_space * v[idx[t]], to_space * v[idx[t + 1]], to_space * v[idx[t + 2]]]
				if not wanted.call((p[0] + p[1] + p[2]) / 3.0):
					continue
				var size: float = ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).length()
				var at: Vector2 = (uv[idx[t]] + uv[idx[t + 1]] + uv[idx[t + 2]]) / 3.0
				seen.append([_lab(_texel(m.albedo_texture, at) * tint), size])
				total += size
				darkest = minf(darkest, dim)
				rough += size * m.roughness * (_texel(m.roughness_texture, at).g if m.roughness_texture != null else 1.0)
				metal += size * m.metallic * (_texel(m.metallic_texture, at).b if m.metallic_texture != null else 1.0)
	var out := {"faces": seen.size(), "rough": rough / maxf(total, 1e-9), "metal": metal / maxf(total, 1e-9), "tones": [], "tint_at": {}, "dim": darkest}
	seen.sort_custom(func(x: Array, y: Array) -> bool: return x[0].x < y[0].x)
	for band in [[0.1, 0.35], [0.35, 0.65], [0.65, 0.9]]:
		var sum := Vector3.ZERO
		var weight := 0.0
		var run := 0.0
		for e in seen:
			run += e[1]
			if run >= total * band[0] and run <= total * band[1]:
				sum += e[0] * e[1]
				weight += e[1]
		out["tones"].append(sum / maxf(weight, 1e-9))
	var by_light: Dictionary = {}
	for e in seen:
		var k: int = int(e[0].x / 4.0)
		var had: Array = by_light.get(k, [Vector2.ZERO, 0.0])
		by_light[k] = [had[0] + Vector2(e[0].y, e[0].z) * e[1], had[1] + e[1]]
	for k in by_light:
		out["tint_at"][k] = by_light[k][0] / by_light[k][1]
	return out


## His leather's tint (Lab a, b) where it is as bright as `light`.
func _his_tint(his: Dictionary, light: float) -> Vector2:
	var at: float = light / 4.0 - 0.5
	var low: Vector2 = his["tint_at"].get(int(floorf(at)), Vector2.INF)
	var high: Vector2 = his["tint_at"].get(int(floorf(at)) + 1, low)
	return low.lerp(high, at - floorf(at))


func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	var vm := Ep2Viewmodel.new()
	add_child(vm)
	var st := Ep2ArmoryState.post_hideout()
	vm.bind_armory(st)
	vm.attach(cam)
	vm.set_exposure(0.8)                 # as the town does
	var own: Node3D = Ep2LilBluntArms.glove(false)
	add_child(own)
	var his: Dictionary = _leather(own, func(p: Vector3) -> bool: return p.x < 0.06)
	check("his own glove is olive: more green than red, yellow, dark", his["faces"] > 3000 and his["tones"][1].y < -2.0 and his["tones"][1].z > 12.0,
		"Lab %s, roughness %.2f, metal %.2f" % [his["tones"][1], his["rough"], his["metal"]])
	var his_mesh: Mesh = (own.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	var his_material: Material = his_mesh.surface_get_material(0)
	for id in Ep2ArmoryState.IDS + [Ep2ArmoryState.PICK]:
		st.acquire(id)
		st.select(id)
		for i in 60:
			vm.step(1.0 / 60.0, false, false, 0.0)
		var view: Node3D = vm.rifle
		if SCANNED.has(id):
			var model: Node3D = view.get_node_or_null("Hands/HandsModel")
			if model == null:
				model = view.get_node_or_null("Gun")
			if model == null:
				model = view.get_node_or_null("PickaxeHeld")
			if model == null:
				model = view.get_node_or_null("FounderRevolver")
			for k in SCANNED[id].size():
				var spot: Array = SCANNED[id][k]
				var glove: Dictionary = _leather(model, func(p: Vector3) -> bool: return p.distance_to(_rolled(id, spot[0])) < spot[1])
				var side: String = "right" if k == 0 else "left"
				var apart := 0.0
				for b in 3:
					apart = maxf(apart, (Vector2(glove["tones"][b].y, glove["tones"][b].z) - _his_tint(his, glove["tones"][b].x)).length())
				var bright: float = absf(glove["tones"][1].x - his["tones"][1].x)
				check("%s: the %s glove is his olive" % [id, side], glove["faces"] > 60 and apart < LIMIT and bright < 10.0 and glove["dim"] >= 0.75,
					"tint %.1f from his (limit %.1f), brightness %.1f, %d faces, Lab %s" % [apart, LIMIT, bright, glove["faces"], glove["tones"][1]])
				check("%s: the %s glove shines like his leather, not like metal" % [id, side], absf(glove["rough"] - his["rough"]) < 0.06 and absf(glove["metal"] - his["metal"]) < 0.04,
					"roughness %.2f, metal %.2f" % [glove["rough"], glove["metal"]])
		else:
			var hands := 0
			for n in view.find_children("*", "MeshInstance3D", true, false):
				var mi: MeshInstance3D = n
				var under: String = str(view.get_path_to(mi))
				if mi.mesh == null or not under.contains("GunHand") or str(mi.name).begins_with("ForearmSkin"):
					continue
				var m := mi.get_active_material(0) as BaseMaterial3D
				if m.albedo_texture == (his_material as BaseMaterial3D).albedo_texture and m.albedo_color == (his_material as BaseMaterial3D).albedo_color \
						and is_equal_approx(m.roughness, his["rough"]) and is_equal_approx(m.metallic, his["metal"]):
					hands += 1
			check("%s wears his own glove model, untinted" % id, hands == int(HIS_MODEL.get(id, 1)), "%d pieces" % hands)
	# the hand that throws the saloon darts is no gun: his glove model, on the light that follows his hands on a gun
	var darts := Ep2SaloonDarts.new()
	add_child(darts)
	darts._dart_src = MeshInstance3D.new()
	darts._build_hand(cam)
	var dart_glove: Array = darts._hand.get_node("GunHand").find_children("*", "MeshInstance3D", true, false)
	check("the dart hand wears his own glove, lit like his hands on a gun", not dart_glove.is_empty()
		and (dart_glove[0] as MeshInstance3D).get_active_material(0) == his_material
		and dart_glove.all(func(n: Node) -> bool: return (n as VisualInstance3D).layers & Ep2Viewmodel.VM_LIGHT_LAYER != 0))
	darts._dart_src.free()
	print("%d checks, %d failed" % [checks, failures])
	print("EP2_OLIVE_GLOVES: ALL PASS" if failures == 0 else "EP2_OLIVE_GLOVES: %d FAILED" % failures)
	get_tree().quit(1 if failures > 0 else 0)


## The pickaxe view rolls the glove round the handle; the point rolls with it.
func _rolled(id: String, p: Vector3) -> Vector3:
	if id != Ep2ArmoryState.PICK:
		return p
	var axis: Vector3 = Ep2Viewmodel.PICK_AXIS_DIR.normalized()
	return Ep2Viewmodel.PICK_AXIS_AT + (p - Ep2Viewmodel.PICK_AXIS_AT).rotated(axis, Ep2Viewmodel.PICK_GRIP_ROLL)
