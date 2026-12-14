shader_type spatial;
render_mode shading_model_toon, outline, cull_back;
uniform vec3 amber = vec3(1.0,.538,.045);
uniform float intensity = 1.0;
uniform float seconds = 0.0;
void fragment(){
    ALBEDO=amber*.311;
    ROUGHNESS=.261;
    METALLIC=.55;
    TOON_RAMP=smoothstep(.13,.16,dot(NORMAL,normalize(vec3(.5,.79,-.56))));
    EMISSION=amber*(.198+.386*pow(abs(NORMAL.y),1.29)+
        .178*smoothstep(.51,.81,cos(7.15*NORMAL.x+seconds*4.01)))*intensity;
}
