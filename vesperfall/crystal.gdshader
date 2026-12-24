shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D cloud : repeat_enable,filter_linear_mipmap;
varying vec3 point;
void vertex(){point=VERTEX;}
void fragment(){
 vec3 face=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
 if(dot(face,VIEW)<0.)face=-face;
 NORMAL=face;
 float edge=pow(1.-abs(dot(VIEW,face)),2.);
 vec2 pos=vec2(point.x+point.z*.37,point.y);
 float grain=texture(cloud,pos*vec2(2.,.74)).r;
 float streak=texture(cloud,pos*vec2(5.6,.2)).r;
 float fault=smoothstep(.485,.499,grain)*(1.-smoothstep(.50,.515,grain));
 float veil=clamp(edge+.27*streak+fault*.39,0.,1.);
 ALBEDO=mix(vec3(.012,.21,.49),vec3(.68,.99,1.),veil);
 ROUGHNESS=.095+.135*grain;
 METALLIC=.16;
 EMISSION=vec3(.18,.72,1.)*(veil*.43+.065);
 ALPHA=.56+.42*veil;
}
