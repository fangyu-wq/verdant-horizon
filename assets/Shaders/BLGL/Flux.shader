// Fused silica and the induction furnace, emissive even in shadow.
shader_type spatial;
render_mode shading_model_pbr;
uniform vec3 filament = vec3(1.0,.16,.025);
uniform sampler2D veil : repeat_enable,filter_linear_mipmap;
uniform float gain = 3.0;
void fragment() {
    vec2 coord=UV*vec2(.31,.103);
    vec4 oxide=texture(veil,coord+vec2(.0,TIME*.1));
    float h=texture(veil,coord*vec2(3.14,1.16)+oxide.rb*.17+vec2(.01,TIME*.25)).g;
    float skin=texture(veil,coord*vec2(4.17,5.43)+oxide.gr*.084+vec2(-.1,.4)*TIME).r;
    float current=smoothstep(.22,.81,.77*h+oxide.r*.31+skin*.21);
    float flare=pow(current,4.0);
    float seam=exp(-abs(.47-current)*23.);
    vec3 spectrum=filament*(.12+current+.22*seam)+vec3(.56,.28,.053)*flare;
    ALBEDO=filament*.21;
    ROUGHNESS=.43-.28*current;
    METALLIC=.38-.21*current;
    EMISSION=spectrum*gain;
}
