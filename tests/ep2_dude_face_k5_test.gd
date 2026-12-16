extends Node
## FIX THE SHIT 5 K5 (founder 2026-12-15, image5: "Dude's face is still fucked scarred", the red circle on his mouth and left cheek).
## H1 (FIX THE SHIT 3) repainted his albedo; the scar was not in the paint. Measured 2026-12-16 in the real stable yard
## (tools/ep2_shots/dude_yard_k5_shot.tscn) and on a neutral stage (tools/ep2_shots/dude_face_k5_shot.tscn):
##   1. the dark slash from his left lens to the corner of his mouth is drawn by his Tripo NORMAL MAP. It survives shadows
##      off and every vertex normal forced up, and it goes the moment the map is off; the importer's tangent frame is
##      degenerate over large patches of his face. Ep2SeamLight drops the map for Dude.
##   2. black flecks through his hair and beard are BACK faces seen through the open seams of the Tripo shell, shaded
##      facing away from the sun. Ep2SeamLight lights a back face like the surface it sits in.
##   3. his albedo shipped without mipmaps (CI generated a default .import), so it sparkles at 3-5 m. The .import is
##      tracked now: lossy, mipmapped.
##   4. the pale bar across his grin (tools/ep2_forge/dude_face_k5_mouth.py): its texels are pulled to warm, shaded ivory.
## Each check below fails on the asset as it shipped before K5.
const GLB := "res://src/episode2/assets/town/dude_stable_owner.glb"
const ALBEDO := "res://src/episode2/assets/town/dude_stable_owner_tripo_rgb_1b1bf3e8-d91b-4db0-accb-798bcb95f686.png"
const YARD := "res://src/episode2/chamber/ep2_stable_yard.gd"
## The grin in the GLB's rest space (metres) and the bar gate; must match tools/ep2_forge/dude_face_k5_mouth.py.
const BOX_X := 0.024
const BOX_Y0 := 0.876
const BOX_Y1 := 0.897
const BOX_Z0 := 0.03
const PALE_MAX := 110.0
var _checks := 0
var _fails := 0


func check(label: String, ok: bool) -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s" % ["PASS" if ok else "FAIL", label])


func _ready() -> void:
	# 3. the albedo's import settings (a missing .import means CI's defaults: no mipmaps)
	var imp := FileAccess.get_file_as_string(ALBEDO + ".import")
	check("his albedo .import is shipped (not CI's default)", imp != "")
	check("his albedo is mipmapped (no sparkle at 3-5 m)", imp.contains("mipmaps/generate=true"))
	check("his albedo is lossy-compressed (pack budget)", imp.contains("compress/mode=1"))
	# the yard applies the K5 pass to Dude
	var yard_src := FileAccess.get_file_as_string(YARD)
	check("the stable yard puts Ep2SeamLight on Dude", yard_src.contains("Ep2SeamLight.apply(folk)"))
	# 1 + 2. the pass itself, on the shipped model
	var scene: Node = (load(GLB) as PackedScene).instantiate()
	add_child(scene)
	var n: int = Ep2SeamLight.apply(scene)
	check("Ep2SeamLight takes his textured surface (%d)" % n, n >= 1)
	var lit := 0
	var normal_off := true
	var body: MeshInstance3D = null
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		for k in mi.get_surface_override_material_count():
			var m := mi.get_surface_override_material(k) as ShaderMaterial
			if m == null:
				continue
			if m.shader == Ep2SeamLight.SHADER:
				lit += 1
				body = mi
			if bool(m.get_shader_parameter("use_normal_tex")):
				normal_off = false
	check("his skin is drawn by the seam-lit shader (back faces lit like their surface)", lit >= 1)
	check("his Tripo normal map is off (it drew the slash by his mouth)", normal_off)
	var code: String = Ep2SeamLight.SHADER.code
	check("the seam shader lights back faces toward the viewer", code.contains("cull_disabled") and code.contains("NORMAL = vec3(0.0, 0.0, 1.0)"))
	# 4. the grin's pale bar, sampled in the shipped albedo through the shipped UVs
	var img := Image.load_from_file(ProjectSettings.globalize_path(ALBEDO))
	if body == null or img == null:
		check("his body mesh and albedo load", false)
		_done()
		return
	var arrays: Array = body.mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var w := img.get_width()
	var h := img.get_height()
	var seen := {}
	var sum := 0.0
	var cnt := 0
	for t in idx.size() / 3:
		var a: int = idx[t * 3]
		var b: int = idx[t * 3 + 1]
		var c: int = idx[t * 3 + 2]
		var ctr: Vector3 = (pos[a] + pos[b] + pos[c]) / 3.0
		if absf(ctr.x) >= BOX_X or ctr.y <= BOX_Y0 or ctr.y >= BOX_Y1 or ctr.z <= BOX_Z0:
			continue
		var p0 := Vector2(fposmod(uv[a].x, 1.0) * w, fposmod(uv[a].y, 1.0) * h)
		var p1 := Vector2(fposmod(uv[b].x, 1.0) * w, fposmod(uv[b].y, 1.0) * h)
		var p2 := Vector2(fposmod(uv[c].x, 1.0) * w, fposmod(uv[c].y, 1.0) * h)
		var lo := p0.min(p1).min(p2).floor()
		var hi := p0.max(p1).max(p2).ceil()
		for y in range(maxi(0, int(lo.y)), mini(h, int(hi.y) + 1)):
			for x in range(maxi(0, int(lo.x)), mini(w, int(hi.x) + 1)):
				var q := Vector2(x + 0.5, y + 0.5)
				if not Geometry2D.point_is_inside_triangle(q, p0, p1, p2):
					continue
				var key: int = y * w + x
				if seen.has(key):
					continue
				seen[key] = true
				var col := img.get_pixel(x, y)
				var lum: float = (col.r + col.g + col.b) / 3.0 * 255.0
				if lum > 100.0:
					sum += lum
					cnt += 1
	var mean: float = sum / maxf(1.0, float(cnt))
	check("the grin's texels found through the shipped UVs (%d)" % cnt, cnt > 100)
	check("the grin is not a pale slit: bar mean %.1f <= %.1f" % [mean, PALE_MAX], cnt > 100 and mean <= PALE_MAX)
	_done()


func _done() -> void:
	print("EP2_DUDE_FACE_K5: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
