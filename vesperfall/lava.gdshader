shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pat:repeat_enable,filter_linear_mipmap;
uniform float phase=0.;
uniform float pool=0.;
varying vec3 local;
void vertex(){
 local=VERTEX;
 if(pool>.5){
    VERTEX.y+=.012*sin(length(local.xz)*22.-phase*9.)+.008*cos(local.x*24.+local.z*8.+phase*5.);
 }else{
    VERTEX.xz*=1.+.085*sin(local.y*14.-phase*33.+local.z*16.);
 }
}
void fragment(){
 vec2 p=pool>.5 ? local.xz : vec2(local.x+.67*local.z,local.y-phase*2.1);
 vec2 uv=p*.23;
 vec2 flow=vec2(texture(pat,uv*.51+vec2(phase*.073,0.)).r, texture(pat,uv*.75+vec2(0.,-phase*.056)).r);
 float lumps=texture(pat,uv+flow*.23).r;
 float grain=texture(pat,p*1.27+flow*.1).r;
 float a=abs(.5-lumps+.2*(grain-.5));
 float shell=smoothstep(.08,.24,a+pool*.043);
 float crack=1.-smoothstep(0.,.07,a);
 vec3 lava=mix(vec3(.85,.029,.003),vec3(1.5,.51,.018),crack);
 vec3 rock=vec3(.063,.019,.013)*(.22+grain);
 ALBEDO=mix(lava,rock,shell);
 EMISSION=lava*(1.-shell)*(.77+1.36*grain);
 ROUGHNESS=.41+grain*.36;
 METALLIC=.22;
}
