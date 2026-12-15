shader_type light_function;
uniform sampler2D refraction : filter_linear, repeat_enable;
uniform vec2 slope=vec2(.0,.64);
void light_function() {
    vec2 uv=(WORLD_POSITION.xz-WORLD_POSITION.y*slope)*.078;
    vec4 field=texture(refraction,uv);
    float fine=texture(refraction,uv.yx*1.72).r;
    LIGHT_FUNCTION=vec3(.39+3.84*field.r+.98*fine+.54*field.a);
}
