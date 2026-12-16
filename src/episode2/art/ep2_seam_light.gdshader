// FIX THE SHIT 5 K5 (founder 2026-12-15, image5: "Dude's face is still fucked scarred"): a glTF PBR surface (base colour,
// metallic-roughness, tangent normal map - the same inputs Godot's glTF importer puts on a StandardMaterial3D) whose BACK faces
// are lit as if they faced the viewer.
//
// Why: Tripo meshes are open shells (Dude's head has ~3100 open edges: hair strands, the beard, the lips). They are drawn double-
// sided, and a back face is shaded with its normal reversed - the underside of a strand, the inside of the head seen through a
// seam - so it is lit as if it faced away from the sun: a near-black fleck. In a row down a crease that is a scar. Front faces
// here are shaded exactly as before; a back face keeps its own texture and is lit like the surface it sits in.
// Applied by Ep2SeamLight.apply() (src/episode2/actors/ep2_seam_light.gd).
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_albedo_tex = true;
uniform float metallic = 0.0;
uniform float roughness = 1.0;
uniform sampler2D metallic_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 metallic_channel = vec4(0.0, 0.0, 1.0, 0.0);
uniform sampler2D roughness_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 roughness_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform bool use_metallic_tex = false;
uniform bool use_roughness_tex = false;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float normal_scale = 1.0;
uniform bool use_normal_tex = false;

void fragment() {
	vec4 a = albedo;
	if (use_albedo_tex) {
		a *= texture(albedo_tex, UV);
	}
	ALBEDO = a.rgb;
	METALLIC = metallic * (use_metallic_tex ? dot(texture(metallic_tex, UV), metallic_channel) : 1.0);
	ROUGHNESS = roughness * (use_roughness_tex ? dot(texture(roughness_tex, UV), roughness_channel) : 1.0);
	SPECULAR = 0.5;
	if (FRONT_FACING) {
		if (use_normal_tex) {
			NORMAL_MAP = texture(normal_tex, UV).rgb;
			NORMAL_MAP_DEPTH = normal_scale;
		}
	} else {
		NORMAL = vec3(0.0, 0.0, 1.0);    // view space: toward the camera
	}
}
