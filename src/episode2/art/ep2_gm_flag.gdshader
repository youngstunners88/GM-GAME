// The GM logo flag on the Day-88 Shipment (founder 2026-12-06 F10: "the red flag should rather be the GM logo flag").
// A cloth: the free edge waves more than the hoist; the founder's GM logo sits on a dark-green field and reads the right way
// round from both sides (the back face mirrors its UV), so it is legible from the ridge through the Sharps scope.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D logo : source_color, filter_linear_mipmap;
uniform vec3 field : source_color = vec3(0.05, 0.20, 0.09);
uniform vec3 hem : source_color = vec3(0.62, 0.47, 0.17);
uniform float aspect = 1.5;        // width / height of the cloth
uniform float logo_frac = 0.92;    // the logo's diameter as a fraction of the cloth's height
uniform float wave = 0.07;         // metres of flutter at the free edge
uniform float phase = 0.0;

void vertex() {
	float k = UV.x;                // 0 at the pole, 1 at the free edge
	VERTEX.x += sin(TIME * 4.2 + UV.x * 7.0 + phase) * wave * k + sin(TIME * 2.3 + UV.y * 3.0 + phase) * wave * 0.35 * k;
}

void fragment() {
	vec2 uv = UV;
	if (!FRONT_FACING) {
		uv.x = 1.0 - uv.x;         // the back reads the right way round too
	}
	vec2 p = vec2(uv.x * aspect, uv.y);
	vec2 luv = (p - vec2(aspect * 0.5, 0.5)) / logo_frac + 0.5;
	vec3 c = field;
	float edge = min(min(uv.x, 1.0 - uv.x) * aspect, min(uv.y, 1.0 - uv.y));
	c = mix(hem, c, step(0.035, edge));
	if (luv.x >= 0.0 && luv.x <= 1.0 && luv.y >= 0.0 && luv.y <= 1.0) {
		vec4 l = texture(logo, luv);
		c = mix(c, l.rgb, l.a);
	}
	ALBEDO = c;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
