shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D forest_floor : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D gravel_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D gravel_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float clip_z = 100000.0;
// J13: the trail's centre x per metre of z from -140 (Ep2LakeLandform.trail_cx_table); south of the mouth the path follows it.
uniform float trail_cx[130];
varying vec3 world_pos;
varying float slope;
void vertex(){world_pos=VERTEX;slope=1.0-abs(NORMAL.y);}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void fragment(){
 if(world_pos.z>clip_z)discard;
 vec2 p=world_pos.xz;
 vec3 floor_col=texture(forest_floor,p*0.24).rgb;
 vec3 stone=texture(gravel_tex,p*0.35).rgb;
 float cx=-8.0-sin(p.y*0.12)*0.25;
 if(p.y<-12.0){
  float f=clamp(p.y+140.0,0.0,128.999);
  int i0=int(floor(f));
  float tc=mix(trail_cx[i0],trail_cx[i0+1],fract(f));
  cx=mix(cx,tc,smoothstep(-12.0,-16.0,p.y));
 }
 float path=(1.0-smoothstep(.8,1.9,abs(p.x-cx)))*(1.0-smoothstep(65.0,70.0,p.y));
 float spur=(1.0-smoothstep(.8,1.7,abs(p.y-13.0)))*smoothstep(-29.0,-27.0,p.x)*(1.0-smoothstep(-12.0,-9.0,p.x));
 path=max(path,spur*.9);
 float wet=1.0-smoothstep(-0.18,0.08,world_pos.y);
 float patches=noise(p*0.13)*0.25;
 vec3 earthy=mix(floor_col*vec3(0.80,0.84,0.70),stone*vec3(0.48,0.39,0.27),clamp(path*0.68+wet*.6+slope*.65+patches,0.0,1.0));
 float moss=smoothstep(.26,.68,noise(p*.075+vec2(19.3,4.7)))*(1.0-path*.75)*(1.0-wet*.65);
 earthy=mix(earthy,earthy*vec3(.48,.67,.37),.78*moss);
 earthy*=mix(.66,.90,noise(p*.041));
 vec3 grass=floor_col*vec3(.46,.92,.30);
 float growth=(1.0-path)*(1.0-wet)*(.80+.20*noise(p*.11+vec2(3.,7.)));
 vec3 ground=mix(earthy,grass,growth);
 float h=world_pos.y;
 float big=noise(p*.045),fine=noise(p*.31);
 float up=smoothstep(4.0,11.0,h+(big-.5)*4.0);
 float crag=up*smoothstep(9.0,20.0,h+(big-.5)*8.0)*smoothstep(.045,.12,slope+(fine-.5)*.07+(big-.5)*.05+smoothstep(18.0,40.0,h)*.05);
 float bed=.5+.5*sin(h*.62+big*7.0+noise(p*.016)*9.0+fine*1.6);
 vec3 rock=mix(vec3(.36,.30,.245),vec3(.62,.54,.43),smoothstep(.25,.75,bed));
 rock*=mix(.36,1.0,smoothstep(.22,.55,noise(vec2((p.x+p.y)*.23,h*.10+big*2.0))))*(.78+.4*fine);
 rock=mix(rock,rock*stone*2.2,.35);
 float scrub=smoothstep(.52,.66,noise(p*.21+7.0))*(1.0-smoothstep(30.0,46.0,h));
 vec3 slope_green=mix(floor_col*vec3(.48,.80,.30),floor_col*vec3(.17,.33,.12),scrub);
 ground=mix(ground,slope_green*(.8+.4*big),up);
 ground=mix(ground,rock,crag);
 ALBEDO=ground*mix(1.0,0.55,wet);
 SPECULAR=0.06;
 ROUGHNESS=mix(0.94,0.65,wet);
 NORMAL_MAP=mix(texture(gravel_normal,p*0.35).rgb,texture(gravel_normal,p*.028).rgb,up);
 NORMAL_MAP_DEPTH=mix(mix(.05,.38,path),.35+.75*crag,up);
}
