// Claw marks on the Shipment's two hauled sides, drawn over its own material: each entry of `marks` is one grab, four gouges side by side.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

const int MOST = 12;
uniform vec4 marks[12];               // x: side of the crate (+-1), y: along it (m), z: height (m), w: tilt (rad)
uniform int count = 0;
uniform mat4 to_crate = mat4(1.0);    // this mesh's frame -> the crate's, metres

varying vec3 at;
varying vec3 face;

float hash(float n) { return fract(sin(n * 12.9898) * 437.585); }
float noise(float x) { float i = floor(x); float f = fract(x); return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f)); }

void vertex() {
	at = (to_crate * vec4(VERTEX, 1.0)).xyz;
	face = mat3(to_crate) * NORMAL;
	VERTEX += NORMAL * 0.0015;
}

void fragment() {
	float side = sign(at.x);
	float on_side = smoothstep(0.25, 0.5, normalize(face).x * side);
	float groove = 0.0;
	float splinter = 0.0;
	for (int i = 0; i < min(count, MOST); i++) {
		vec4 m = marks[i];
		if (m.x * side < 0.0) { continue; }
		vec2 p = vec2(at.z - m.y, at.y - m.z);
		p = vec2(p.x * cos(m.w) + p.y * sin(m.w), p.y * cos(m.w) - p.x * sin(m.w));
		if (abs(p.x) > 0.2 || abs(p.y) > 0.34) { continue; }
		for (int c = 0; c < 4; c++) {
			float n = float(i * 4 + c);
			float reach = 0.20 + 0.10 * hash(n + 1.0) - (c == 0 || c == 3 ? 0.04 : 0.0);
			float along = (p.y + 0.03 * hash(n + 9.0)) / reach;
			if (abs(along) > 1.0) { continue; }
			float line = (float(c) - 1.5) * 0.068 + 0.022 * along * along + 0.006 * (noise(p.y * 60.0 + n) - 0.5);
			float wide = 0.0140 * sqrt(1.0 - along * along) * (0.7 + 0.5 * noise(p.y * 90.0 + n * 3.0));
			float d = abs(p.x - line);
			groove = max(groove, 1.0 - smoothstep(wide * 0.35, wide * 0.6, d));
			splinter = max(splinter, 1.0 - smoothstep(wide * 0.8, wide * 1.35, d));
		}
	}
	ALBEDO = mix(vec3(0.86, 0.66, 0.42), vec3(0.09, 0.05, 0.03), groove);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	ALPHA = max(groove, splinter * 0.85) * on_side;
}
