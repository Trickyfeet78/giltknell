shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float phase = 0.;
uniform float power = 1.;
uniform bool opening = true;

void fragment() {
    vec2 q = 2. * UV - 1.;
    float r = length(q);
    if (r > 1.) discard;
    float a = atan(q.y, q.x + .00001);
    float theta = a + phase * 3.7 - log(r+.06) * 2.3;
    float shear = sin(theta*4. + 2.*sin(3.*a - r*6. + phase*5.));
    float edge = r - .68 + .015 * shear + .008 * sin(7.*theta);
    float rim = exp(-abs(edge)*48.);
    float gas = exp(-abs(edge)*8.) * (.63 + .31*shear);
    float wake = pow(max(0.,cos(6.*theta + 1.4*shear)), 6.) * smoothstep(.18,.68,r);
    float runes = smoothstep(.21,.25,cos(a*36.+phase*4.)) * exp(-abs(r-.8)*110.);
    float thin = exp(-abs(r-.85)*156.);
    float aperture = (opening ? .94 : .05) * (1. - smoothstep(.46,.68,r));
    vec3 indigo = vec3(.027,.003,.088);
    vec3 tint = mix(vec3(.28,.014,.86),vec3(.9,.07,1.),.5+.5*sin(theta*3.));
    ALBEDO = indigo + tint*(gas*1.65+wake*.77) + vec3(1.6,.85,2.)*(rim+runes*.75+thin*.46);
    ALPHA = power*(1.-smoothstep(.87,1.,r))*clamp(aperture + 1.8*gas + .72*wake + 1.4*rim + runes + thin,0.,1.);
}
