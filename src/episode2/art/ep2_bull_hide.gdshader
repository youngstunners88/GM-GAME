// Inferno's painted hide: a plain textured surface with a soft rim. Where a limb bends so far that its skin folds and the bone-blended
// normal ends up facing away from the viewer, the normal is turned back to the visible side: a lamp behind him cannot flare on it.
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float metallic = 0.0;
uniform float roughness = 0.78;
uniform float specular = 0.5;
uniform float rim = 0.12;
uniform float rim_tint = 0.2;
uniform float fill = 0.0;          // warm light from the viewer's side

void fragment() {
	ALBEDO = albedo.rgb * COLOR.rgb * texture(albedo_tex, UV).rgb;
	METALLIC = metallic;
	ROUGHNESS = roughness;
	SPECULAR = specular;
	RIM = rim;
	RIM_TINT = rim_tint;
	vec3 n = normalize(NORMAL);
	float facing = dot(n, VIEW);
	if (facing < 0.0) {
		vec3 flat_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		n = dot(flat_n, VIEW) < 0.0 ? -flat_n : flat_n;
	}
	NORMAL = n;
	// the root lifts his near-black hide much more than his pale glove
	EMISSION = pow(ALBEDO, vec3(0.55)) * vec3(1.0, 0.84, 0.66) * fill * (0.35 + 0.65 * max(dot(n, VIEW), 0.0));
}
