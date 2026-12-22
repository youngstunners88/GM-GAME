extends Node
## Dude's face as it ships: mipmapped and lossy textures, the seam-lit shader with no Tripo normal map, and the rebuilt face
## (tools/ep2_forge/dude_face_rebuild.py) on its own surface and texture. The mesh itself is measured by that script's --check.
const GLB := "res://src/episode2/assets/town/dude_stable_owner.glb"
const ALBEDO := "res://src/episode2/assets/town/dude_stable_owner_tripo_rgb_1b1bf3e8-d91b-4db0-accb-798bcb95f686.png"
const YARD := "res://src/episode2/chamber/ep2_stable_yard.gd"
const FACE := "res://src/episode2/assets/town/dude_stable_owner_dude_face.png"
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
	# 4. the rebuilt face is a surface of its own, drawn with its own texture
	var faces := 0
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (node as MeshInstance3D).mesh
		for k in mesh.get_surface_count():
			var sm := mesh.surface_get_material(k) as BaseMaterial3D
			if sm != null and sm.albedo_texture != null and sm.albedo_texture.resource_path == FACE: faces += 1
	check("his face wears the rebuilt texture (%d)" % faces, faces == 1)
	var face_imp := FileAccess.get_file_as_string(FACE + ".import")
	check("the face texture is shipped mipmapped", face_imp.contains("mipmaps/generate=true"))
	_done()


func _done() -> void:
	print("EP2_DUDE_FACE_K5: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
