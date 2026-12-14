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
    vec3 shell=base*mix(slip,vec3(1.),chip);
    vec3 gold=mix(base,vec3(.944,.528,.174),.54+.24*orm.b);
    ALBEDO=mix(shell,gold,brass)*COLOR.rgb;
    NORMAL_MAP=mix(vec3(.5,.5,1.),detail,.58);
    ROUGHNESS=clamp(.73*orm.g+.14*grit,.214,.754);
    METALLIC=mix(orm.b,.49+.43*orm.b,brass);
    CLEARCOAT=mix(.91-.72*chip,.36,brass);
    CLEARCOAT_ROUGHNESS=.087+.129*orm.g+.21*chip;
    SPECULAR=.51;
    AO=orm.r;
}
