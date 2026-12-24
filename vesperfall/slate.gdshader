shader_type spatial;
uniform sampler2D pat:repeat_enable,filter_linear_mipmap;
uniform vec3 tone:source_color;
uniform vec3 heat:source_color;
uniform float seed;
varying vec3 pos;
void vertex(){pos=VERTEX;}
float tile(vec2 p){
 float id=floor(p.y);
 p.x+=.5*mod(id,2.);
 vec2 line=abs(fract(p)-.5);
 float crack=max(line.x,line.y);
 return smoothstep(.487,.5,crack);
}
void fragment(){
 vec2 p=pos.xz;
 float x=texture(pat,p*.14).r;
 float y=texture(pat,p*vec2(1.55,3.)).r;
 float z=texture(pat,p*.5).r;
 float mortar=tile(p*vec2(.64,1.28)+y*.015);
 float value=(x*.36+y*.23+z*.15)-mortar*.45;
 vec3 base=tone*(value+.21)*.7+vec3(.025,.022,.02);
 ALBEDO=base*(1.-mortar*.8);
 NORMAL=normalize(NORMAL+vec3(.028*(z-.5),.024*(y-.5),.0)+vec3(dFdx(value),dFdy(value),0.)*.23);
 METALLIC=.36;
 ROUGHNESS=clamp(.32+z*.39-x*.18+mortar,.12,.88);
 float pool=smoothstep(.35,.7,x)*smoothstep(.29,.7,z);
 EMISSION=heat*(.027+pool*.18)*pow(max(0.,1.-abs(p.x)*.2),3.)*(.85+y);
}
