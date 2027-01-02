class_name Ep2HorseCoat
extends RefCounted

const COATS: Dictionary = {
	"brown": {"tint": Color(1.0, 1.0, 1.0), "gain": 1.0, "keep_hue": true},
	"white": {"tint": Color(0.97, 0.96, 0.93), "gain": 2.7, "keep_hue": false},
	"black": {"tint": Color(0.62, 0.62, 0.66), "gain": 0.34, "keep_hue": false},
	"palomino": {"tint": Color(1.0, 0.82, 0.52), "gain": 2.3, "keep_hue": false},
	"raven": {"tint": Color(0.62, 0.62, 0.66), "gain": 0.30, "keep_hue": false, "marked": true},
	"fawn": {"tint": Color(0.95, 0.67, 0.42), "gain": 4.6, "keep_hue": false, "marked": true},
}
## Rich rides the black, Utah the light brown. Only these two are marked: white on the snout, golden hooves.
const PARTNERS := {"rich": "raven", "utah": "fawn"}
const YARD_ORDER: Array = ["brown", "white", "black", "palomino", "black", "white", "brown", "palomino"]

const _SHADER := """
shader_type spatial;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 base_color : source_color = vec4(1.0);
uniform vec4 tint : source_color = vec4(1.0);
uniform float gain = 1.0;
uniform float keep_hue = 1.0;
uniform float rough = 0.85;
void fragment() {
	vec3 src = texture(albedo_tex, UV).rgb * base_color.rgb;
	float lum = dot(src, vec3(0.299, 0.587, 0.114));
	vec3 recoloured = vec3(lum) * tint.rgb * gain;
	ALBEDO = mix(recoloured, src * tint.rgb * gain, keep_hue);
	ROUGHNESS = rough;
}
"""
## The same coat with its marks: `marks` red is white hair, green is gold.
const MARKS := "res://src/episode2/extras/town/horse_marks.png"
const _MARKED_SHADER := """
shader_type spatial;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D marks : filter_linear_mipmap, repeat_enable;
uniform vec4 base_color : source_color = vec4(1.0);
uniform vec4 tint : source_color = vec4(1.0);
uniform float gain = 1.0;
uniform float keep_hue = 1.0;
uniform float rough = 0.85;
uniform vec4 hair : source_color = vec4(0.93, 0.91, 0.87, 1.0);
uniform vec4 gold : source_color = vec4(1.0, 0.74, 0.24, 1.0);
void fragment() {
	vec3 src = texture(albedo_tex, UV).rgb * base_color.rgb;
	vec2 mark = texture(marks, UV).rg;
	float lum = dot(src, vec3(0.299, 0.587, 0.114));
	vec3 coat = mix(vec3(lum) * tint.rgb * gain, src * tint.rgb * gain, keep_hue);
	coat = mix(coat, hair.rgb * clamp(0.62 + lum * 1.6, 0.0, 1.0), mark.r);
	ALBEDO = mix(coat, gold.rgb * clamp(0.55 + lum * 1.3, 0.0, 1.0), mark.g);
	METALLIC = mark.g;
	ROUGHNESS = mix(rough, 0.24, mark.g);
	// a polished edge that runs over the hoof as it turns
	float glint = pow(clamp(dot(NORMAL, normalize(VIEW + vec3(0.25, 0.9, 0.0))), 0.0, 1.0), 18.0);
	EMISSION = gold.rgb * mark.g * (0.05 + 0.75 * glint);
}
"""
static var _shader: Shader = null
static var _marked_shader: Shader = null
## The coat of the horse Lil Blunt rides, for a room built before he enters it. Ep2ArmoryState.horse_coat is the fact; `wear_his` applies it.
static var ridden: String = "brown"
## A mesh that hangs on a horse and is not its coat (saddle, bridle, reins) carries this meta: no colour is laid on it.
const NOT_COAT := "not_coat"
## The horse's own material a coat was made from (kept on the coat material: re-coating and "brown" always start from it).
const SRC_META := "coat_source_material"


