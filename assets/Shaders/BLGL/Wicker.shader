shader_type spatial;
render_mode shading_model_pbr;
void fragment() {
    float t=sin(UV.y*12.0+cos(UV.x*27.0))*0.5+0.5;
    ALBEDO=mix(vec3(.044,.076,.019),vec3(.154,.112,.069),t)*COLOR.rgb;
    ROUGHNESS=.853;
}
