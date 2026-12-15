// Salt streaks run down the whole casting, across the seams in the baked UVs.
shader_type spatial;
render_mode shading_model_pbr, cull_back;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float backlight=0.;
varying vec3 stock;
void vertex() {
    stock=VERTEX;
}
void fragment() {
    vec2 st=UV*1.63+vec2(.18,.32);
    vec3 orm=texture(wear,st).rgb;
    vec2 runoff=vec2(stock.x+.71*stock.z,.131*stock.y);
    vec3 film=texture(wear,runoff).rgb;
    float pits=smoothstep(.088,.307,orm.b+.29*film.b);
    float salt=smoothstep(.38,.69,film.g+.19*orm.g+.41*film.b);
    vec3 pigment=texture(paint,st).rgb*COLOR.rgb;
    vec3 oxide=mix(vec3(.31,.126,.046),vec3(.025,.131,.135),salt);
    vec3 casing=mix(pigment*(1.43-.62*salt),oxide,pits);
    vec3 lamp=vec3(2.77,1.118,.277)*COLOR.rgb*(1.-.67*salt)*(1.-.76*pits)*film.r;
    ALBEDO=mix(casing,pigment*.33,backlight);
    NORMAL_MAP=mix(vec3(.5,.5,1.),texture(relief,st).rgb,.81-.59*backlight);
    ROUGHNESS=mix(.21+.42*orm.g+.12*salt,.14+.19*salt,backlight);
    METALLIC=mix(.093+.54*pits,.19,backlight);
    AO=orm.r;
    EMISSION=mix(casing*vec3(.24,.087,.029),lamp,backlight);
}
