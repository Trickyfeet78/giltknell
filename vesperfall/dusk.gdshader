shader_type sky;
uniform vec3 flame: source_color = vec3(1.,.4,.1);
uniform vec3 zenith: source_color= vec3(.14,.18,.26);
uniform float seed=0.;
uniform sampler2D mist:repeat_enable,filter_linear_mipmap;
float field(vec2 p){
 return texture(mist,p).r*.67+texture(mist,p*2.17).r*.24+texture(mist,p*5.3).r*.09;
}
void sky(){
 vec3 d=EYEDIR;
 vec2 p=vec2(atan(d.x,-d.z),asin(d.y));
 vec2 a=p-vec2(sin(seed*8.)*.21,.158+cos(seed)*.035);
 float r=length(a);
 float q=atan(a.y,a.x);
 float rays=field(vec2(q*2.,r*.68));
 vec3 light=mix(flame,vec3(1.,.82,.62),.28);
 float t=field(p*vec2(.63,1.5)+seed);
 float s=field(p*vec2(1.,5.)+t*.5+seed);
 vec3 col=mix(zenith*1.9,flame*.85,clamp(.91-p.y*2.65,0.,1.));
 col+=light*(.044/(r+.015)+.23);
 col=mix(col,zenith*(.35+t*1.65),smoothstep(.38,.68,t+.32*s-.12)*.92);
 float radius=.111+.017*sin(seed*3.);
 float edge=abs(r-radius);
 col+=light*pow(radius/(r+.02),2.)*(rays+.38)*smoothstep(radius-.01,radius,r);
 col=mix(zenith*.065+flame*.014,col,smoothstep(radius-.002,radius+.003,r));
 col+=light*(.004/(edge+.0006))*(.46+rays*1.6);
 col+=light*smoothstep(.65,.83,s)*.26;
 col=mix(col,zenith*2.+flame*.3,.59*smoothstep(.08,-.085,p.y));
 COLOR=col;
}
