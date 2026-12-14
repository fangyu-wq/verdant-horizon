shader_type spatial;
render_mode shading_model_pbr;
uniform vec3 coat=vec3(.41,.36,.29);
uniform float metal=.34;
uniform float rough=.45;
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap;
void fragment() {
    vec3 scale=texture(deposits,UV+vec2(.17,.26)).rgb;
    vec2 projected=vec2(VERTEX.x*.023+VERTEX.z*.048,VERTEX.y*.047);
    float stains=texture(deposits,projected).r;
    vec3 albedo=coat*COLOR.rgb*(.704+.35*scale.b+.17*scale.g);
    ALBEDO=mix(albedo*.69,albedo*1.19,stains);
    METALLIC=metal;
    ROUGHNESS=rough*(.79+.33*stains+.17*scale.g);
    AO=.84+.16*scale.b;
}
