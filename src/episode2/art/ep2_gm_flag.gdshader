// The GM logo flag on the Day-88 Shipment: a cloth on its staff. Ripples run from the staff out to the fly, it sinks against the staff when
// the wind drops, and `grabs` tears it: a frayed fly, slits, claw holes. The logo reads the right way round from both sides.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D logo : source_color, filter_linear_mipmap;
uniform vec3 field : source_color = vec3(0.05, 0.20, 0.09);
uniform vec3 hem : source_color = vec3(0.62, 0.47, 0.17);
uniform vec2 size = vec2(1.8, 1.2);   // metres, staff to fly and top to bottom
uniform float logo_frac = 0.92;       // the logo's diameter as a fraction of the cloth's height
uniform float strength = 1.0;         // 0 still air .. 1 a fresh breeze
uniform float wave = 0.085;           // metres of ripple at the fly in a fresh breeze
uniform float phase = 0.0;
uniform float grabs = 0.0;            // times a bear has had hold of the Shipment

varying vec2 cloth;

float hash(float n) { return fract(sin(n * 12.9898) * 437.585); }
float noise(float x) { float i = floor(x); float f = fract(x); return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f)); }

float ripple(vec2 c, float t, float sink) {
	float k = c.x * (1.4 - 0.4 * c.x);
	float run = sin(c.x * 7.5 - t * 5.2 + c.y * 1.1 + phase) + 0.35 * sin(c.x * 13.0 - t * 8.1 - c.y * 2.3 + phase);
	return run * wave * k * mix(0.25, 1.0, strength) + sin(c.x * 15.0 + c.y * 1.5) * 0.10 * sink * k;
}

void vertex() {
	cloth = UV;
	float sag = mix(1.30, 0.13, smoothstep(0.0, 0.75, strength));   // rad the fly hangs below the wind's line
	float sink = sin(sag);
	float s = UV.x * size.x;
	VERTEX = vec3(ripple(UV, TIME, sink), -UV.y * size.y - s * sink * (1.0 - 0.45 * UV.y), s * cos(sag));
	float e = 0.02;
	float slope = (ripple(UV + vec2(e, 0.0), TIME, sink) - ripple(UV - vec2(e, 0.0), TIME, sink)) / (2.0 * e * size.x);
	NORMAL = normalize(vec3(1.0, 0.0, -slope));
}

void fragment() {
	vec2 at = cloth;                                   // x from the staff to the fly, y down
	float worn = clamp(grabs / 10.0, 0.0, 1.0);
	// the fly frays back
	float fly = 1.0 - worn * (0.015 + 0.075 * noise(at.y * 11.0 + 3.0) + 0.045 * noise(at.y * 47.0));
	if (grabs > 0.5 && at.x > fly) { discard; }
	// one more slit in from the fly for each grab
	float thread = 0.0;
	for (int i = 0; i < 8; i++) {
		float n = float(i);
		if (grabs < n + 0.5) { break; }
		float row = fract(0.17 + n * 0.381) * 0.86 + 0.07;
		float deep = 0.07 + 0.09 * hash(n + 2.0) + 0.06 * worn;
		float k = (at.x - (fly - deep)) / deep;
		float off = abs(at.y - row - 0.018 * sin(at.x * 37.0 + n * 2.0));
		float gap = 0.020 * k * (0.6 + 0.8 * worn);
		if (k > 0.0 && off < gap) { discard; }
		thread = max(thread, step(-0.15, k) * (1.0 - smoothstep(gap, gap + 0.012, off)));
	}
	// claw holes near the corners, clear of the logo
	for (int i = 0; i < 4; i++) {
		if (grabs < 4.5 + float(i) * 1.5) { break; }
		vec2 mid = vec2(i % 2 == 0 ? 0.87 : 0.10, i < 2 ? 0.82 : 0.20) + vec2(0.0, 0.03 * float(i % 2));
		vec2 d = (at - mid) * vec2(size.x, size.y * 0.55);
		float r = length(d) + 0.012 * noise(atan(d.y, d.x) * 3.0 + float(i) * 7.0);
		if (r < 0.055) { discard; }
		thread = max(thread, 1.0 - smoothstep(0.055, 0.075, r));
	}
	vec2 uv = at;
	if (!FRONT_FACING) {
		uv.x = 1.0 - uv.x;
	}
	float aspect = size.x / size.y;
	vec2 luv = (vec2(uv.x * aspect, uv.y) - vec2(aspect * 0.5, 0.5)) / logo_frac + 0.5;
	vec3 c = field;
	float edge = min(min(uv.x, 1.0 - uv.x) * aspect, min(uv.y, 1.0 - uv.y));
	c = mix(hem, c, step(0.035, edge));
	if (luv.x >= 0.0 && luv.x <= 1.0 && luv.y >= 0.0 && luv.y <= 1.0) {
		vec4 l = texture(logo, luv);
		c = mix(c, l.rgb, l.a);
	}
	// four thin claw lines raked across the lower fly, then river mud working up from the hem
	vec2 rake = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * ((at - vec2(0.80, 0.70)) * size);
	float lines = abs(fract(rake.y / 0.075 + 0.5) - 0.5) * 0.075;
	float raked = step(abs(rake.y), 0.15) * smoothstep(0.30, 0.16, abs(rake.x)) * (1.0 - smoothstep(0.004, 0.011, lines));
	c = mix(c, vec3(0.42, 0.44, 0.30), raked * smoothstep(1.5, 4.0, grabs) * 0.75);
	c = mix(c, vec3(0.52, 0.46, 0.30), thread * 0.6);
	float mud = smoothstep(1.0 - 0.5 * worn, 1.05, at.y + 0.16 * noise(at.x * 9.0)) * worn;
	c = mix(c, vec3(0.17, 0.12, 0.07), mud * 0.65);
	ALBEDO = c;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
