class_name Ep2SeamLight
## FIX THE SHIT 5 K5 (founder 2026-12-15, image5: "Dude's face is still fucked scarred"). Swaps each textured glTF material under
## `root` for the same PBR surface drawn by src/episode2/art/ep2_seam_light.gdshader, whose back faces are lit as if they faced
## the viewer. The undersides of Tripo hair strands and the inside of the head, seen through the open seams of the shell, stop
## reading as black flecks and dark scratches across the face. Front faces keep their exact base colour and roughness; the Tripo
## normal map is dropped (it drew the slash beside his mouth, see from_standard);
## untextured surfaces (Dude's dark lens glass) are left as they are.
## Measured with tools/ep2_shots/dude_face_k5_shot.tscn at the game camera; gated by tests/ep2_dude_face_k5_test.tscn.
## Used for Dude only (Ep2StableYard._build_actor): change nothing else on any other character.

const SHADER := preload("res://src/episode2/art/ep2_seam_light.gdshader")


## Replaces every StandardMaterial3D that carries a base-colour texture, on every MeshInstance3D under `root`, as a surface
## override. Returns how many surfaces were swapped.
static func apply(root: Node) -> int:
	var n: int = 0
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var src: Material = mi.get_active_material(i)
			if not (src is StandardMaterial3D):
				continue
			var s: StandardMaterial3D = src
			if s.albedo_texture == null:
				continue
			mi.set_surface_override_material(i, from_standard(s))
			n += 1
	return n


## The seam-lit twin of a glTF StandardMaterial3D (same textures, factors and channels).
static func from_standard(s: StandardMaterial3D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.resource_name = "Ep2SeamLit_" + s.resource_name
	m.set_shader_parameter("albedo", s.albedo_color)
	m.set_shader_parameter("albedo_tex", s.albedo_texture)
	m.set_shader_parameter("use_albedo_tex", s.albedo_texture != null)
	m.set_shader_parameter("metallic", s.metallic)
	m.set_shader_parameter("roughness", s.roughness)
	m.set_shader_parameter("metallic_tex", s.metallic_texture)
	m.set_shader_parameter("use_metallic_tex", s.metallic_texture != null)
	m.set_shader_parameter("metallic_channel", _channel(s.metallic_texture_channel))
	m.set_shader_parameter("roughness_tex", s.roughness_texture)
	m.set_shader_parameter("use_roughness_tex", s.roughness_texture != null)
	m.set_shader_parameter("roughness_channel", _channel(s.roughness_texture_channel))
	# The Tripo normal map is NOT used. Measured 2026-12-16 at the game camera: with it, a dark slash runs from his left lens
	# to the corner of his mouth (the founder's image5 circle) and scratches cross both cheeks; with it off, they are gone,
	# and from 3 m the body is the same picture. The map was baked for a tangent frame this mesh does not have: the
	# importer's generated tangents are degenerate over large patches of the face (nmdebug in the K5 shot). Shading comes
	# from the geometry, the albedo and the roughness alone.
	m.set_shader_parameter("normal_tex", s.normal_texture)
	m.set_shader_parameter("use_normal_tex", false)
	m.set_shader_parameter("normal_scale", s.normal_scale)
	return m


static func _channel(c: int) -> Vector4:
	match c:
		BaseMaterial3D.TEXTURE_CHANNEL_RED: return Vector4(1, 0, 0, 0)
		BaseMaterial3D.TEXTURE_CHANNEL_GREEN: return Vector4(0, 1, 0, 0)
		BaseMaterial3D.TEXTURE_CHANNEL_BLUE: return Vector4(0, 0, 1, 0)
		BaseMaterial3D.TEXTURE_CHANNEL_ALPHA: return Vector4(0, 0, 0, 1)
	return Vector4(0.299, 0.587, 0.114, 0)
