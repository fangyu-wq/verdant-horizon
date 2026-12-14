shader_type spatial;
render_mode shading_model_pbr;
uniform vec3 hue=vec3(.052,1.86,6.861);
uniform float glow=1.0;
void fragment() {
    float pulse=.94+.06*cos(TIME*5.53);
    ALBEDO=clamp(hue*.13,.009,.451);
    ROUGHNESS=.16;
    METALLIC=.35;
    EMISSION=hue*glow*pulse*COLOR.rgb;
}
