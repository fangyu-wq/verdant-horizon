shader_type spatial;
render_mode shading_model_pbr;
void fragment() {
    ALBEDO=COLOR.rgb*.41;
    ROUGHNESS=.29;
    METALLIC=.21;
    EMISSION=COLOR.rgb*(1.31+.327*sin(TIME*2.2));
}
