// Lightning channels. Narrow hot paths and a wide falloff come from the same branching mesh.
shader_type spatial;
render_mode shading_model_unlit, blend_add, depth_draw_never, fog_disabled;
uniform float intensity=0.0;
void fragment() {
    ALBEDO=vec3(.34,.50,.94)*intensity;
    EMISSION=vec3(5.2,8.3,14.0)*intensity;
    ALPHA=clamp(intensity*2.2,0.0,1.0);
}
