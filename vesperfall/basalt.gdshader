shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pat : repeat_enable, filter_linear_mipmap;
uniform float flash=0.;
varying vec3 local;
void vertex(){local=VERTEX;}

// Rock detail follows the moving part, independent of world coordinates.
float rock(vec3 p, vec3 w){
 return dot(vec3(texture(pat,p.yz).r,texture(pat,p.zx).r,texture(pat,p.xy).r),w);
}
void fragment(){
 vec3 w=abs(normalize(cross(dFdx(local),dFdy(local))));
 w*=w; w*=w;
 w/=max(.0001,w.x+w.y+w.z);
 vec3 uv=local+vec3(.474,.17,.48);
 float a=rock(uv*.52,w);
 float b=rock(uv*1.83,w);
 float c=rock(uv*6.0,w);
 float grit=rock(uv*16.,w);
 float rim=pow(clamp(1.-abs(dot(normalize(NORMAL),VIEW)),0.,1.),2.7);
 float s=COLOR.a;
 vec3 dye=COLOR.rgb;
 float scale=1.+.91*(b-.5)+.72*(c-.5)+.46*(grit-.5);
 float fracture=abs(a+.093*(b-.5)+.041*(c-.5)-.46);
 float veins=(1.-smoothstep(.0,.016,fracture))*smoothstep(.53,.72,b);
 float dust=(1.-smoothstep(.0,.064,fracture))*smoothstep(.46,.63,b);
 float pits=smoothstep(.66,.81,.6*c+.4*grit);
 float relief=.0012*b+.00075*c+.00048*grit-.00075*pits-.00061*veins;
 float hot=smoothstep(.948,.972,s);
 float rockiness=smoothstep(.46,.54,s)*(1.-smoothstep(.755,.80,s))*(1.-hot);
 vec3 fire=vec3(1.,.105,.003)*(1.45*veins+.12*dust);
 vec3 glow=fire*rockiness;
 glow+=dye*(s>.992?3.8:(s>.975?2.7:1.34))*hot*(.72+.43*c);
 glow+=vec3(.055,.011,.006)*rim;
 dye*=max(.2,scale-.56*pits);
 dye+=vec3(.21,.116,.081)*smoothstep(.72,.91,c*.55+grit*.45)*rockiness;
 relief*=.38+.61*rockiness;
 vec3 dx=dFdx(VERTEX);
 vec3 dy=dFdy(VERTEX);
 vec3 h=cross(dy,NORMAL);
 vec3 k=cross(NORMAL,dx);
 float det=dot(h,dx);
 vec3 gradient=sign(det)*(dFdx(relief)*h+dFdy(relief)*k);
 NORMAL=normalize(NORMAL-gradient/max(abs(det),.0000001));
 ALBEDO=dye;
 ROUGHNESS=clamp(.54-.25*s+.25*(b-.5)+.19*(c-.5)+pits*.26,.21,.88);
 METALLIC=smoothstep(.28,.81,s)*.66*(1.-hot);
 EMISSION=glow+flash*vec3(1.,.61,.38);
}
