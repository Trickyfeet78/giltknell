shader_type spatial;
render_mode blend_add,depth_draw_never,cull_disabled,unshaded;
uniform sampler2D cloud:repeat_enable,filter_linear;
uniform vec3 heat:source_color;
void vertex(){
 MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
 vec2 p=UV-vec2(.5,.73);
 vec2 uv=UV*vec2(.58,.48)+vec2(.0,TIME*.86);
 float n=texture(cloud,uv).r*.7+texture(cloud,uv*1.8+TIME*.11).r*.3;
 float y=max(0.,-p.y);
 p.x+=.42*y*(n-.5)+.03*sin(TIME*6.+p.y*13.);
 float rad=length(p*vec2(2.68+y*4.,p.y>0.?4.3:1.59));
 float field=1.-rad+(n-.5)*1.05;
 vec3 fire=mix(heat,vec3(1.,.76,.28),smoothstep(.38,.93,field));
 ALBEDO=fire*(.8+n)*2.;
 ALPHA=smoothstep(.09,.9,field)*.86;
}
