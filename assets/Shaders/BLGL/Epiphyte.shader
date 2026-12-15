shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D leaf_map : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D folds : filter_linear_mipmap, repeat_disable;
void fragment() {
    // Overgrowth uses entire sprays. The two individual leaf pages to the
    // right have no cut-out silhouette and must not bleed into distant cards.
    vec2 uv=vec2(UV.x*.5,UV.y);
    vec4 plant=texture(leaf_map,uv);
    vec4 rib=texture(folds,uv);
    vec2 footprint=fwidth(UV);
    ALPHA=plant.a*smoothstep(0.,max(.002,footprint.x),1.-UV.x);
    ALPHA_SCISSOR_THRESHOLD=.41-.13*smoothstep(.023,.18,max(footprint.x,footprint.y));
    vec3 leaf=plant.rgb*mix(COLOR.rgb,vec3(1.),.46);
    ALBEDO=leaf*vec3(1.42,1.46,1.73);
    ROUGHNESS=min(rib.a+.05,1.);
    AO=.93;
    SPECULAR=.23;
    BACKLIGHT=leaf*vec3(1.09,.99,.56)*(.24+1.98*rib.b);

    vec3 eye=normalize(CAMERA_POSITION_WORLD-VERTEX);
    vec3 face=NORMAL*(1.+2.*min(sign(dot(NORMAL,eye)),0.));
    vec3 crease=(rib.x-.5)*TANGENT+(rib.y-.5)*BINORMAL;
    vec3 bent=normalize(face+vec3(0.,.82,0.)+1.66*crease);
    NORMAL=normalize(bent+eye*max(0.,.36-dot(bent,eye)));
}
