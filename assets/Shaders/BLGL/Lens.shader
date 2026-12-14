shader_type light_function;
uniform sampler2D refraction : filter_linear, repeat_enable;
void light_function() {
    vec2 uv=vec2(WORLD_POSITION.x+WORLD_POSITION.y*.73,WORLD_POSITION.z-WORLD_POSITION.y*.64)*.064;
    float a=texture(refraction,uv).r;
    float b=texture(refraction,uv.yx*1.72).r;
    LIGHT_FUNCTION=vec3(.48+2.84*a+1.14*b);
}
