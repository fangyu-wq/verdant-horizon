shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D leaf_map : source_color,filter_linear_mipmap;
void fragment() {
    vec4 plant=texture(leaf_map,UV);
    ALPHA=plant.a;
    ALPHA_SCISSOR_THRESHOLD=.37;
    ALBEDO=plant.rgb*COLOR.rgb;
    ROUGHNESS=.75;
    NORMAL=normalize(NORMAL+vec3(UV.x-.5,.56,UV.y-.5));
    AO=.72;
    SPECULAR=.26;
    BACKLIGHT=ALBEDO*vec3(.91,.73,.46);
}
