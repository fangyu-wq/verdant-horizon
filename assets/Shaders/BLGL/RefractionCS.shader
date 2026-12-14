// One periodic field. Red carries focused irradiance. GB are signed ripple slopes.
shader_type compute;
workgroup_size(8,8,1);
uniform writeonly image2D field_map : format_rgba8;
uniform float clock_s = 0.0;
float rand_cell(vec2 p) {
    vec2 i=mod(p,vec2(8.0));
    return fract(sin(dot(i,vec2(12.91,78.21)))*4375.25);
}
void compute() {
    ivec2 id=ivec2(GLOBAL_INVOCATION_ID.xy);
    vec2 uv=(vec2(id)+vec2(.5))/vec2(DISPATCH_SIZE.xy);
    float t=clock_s;
    vec2 v=uv*6.283185;
    vec2 q=v*3.0+vec2(sin(v.y*3.0+t),cos(v.x*3.0-.86*t))*.34;
    float a=sin(q.y*2.0+t*.69)+sin(q.x+cos(q.y+.74*t))+.6*sin(q.x+q.y-t*.5);
    float b=cos(q.x*2.0-t*.73)+cos(q.y-sin(q.x+t))+.36*cos(q.x-q.y+t*.71);
    float line=exp(-abs(a+b*.54)*7.6)+exp(-abs(b-a*.41)*6.2);
    vec2 grid=uv*8.0;
    vec2 deriv=vec2(0.0);
    for(int y=-1;y<=1;y++){
        for(int x=-1;x<=1;x++){
            vec2 k=floor(grid)+vec2(float(x),float(y));
            float seed=rand_cell(k);
            vec2 center=k+vec2(seed,rand_cell(k+vec2(1.0)));
            vec2 d=grid-center;
            float age=fract(seed+t*1.46);
            float r=length(d);
            float delta=r-age*.76;
            deriv+=d/(r+.01)*cos(delta*68.0)*exp(-66.0*delta*delta)*age*(1.0-age);
        }
    }
    imageStore(field_map,id,vec4(clamp(line*.79,0.0,1.0),clamp(vec2(.5)+deriv,vec2(0.0),vec2(1.0)),1.0));
}
