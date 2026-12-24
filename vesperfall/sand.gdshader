shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cloud : repeat_enable,filter_linear_mipmap;
uniform float cut = 1.;
varying vec3 point;
void vertex(){point=VERTEX;}
void fragment(){
 vec2 uv=vec2(point.x+point.z*.8, point.y);
 float grain=texture(cloud,uv*2.9).r;
 float ash=texture(cloud,uv*1.6+vec2(.12,-.38)*TIME).r;
 if (ash < cut) discard;
 float rim=pow(1.-abs(dot(normalize(NORMAL),VIEW)),2.);
 ALBEDO=mix(vec3(.35,.105,.012),vec3(.97,.56,.11),grain*1.24);
 EMISSION=vec3(1.,.44,.051)*(.16+rim+step(ash,cut+.04)+.46*grain);
 ROUGHNESS=.88;
}
