shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pat : repeat_enable, filter_linear_mipmap;
uniform float flash=0.0;
varying vec3 p;
void vertex(){
 p=VERTEX;
}
void fragment(){
 vec3 n=abs(normalize(cross(dFdx(p),dFdy(p))));
 vec2 u= n.z>n.x && n.z>n.y?p.xy:(n.x>n.y?p.zy:p.xz);
 float grit=texture(pat,u*1.8).r;
 float scratches=texture(pat,u*vec2(0.85,7.0)).r;
 vec3 col=COLOR.rgb;
 float v=COLOR.a;
 float weave=texture(pat,u*vec2(6.6,11.0)).r;
 float detail=(grit-.5)*.48+(scratches-.5)*.23+(weave-.5)*.19;
 float wear=detail*(v<.18?.29:.67);
 float ridges=.5+.5*sin(u.y*232.+weave*1.5+sin(u.x*21.)*4.);
 if(v>.16&&v<.36){wear+=.069*ridges;}
 vec3 dx=dFdx(p);
 vec3 dy=dFdy(p);
 vec3 perpX=cross(dFdy(VERTEX),NORMAL);
 vec3 perpY=cross(NORMAL,dFdx(VERTEX));
 float det=dot(dFdx(VERTEX),perpX);
 float bump=v<.18?.00021:.00069;
 vec3 b=(dFdx(wear)*perpX+dFdy(wear)*perpY)*sign(det)*bump;
 NORMAL=normalize(NORMAL-b/max(.000002,abs(det)));
 if (v>.14&&v<.16) {BACKLIGHT=col*vec3(.53,.27,.17); SSS_STRENGTH=.07;}
 ALBEDO=col*(0.97+wear);
 METALLIC=v<0.55?0.02:(v<0.95?v*.85:0.08);
 ROUGHNESS=clamp(0.76-v*0.43+wear*0.34,.27,.88);
 float rim=pow(1.0-abs(dot(NORMAL,VIEW)),3.0);
 EMISSION=col*(v>0.95?2.9:0.025)+vec3(0.05,0.07,0.10)*rim*v+flash*vec3(1.,.64,.38);
}
