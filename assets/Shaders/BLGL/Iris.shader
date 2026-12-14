shader_type light_function;
uniform sampler2D dapple : filter_linear,repeat_enable;
uniform float cloud_cover = .31;
uniform float clock_s = 0.0;
void light_function(){
    vec3 ray=WORLD_POSITION;
    float dy=max(LIGHT_DIRECTION.y,.075);
    vec2 volume=vec2(ray.x+ray.y*.61,ray.z-ray.y*.43);
    vec2 projected=ray.xz+(43.0-ray.y)*LIGHT_DIRECTION.xz/dy;
    vec2 p=projected-vec2(39.0,29.0);
    vec2 v=normalize(p+vec2(.001));
    float radius=length(p);
    float sector=abs(sin(atan(v.y,v.x)*12.0+radius*.012));
    float truss=1.0-smoothstep(.044,.13,sector);
    float seam=1.0-smoothstep(.31,.76,abs(sin(radius*.163))*8.0);
    float breach=smoothstep(-.91,-.5,dot(v,normalize(vec2(.71,.71))));
    float pattern=max(truss,seam)*breach*(1.0-smoothstep(68.0,94.0,radius));
    float cover=texture(dapple,volume*.006+vec2(clock_s*.0034,.39)).r;
    float aperture=smoothstep(.48,.79,cover);
    LIGHT_FUNCTION=vec3((1.0-pattern*.71)*(1.0-aperture*cloud_cover));
}
