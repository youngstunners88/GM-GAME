shader_type spatial;
render_mode cull_disabled;
// A seated woman's body and gown over the edge of a bed: whatever would be inside the mattress lies on top of it or hangs down its side.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float rough = 0.8;
uniform mat4 to_bed = mat4(1.0);       // world -> the mattress box's frame (centre origin, +y up, -x the side she sits on)
uniform mat4 from_bed = mat4(1.0);
uniform vec3 half_size = vec3(0.7, 0.3, 1.0);
uniform float on : hint_range(0.0, 1.0) = 0.0;
const float SKIN = 0.005;

void vertex() {
	vec3 b = (to_bed * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float over = half_size.y - b.y;
	float out_side = b.x + half_size.x;
	if (on > 0.0 && over > 0.0 && out_side > 0.0 && b.y > -half_size.y && abs(b.z) < half_size.z) {
		vec3 c = b;
		if (over < out_side) {
			c.y = half_size.y + SKIN;
		} else {
			c.x = -half_size.x - SKIN;
		}
		b = mix(b, c, on);
		VERTEX = (inverse(MODEL_MATRIX) * from_bed * vec4(b, 1.0)).xyz;
	}
}

void fragment() {
	vec4 t = texture(albedo_tex, UV) * tint;
	ALBEDO = t.rgb;
	ROUGHNESS = rough;
}
