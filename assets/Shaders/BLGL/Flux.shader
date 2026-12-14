// Fused silica and the induction furnace, emissive even in shadow.
shader_type spatial;
render_mode shading_model_pbr;
uniform vec3 filament = vec3(1.0,.16,.025);
uniform sampler2D veil : repeat_enable,filter_linear_mipmap;
uniform float gain = 3.0;
void fragment() {
    vec2 coord=UV*vec2(.31,.103);
    vec4 oxide=texture(veil,coord+vec2(.0,TIME*.094));
    float h=texture(veil,coord*vec2(3.14,1.16)+oxide.rb*.17+vec2(.01,TIME*.26)).g;
    float current=smoothstep(.18,.72,h+oxide.r*.33);
    float flare=pow(current,4.0);
    vec3 spectrum=filament*(.32+current)+vec3(.82,.36,.056)*flare;
    ALBEDO=filament*.21;
    ROUGHNESS=.16;
    METALLIC=.18;
    EMISSION=spectrum*gain;
}
