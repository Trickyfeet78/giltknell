shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment(){
 vec2 delta = UV * 2.0 - 1.0;
 float edge = 1.0 - smoothstep(0.0,1.0,dot(delta,delta));
 ALBEDO = vec3(.004,.003,.009);
 ALPHA = .68 * edge * edge;
}
