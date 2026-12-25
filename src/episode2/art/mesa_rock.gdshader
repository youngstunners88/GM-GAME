shader_type spatial;
render_mode fog_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 air_color = vec3(0.86, 0.70, 0.50);
uniform float air_density = 0.0022;
uniform float clarity = 1.0;
varying vec3 wpos;
varying vec3 wnrm;
float h1(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(h1(i),h1(i+vec2(1,0)),f.x),mix(h1(i+vec2(0,1)),h1(i+vec2(1,1)),f.x),f.y);}
void vertex(){
 wpos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 wnrm=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz);
}
void fragment(){
 vec3 n=normalize(wnrm);
 vec3 w=pow(abs(n),vec3(4.0));w/=w.x+w.y+w.z;
 vec3 q=wpos*.012;
 vec3 tex=texture(rock_tex,q.zy).rgb*w.x+texture(rock_tex,q.xz).rgb*w.y+texture(rock_tex,q.xy).rgb*w.z;
 float along=wpos.x+wpos.z;
 float face=smoothstep(.12,.5,1.0-n.y);
 float bed=vn(vec2(along*.003,wpos.y*.17+vn(wpos.xz*.008)*1.2));
 float crack=smoothstep(.30,.62,vn(vec2(along*.045,wpos.y*.012)));
 vec3 cliff=mix(vec3(.50,.33,.23),vec3(.78,.57,.40),smoothstep(.28,.72,bed))*mix(.58,1.0,crack);
 vec3 top=vec3(.80,.66,.46)*(.8+.35*vn(wpos.xz*.05));
 vec3 col=mix(top,cliff,face)*mix(vec3(1.0),tex*1.7,.55);
 float a=1.0-exp(-length(VERTEX)*air_density);
 a=min(a,mix(1.0,.40,clarity));
 ALBEDO=col*(1.0-a);
 EMISSION=air_color*a;
 ROUGHNESS=.95;
 SPECULAR=.1;
}
