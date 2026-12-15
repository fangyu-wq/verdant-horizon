// Tideforge WearThrough, in the baked UVs so the chips travel with each hinge.
shader_type spatial;
render_mode shading_model_clearcoat, cull_back;
uniform sampler2D glaze : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D finish : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 slip=vec3(1.);
uniform float brass=0.;
void fragment() {
    vec2 st=UV*mix(3.32,5.2,brass)+vec2(.113,.271);
    vec3 base=texture(glaze,st).rgb;
    vec3 orm=texture(finish,st).rgb;
    vec3 detail=texture(relief,st).rgb;
    float chip=smoothstep(.068,.38,orm.b)*(1.-brass);
    float grit=texture(finish,st*vec2(3.47,19.53)).g;
    // Bare edges share a warm undercoat even where the two paint colours meet.
    float shade=max(COLOR.r,max(COLOR.g,COLOR.b));
    vec3 shell=mix(base*slip*COLOR.rgb,base*vec3(.93,.62,.34)*shade,chip);
    float tarnish=smoothstep(.51,.83,orm.g+.23*(grit-.5));
    vec3 gold=mix(base,vec3(1.,.565,.178),.56+.25*orm.b-.34*tarnish)*COLOR.rgb;
    ALBEDO=mix(shell,gold,brass);
    NORMAL_MAP=mix(vec3(.5,.5,1.),detail,.72);
    ROUGHNESS=clamp(.64*orm.g+.17*grit+.083*chip,.195,.754);
    METALLIC=mix(.035+.73*chip,.37+.46*orm.b,brass);
    CLEARCOAT=mix(.91-.72*chip,.36,brass);
    CLEARCOAT_ROUGHNESS=.087+.129*orm.g+.21*chip;
    SPECULAR=.51;
    AO=orm.r;
}
