shader_type spatial;
render_mode cull_disabled,depth_prepass_alpha;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform float phase = 0.;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
 float n=texture(grain,local.xy*2.+local.z*.7+vec2(phase*.14,-phase*.63)).r;
 float edge=pow(1.-abs(dot(normalize(NORMAL),VIEW)),2.);
 float lines=smoothstep(.77,1.,sin(local.y*122.+phase*18.));
 float fade=smoothstep(0.,.16,phase)*(1.-smoothstep(.61,1.,phase));
 if(n>fade+.27)discard;
 ALBEDO=COLOR.rgb*.26+vec3(.008,.085,.054);
 EMISSION=mix(vec3(.015,.83,.34),vec3(.58,1.,.37),edge)*(.18+edge*1.55+.23*lines+n*.38);
 ALPHA=(.45+.48*edge)*fade;
 ROUGHNESS=.35;
}
