shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
void vertex() {
    float phase=INSTANCE_CUSTOM.x;
    float t=TIME*1.14+phase;
    VERTEX.x+=sin(t*8.0-VERTEX.z*5.2)*.24*max(.0,.29-VERTEX.z);
    VERTEX+=vec3(cos(t*.18)*4.1,.38*cos(t*.76),8.3*sin(t*.18));
}
void fragment() {
    ALBEDO=COLOR.rgb;
    ROUGHNESS=.23;
    METALLIC=.66;
    EMISSION=COLOR.rgb*vec3(.27,.63,.73);
}
