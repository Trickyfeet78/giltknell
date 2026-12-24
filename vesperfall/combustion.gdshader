shader_type spatial;
render_mode blend_add,depth_draw_never,cull_disabled,unshaded;
uniform sampler2D cloud : repeat_enable,filter_linear;
varying float offset;
void vertex(){
 offset=MODEL_MATRIX[3].x*1.927+MODEL_MATRIX[3].y*.37;
 vec2 dims=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
 VERTEX.xy*=dims;
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
 float h=1.-UV.y;
 vec2 uv=vec2(UV.x,UV.y+TIME*1.12)+offset;
 float n=.66*texture(cloud,uv*vec2(.86,.62)).r+.34*texture(cloud,uv*1.8).r;
 float x=UV.x-.5+(n-.5)*h*.55+.028*sin(TIME*11.+h*13.+offset);
 float fuel=1.-length(vec2(x*(2.45+h), (h-.26)*(h<.26?3.95:1.52)))+(n-.5)*1.44;
 float fade=smoothstep(.0,.16,UV.y)*smoothstep(.0,.16,h)*smoothstep(.5,.31,abs(UV.x-.5));
 vec3 flame=mix(vec3(1.,.045,.002),vec3(1.,.43,.025),smoothstep(.16,.67,fuel));
 flame=mix(flame,vec3(1.,.86,.47),smoothstep(.69,1.09,fuel));
 ALBEDO=flame*2.8;
 ALPHA=smoothstep(.07,.83,fuel)*fade;
}