static func names() -> Array:
	return COATS.keys()


## Recolour `horse` (any node holding its meshes) to `coat`. Unknown names read as brown. Returns how many surfaces were recoloured.
static func apply(horse: Node, coat: String) -> int:
	if horse == null:
		return 0
	var spec: Dictionary = COATS.get(coat, COATS["brown"])
	if coat == "brown" or not COATS.has(coat):
		# the supplied look is the brown one: a horse coated before goes back to exactly its own materials
		for mi in horse.find_children("*", "MeshInstance3D", true, false):
			var back: MeshInstance3D = mi
			if back.mesh == null or back.has_meta(NOT_COAT):
				continue
			for s in back.mesh.get_surface_count():
				var cur: Material = back.get_surface_override_material(s)
				if cur is ShaderMaterial and cur.has_meta(SRC_META):
					back.set_surface_override_material(s, cur.get_meta(SRC_META) as Material)
		horse.set_meta("coat", "brown")
		return 0
	if _shader == null:
		_shader = Shader.new()
		_shader.code = _SHADER
	var marked: bool = bool(spec.get("marked", false)) and Ep2Extras.has(MARKS)
	if marked and _marked_shader == null:
		_marked_shader = Shader.new()
		_marked_shader.code = _MARKED_SHADER
	var n: int = 0
	for mi in horse.find_children("*", "MeshInstance3D", true, false):
		var mesh_node: MeshInstance3D = mi
		if mesh_node.mesh == null or mesh_node.has_meta(NOT_COAT):
			continue
		for s in mesh_node.mesh.get_surface_count():
			var src: Material = mesh_node.get_active_material(s)
			if src is ShaderMaterial and src.has_meta(SRC_META):
				src = src.get_meta(SRC_META) as Material
			var mat := ShaderMaterial.new()
			mat.shader = _marked_shader if marked else _shader
			if marked:
				mat.set_shader_parameter("marks", load(MARKS))
			mat.set_meta(SRC_META, src)
			var base := Color(1, 1, 1, 1)
			if src is BaseMaterial3D:
				var bm: BaseMaterial3D = src
				base = bm.albedo_color
				if bm.albedo_texture != null:
					mat.set_shader_parameter("albedo_tex", bm.albedo_texture)
				mat.set_shader_parameter("rough", bm.roughness)
			mat.set_shader_parameter("base_color", base)
			mat.set_shader_parameter("tint", spec["tint"])
			mat.set_shader_parameter("gain", float(spec["gain"]))
			mat.set_shader_parameter("keep_hue", 1.0 if bool(spec["keep_hue"]) else 0.0)
			mesh_node.set_surface_override_material(s, mat)
			n += 1
	horse.set_meta("coat", coat)
	return n


## Paint a room's horse as the one he has now, wounds included. Every room calls it on entry: it may have been built before he changed horses.
static func wear_his(horse: Node3D, armory: Ep2ArmoryState) -> void:
	if horse == null or armory == null:
		return
	ridden = armory.horse_coat
	apply(horse, ridden)
	var blood: Ep2HorseWound = horse.get_node_or_null("HorseWound") as Ep2HorseWound
	if blood == null and (armory.horse_wounds > 0 or armory.horse_dressed > 0):
		blood = Ep2HorseWound.of(horse)
	if blood != null:
		blood.wear(armory.horse_wounds, armory.horse_dressed, armory.horse_spots)
	(load("res://src/episode2/actors/ep2_horse_pain.gd") as GDScript).lame(horse, armory.horse_wounds)


## Meshes of `root` that wear the white snout and the golden hooves.
static func marked_meshes(root: Node) -> Array:
	return root.find_children("*", "MeshInstance3D", true, false).filter(func(mi: MeshInstance3D) -> bool:
		if mi.mesh == null:
			return false
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s) as ShaderMaterial
			if mat != null and mat.shader == _marked_shader and _marked_shader != null:
				return true
		return false)


static func coat_of(horse: Node) -> String:
	return str(horse.get_meta("coat", "brown")) if horse != null else "brown"
