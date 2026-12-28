// Inferno's painted hide: a plain textured surface with a soft rim. Where a limb bends so far that the bone-blended normal faces away
// from the viewer, the skin's own normal takes over. With `backlit` up, the black fur of his left side does so as soon as the two lean
// apart, and loses its gloss as it turns edge-on: a lamp behind him cannot flare on it.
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
uniform float backlit = 0.0;       // 1 = lamps stand behind his left side
varying float left_side;

void vertex() {
	left_side = smoothstep(-0.05, 0.10, VERTEX.x);
}

void fragment() {
	ALBEDO = albedo.rgb * COLOR.rgb * texture(albedo_tex, UV).rgb;
	METALLIC = metallic;
	ROUGHNESS = roughness;
	SPECULAR = specular;
	RIM = rim;
	RIM_TINT = rim_tint;
	vec3 n = normalize(NORMAL);
	float facing = dot(n, VIEW);
	vec3 skin = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	skin = dot(skin, VIEW) < 0.0 ? -skin : skin;
	float tone = max(ALBEDO.r, max(ALBEDO.g, ALBEDO.b));
	float fur = (1.0 - smoothstep(0.28, 0.40, OUTPUT_IS_SRGB ? tone : pow(tone, 1.0 / 2.2))) * backlit * left_side;
	float bent = max(smoothstep(0.05, 0.2, dot(skin, VIEW) - facing), 1.0 - smoothstep(0.0, 0.05, facing)) * fur;
	n = normalize(mix(n, skin, facing < 0.0 ? 1.0 : bent));
	SPECULAR *= mix(1.0, smoothstep(0.15, 0.55, dot(n, VIEW)), fur);
	NORMAL = n;
	// the root lifts his near-black hide much more than his pale glove
	EMISSION = pow(ALBEDO, vec3(0.55)) * vec3(1.0, 0.84, 0.66) * fill * (0.35 + 0.65 * max(dot(n, VIEW), 0.0));
}
