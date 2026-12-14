shader_type spatial;
render_mode shading_model_unlit, cull_disabled;
varying float glow;
void vertex() {
    float phase=INSTANCE_CUSTOM.x;
    VERTEX+=vec3(6.3*sin(TIME*.29+phase),9.0*cos(TIME*.3+phase),2.57*cos(TIME*.29+phase));
    glow=.82+.58*cos(TIME+phase+INSTANCE_CUSTOM.y);
}
void fragment() {
    ALBEDO=vec3(.17,.71,.91);
    EMISSION=vec3(.21,1.42,2.0)*glow;
}
