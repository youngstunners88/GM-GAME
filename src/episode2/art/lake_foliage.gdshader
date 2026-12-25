shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color=vec4(.82,.94,.78,1);
uniform float bend_height=12.0;
uniform float sway=.10;
// F9 (2026-12-09, "the trees half appear"): an alpha-tested card loses its leaves with distance - each smaller mip averages the
// leaf alpha with the gaps until it falls under the scissor and whole cards vanish. mip_alpha_keep > 0 scales alpha back up by the
// mip level the card is drawn at, so a far crown keeps its mass. 0 (the default) leaves every existing material exactly as it was.
uniform float mip_alpha_keep=0.0;
// light through the leaves from behind, and the leaf's own colour kept in a low warm sun (0 = lit by the scene alone)
uniform float through=.12;
uniform float keep_green=0.0;
varying vec4 instance_tone;
void vertex(){
 vec3 root=(MODEL_MATRIX*vec4(0,0,0,1)).xyz;
 float h=clamp(VERTEX.y/bend_height,0.0,1.0);
 float phase=root.x*.23+root.z*.13;
 VERTEX.x+=sin(TIME*.8+phase)*sway*h*h;
 VERTEX.z+=cos(TIME*.67+phase)*sway*.65*h*h;
 instance_tone=COLOR;
}
void fragment(){
 vec4 c=texture(albedo_tex,UV);
 ALBEDO=c.rgb*tint.rgb*instance_tone.rgb;
 float a=c.a;
 if(mip_alpha_keep>0.0){
  vec2 px=UV*vec2(textureSize(albedo_tex,0));
  float mip=max(0.0,.5*log2(max(dot(dFdx(px),dFdx(px)),dot(dFdy(px),dFdy(px)))));
  a*=1.0+mip*mip_alpha_keep;
 }
 ALPHA=a;ALPHA_SCISSOR_THRESHOLD=.30;
 ROUGHNESS=.92;
 BACKLIGHT=c.rgb*through;
 if(keep_green>0.0){
  EMISSION=ALBEDO*keep_green;
  SPECULAR=.08;
  if(!FRONT_FACING)NORMAL=-NORMAL;
 }
}
