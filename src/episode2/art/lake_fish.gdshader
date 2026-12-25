shader_type spatial;
render_mode cull_disabled;
// A living fish from one rigid mesh: a wave runs from head to tail (`swim`, `beat`), and the spine bows over the top of a leap (`bow`).
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float half_length = 1.45;
uniform float swim = 0.22;
uniform float beat = 0.0;
uniform float bow = 0.0;

void vertex() {
	float k = clamp((half_length - VERTEX.z) / (2.0 * half_length), 0.0, 1.0);
	float reach = 0.12 + 0.88 * k * k;
	float side = swim * half_length * reach * sin(beat - k * 3.4);
	float slope = swim * half_length * reach * cos(beat - k * 3.4) * 3.4 / (2.0 * half_length);
	VERTEX.x += side;
	VERTEX.y -= bow * VERTEX.z * VERTEX.z / half_length;
	NORMAL = normalize(NORMAL + vec3(0.0, 0.0, -slope * NORMAL.x) + vec3(0.0, 0.0, 2.0 * bow * VERTEX.z / half_length * NORMAL.y));
}

void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb * 1.12;
	ROUGHNESS = 0.24;
	SPECULAR = 0.65;
	METALLIC = 0.05;
}
