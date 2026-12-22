shader_type spatial;
render_mode fog_disabled, cull_disabled;
// The range beside the auction road: sandstone strata on the faces, paler sand on the gentle slopes, darker rock where it is steep,
// a little scrub at the foot. Its haze is its own and light, so the shapes stay clear at 1.5-2.5 km.
uniform vec3 sand = vec3(0.76, 0.58, 0.40);
uniform vec3 band_a = vec3(0.68, 0.44, 0.29);
uniform vec3 band_b = vec3(0.78, 0.58, 0.41);
uniform vec3 cliff = vec3(0.42, 0.28, 0.21);
uniform vec3 scrub = vec3(0.36, 0.36, 0.22);
uniform vec3 haze = vec3(0.86, 0.78, 0.68);
uniform float haze_max = 0.32;
varying vec3 wpos;
varying vec3 wnrm;

float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float steep = 1.0 - clamp(wnrm.y, 0.0, 1.0);
	float strata = 0.5 + 0.5 * sin(wpos.y * 0.21 + vn(wpos.xz * 0.004) * 6.0);
	vec3 face = mix(band_a, band_b, smoothstep(0.35, 0.65, strata));
	face = mix(face, cliff, smoothstep(0.55, 0.9, steep) * 0.55);
	vec3 col = mix(sand, face, smoothstep(0.18, 0.45, steep));
	col = mix(col, scrub, (1.0 - smoothstep(4.0, 30.0, wpos.y)) * 0.5 * vn(wpos.xz * 0.05));
	col *= 0.85 + 0.3 * vn(wpos.xz * 0.02 + wpos.y * 0.01);
	float dist = length(VERTEX);
	float k = clamp((dist - 900.0) / 2200.0, 0.0, 1.0) * haze_max;
	ALBEDO = mix(col, haze, k);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
