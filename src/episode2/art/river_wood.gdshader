shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;
// Firs and brush of the river wood: a slow wind, and a hard shake round each point where something is moving under them.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(.82,.94,.78,1);
uniform float bend_height = 12.0;
uniform float wind = .10;
uniform float shake = .55;          // metres the top is thrown at full strength
uniform float flutter = .10;        // metres each spray jitters on its own at full strength
uniform float reach = 4.6;          // metres from a stir to the last trunk it moves
uniform bool cutout = true;
uniform float fill = .34;           // sky light in the shade: the wood is seen from its shadow side and has to stay readable
uniform float glow = .55;           // sun coming through the needles
uniform vec4 stirs[8];              // x, z, strength 0..1, phase
uniform int stir_count = 0;
varying vec3 tone;
varying float flash;                // how far a shaken spray shows its pale underside
void vertex(){
 vec3 root=(MODEL_MATRIX*vec4(0,0,0,1)).xyz;
 float h=clamp(VERTEX.y/bend_height,0.0,1.0);
 float phase=root.x*.23+root.z*.13;
 vec3 off=vec3(sin(TIME*.8+phase),0.0,cos(TIME*.67+phase)*.65)*wind*h*h;
 flash=0.0;
 for(int i=0;i<stir_count;i++){
  vec2 d=root.xz-stirs[i].xy;
  float k=stirs[i].z*(1.0-smoothstep(reach*.42,reach,length(d)));
  if(k>0.001){
   float ph=stirs[i].w+phase*7.0;
   vec2 away=normalize(d+vec2(.01,.02));
   float beat=sin(TIME*11.0+ph)*.65+sin(TIME*17.3+ph*1.7)*.35;
   off.xz+=away*(beat+.35)*shake*k*h*(.35+.65*h);
   off+=vec3(sin(TIME*29.0+VERTEX.y*5.0+ph),sin(TIME*24.0+VERTEX.x*4.0+ph)*.7,cos(TIME*27.0+VERTEX.z*5.0+ph))*flutter*k*min(1.0,h*3.0);
   flash=max(flash,k*(.45+.55*sin(TIME*19.0+VERTEX.y*2.6+VERTEX.x*3.1+ph)));
  }
 }
 // The offset is in world axes; the instance's own turn and scale are taken back out of it.
 VERTEX+=(inverse(mat3(MODEL_MATRIX))*off);
 tone=COLOR.rgb;
}
void fragment(){
 vec4 c=texture(albedo_tex,UV);
 ALBEDO=c.rgb*tint.rgb*tone;
 if(cutout) ALBEDO=mix(ALBEDO,ALBEDO*1.9+vec3(.035,.05,.03),max(flash,0.0));
 if(cutout){
  vec2 px=UV*vec2(textureSize(albedo_tex,0));
  float mip=max(0.0,.5*log2(max(dot(dFdx(px),dFdx(px)),dot(dFdy(px),dFdy(px)))));
  ALPHA=c.a*(1.0+mip*.30);
  ALPHA_SCISSOR_THRESHOLD=.30;
  BACKLIGHT=c.rgb*tint.rgb*tone*glow;
 }
 EMISSION=ALBEDO*fill;
 ROUGHNESS=.94;
 SPECULAR=.12;
}
