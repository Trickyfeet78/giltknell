shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pat : repeat_enable, filter_linear_mipmap;
uniform float flash=0.0;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 vec3 plane=abs(normalize(cross(dFdx(local),dFdy(local))));
 vec2 p=plane.z>plane.x && plane.z>plane.y?local.xy:(plane.x>plane.y?local.zy:local.xz);
 float finish=COLOR.a;
 vec3 base=COLOR.rgb;
 float v=texture(pat,p*1.62).r-.5;
 float small=texture(pat,p*6.6).r-.5;
 float lines=texture(pat,p*vec2(4.,.11)).r-.5;
 float scratches=smoothstep(.29,.38,texture(pat,vec2(p.x+p.y*.53,p.y)*vec2(4.7,.08)).r-.5);
 float twill=sin(1110.*(p.x+p.y)+v*4.)*cos(1005.*(p.x-p.y));
 float rim=pow(1.-abs(dot(normalize(NORMAL),VIEW)),2.4);
 float relief=small*.00015+v*.00019;
 float rough=.54;
 float metallic=.03;
 float wax=0.;
 vec3 glow=vec3(0.);
 if(finish>.95){
    glow=base*(finish>.993?3.15:1.35);
    rough=.28;
 }else if(finish>.48){
    float silver=smoothstep(.69,.78,finish);
    metallic=.39+.39*silver;
    base*=1.+v*.32+small*.16+lines*.15;
    base+=vec3(.072,.053,.091)*scratches;
    rough=.385-.088*silver+.14*v+.13*small;
    relief+=.00014*lines-.00012*scratches;
    glow=base*rim*.23;
 }else if(finish>.2){
    float leather=smoothstep(.32,.37,finish);
    base*=1.+.33*v+.26*small+.09*twill;
    rough=.68-.17*leather+.06*v;
    relief+=twill*.000084;
    glow=vec3(.042,.014,.052)*rim;
 }else if(finish>.14 && finish<.16){
    wax=.065;
    base*=1.+small*.068+v*.058;
    relief*=.26;
    rough=.53+.078*v;
    BACKLIGHT=vec3(.14,.047,.04);
 }else{
    base*=1.+lines*.48+v*.14;
    rough=.62+.19*lines;
    relief=lines*.00018;
    glow=base*.15*rim;
 }
 vec3 dx=dFdx(VERTEX);
 vec3 dy=dFdy(VERTEX);
 vec3 a=cross(dy,NORMAL);
 vec3 b=cross(NORMAL,dx);
 float det=dot(a,dx);
 vec3 grad=sign(det)*(dFdx(relief)*a+dFdy(relief)*b);
 NORMAL=normalize(NORMAL-grad/max(abs(det),.0000001));
 ALBEDO=base;
 METALLIC=metallic;
 ROUGHNESS=rough;
 SSS_STRENGTH=wax;
 EMISSION=glow+flash*vec3(1.,.67,.52);
}
