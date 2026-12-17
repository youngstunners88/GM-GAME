shader_type spatial;
uniform sampler2D sand : source_color, repeat_enable;
uniform sampler2D forest : source_color, repeat_enable;
uniform mat4 lake_inverse;
// L5 (FIX THE SHIT 6): the lake test runs in the TRAIL's own frame, never world space. K8 lends the trail's visuals to the lake room,
// where world space is the lake's frame; lake_inverse applied to that put the lake hundreds of metres off and sand over its grass.
uniform mat4 node_to_trail=mat4(1.0);
varying vec3 trail_p;
uniform bool lake_visible=false;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;trail_p=(node_to_trail*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec3 p=(lake_inverse*vec4(trail_p,1.)).xyz;
 if(lake_visible && p.x>=-130. && p.x<=170. && p.z>=-100. && p.z<=210.)discard;
 // Greener sooner and wider (founder 2026-11-01): the last third of the ride is grassland, not a green stripe on sand.
 float blend=smoothstep(.22,.72,UV.y)*(1.-smoothstep(.72,1.,abs(UV.x*2.-1.)));
 vec3 dry=texture(sand,trail_p.xz*.12).rgb*vec3(.74,.61,.43);
 vec3 green=texture(forest,trail_p.xz*.20).rgb*vec3(.62,.86,.45);
 ALBEDO=mix(dry,green,blend);ROUGHNESS=.98;
 SPECULAR=mix(.5,.06,blend);
}
