class_name Ep2StableKit
extends RefCounted
## The pieces of Dude's yard (tools/ep2_blender/build_stable_kit.py): saddle, bridle, brush, bales, manger, barn and BuilDeFi shelter.
const KIT := "res://src/episode2/extras/town/stable_kit.glb"
const STRAW := "res://src/episode2/extras/town/stable_straw.jpg"
const LOGO := "res://src/episode2/extras/town/sign_BUILDEFI.png"
## A bale's length, height and depth; its origin is the middle of its underside, its length along x.
const BALE := Vector3(0.72, 0.32, 0.38)

static var _mesh: Dictionary = {}


static func ready() -> bool:
	return ResourceLoader.exists(KIT)


static func piece(name: String) -> MeshInstance3D:
	if _mesh.is_empty():
		var root: Node = (load(KIT) as PackedScene).instantiate()
		var mats: Dictionary = _materials()
		for node in root.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (node as MeshInstance3D).mesh
			for i in mesh.get_surface_count():
				var key: String = str(mesh.surface_get_material(i).resource_name)
				if mats.has(key): mesh.surface_set_material(i, mats[key])
			_mesh[str(node.name)] = mesh
		root.free()
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = _part(name)
	return mi


## The saddle's cinch is its one rope surface. "SaddleLoose" is the saddle without it, "Cinch" the cinch alone: it is only whole round a horse.
const CINCH := "Rope"


static func _part(name: String) -> Mesh:
	if not _mesh.has(name) and name in ["SaddleLoose", "Cinch"]:
		var whole: Mesh = _mesh["Saddle"]
		var out := ArrayMesh.new()
		for i in whole.get_surface_count():
			var mat: Material = whole.surface_get_material(i)
			if (mat.resource_name == CINCH) != (name == "Cinch"): continue
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, whole.surface_get_arrays(i))
			out.surface_set_material(out.get_surface_count() - 1, mat)
		_mesh[name] = out
	return _mesh.get(name)


static func _materials() -> Dictionary:
	var planks: StandardMaterial3D = Ep2GoldTown._tex_mat("tex_siding.jpg", Color(0.66, 0.49, 0.35), 0.45, Ep2GoldTown.PLANK_TEX)
	planks.cull_mode = BaseMaterial3D.CULL_DISABLED
	var trim: StandardMaterial3D = Ep2GoldTown._tex_mat("", Color(0.62, 0.45, 0.32), 0.9, Ep2GoldTown.TIMBER_TEX)
	var roof: StandardMaterial3D = Ep2GoldTown._tex_mat("tex_roof.jpg", Color(0.80, 0.76, 0.71), 0.35)
	roof.metallic = 0.3
	roof.cull_mode = BaseMaterial3D.CULL_DISABLED
	var logo := StandardMaterial3D.new()
	logo.albedo_texture = load(LOGO)
	logo.roughness = 0.75
	logo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	logo.emission_enabled = true
	logo.emission_texture = load(LOGO)
	logo.emission_energy_multiplier = 0.35
	var straw := StandardMaterial3D.new()
	straw.albedo_texture = load(STRAW)
	straw.albedo_color = Color(1.0, 0.94, 0.80)
	straw.roughness = 1.0
	straw.cull_mode = BaseMaterial3D.CULL_DISABLED      # single stalks are seen from both sides
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.72, 0.34)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.62, 0.22)
	glow.emission_energy_multiplier = 1.6
	return {"Planks": planks, "Trim": trim, "Roof": roof, "Logo": logo, "Straw": straw, "Glow": glow}
