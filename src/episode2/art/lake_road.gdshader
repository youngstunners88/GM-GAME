shader_type spatial;
render_mode blend_mix, depth_draw_never;
uniform sampler2D sand_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D gravel_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D forest_tex : source_color, repeat_enable, filter_linear_mipmap;
// Fractions of the road's length (UV.y): the dust gives way to a dirt track through the grass. 2.0 = never (the town's return road).
uniform float green_from = 2.0;
uniform float green_to = 3.0;
// F9 (2026-12-09): a wagon road across open desert must read against the desert it is cut into. Defaults = every other road as it was.
uniform vec3 dust_tint = vec3(.80,.59,.36);
uniform float rut_dark = .06;
uniform float tint_ramp = 0.0;   // fraction of the length over which dust_tint eases in from the trail's own dust (0 = from the start)
varying vec3 survey_position;
void vertex() {
	survey_position=VERTEX;
}
void fragment() {
	vec2 p=survey_position.xz;
	vec3 sand=texture(sand_tex,p*.09).rgb;
	vec3 gravel=texture(gravel_tex,p*.42).rgb;
	float grain=texture(gravel_tex,p*.19).r;
	float shoulder=min(UV.x,1.-UV.x);
	float worn=smoothstep(.015+grain*.045,.10+grain*.045,shoulder);
	float ends=smoothstep(0.,.008,UV.y)*smoothstep(0.,.008,1.-UV.y);
	float ruts=exp(-pow((UV.x-.35)*32.,2.))+exp(-pow((UV.x-.65)*32.,2.));
	vec3 tint=mix(vec3(.80,.59,.36),dust_tint,tint_ramp>0.?smoothstep(0.,tint_ramp,UV.y):1.);
	vec3 dust=mix(sand,gravel*.6+vec3(.2),.18)*tint;
	vec3 track=mix(texture(forest_tex,p*.20).rgb*vec3(.72,.74,.50),gravel*vec3(.50,.44,.34),.45+.25*(1.-shoulder*2.));
	ALBEDO=mix(dust,track,smoothstep(green_from,green_to,UV.y))*(1.-ruts*mix(.06,rut_dark,tint_ramp>0.?smoothstep(0.,tint_ramp,UV.y):1.));
	ROUGHNESS=.98;
	SPECULAR=mix(.5,.06,smoothstep(green_from,green_to,UV.y));
	ALPHA=worn*ends;
}
