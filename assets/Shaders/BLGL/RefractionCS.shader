// One periodic field. R: caustic folds, GB: rain slopes, A: wave apertures.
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
    vec2 q=v+.077*vec2(sin(3.*v.y+t)+cos(4.*v.x+v.y-.81*t),cos(4.*v.x-.86*t)+sin(v.x+5.*v.y+t));
    q+=.026*vec2(sin(9.*q.y-4.*q.x+t*.64),cos(11.*q.x+q.y-t*.78));
    // Principal stretches of a refracted patch: light gathers along either fold.
    float a=.67*cos(6.*q.x+q.y+.82*t);
    float b=.62*sin(q.x-5.*q.y-.77*t);
    float c=.46*cos(4.*(q.x+q.y)+.67*t);
    float d=.34*sin(7.*q.y-5.*q.x-.56*t);
    float area=(.79+a+c+.57*d)*(.76+b+c+d)-(c-.75*d)*(c-.75*d);
    float line=.9/(1.+abs(area)*19.);
    float swell=.44*sin(3.*q.x+q.y-.37*t)+.35*cos(2.*q.y-q.x+.28*t);
    float shafts=smoothstep(-.11,.62,swell+.19*sin(7.*q.y+q.x+t*.33));
    shafts*=.43+.57*smoothstep(-.18,.46,a+b+c+d);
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
    imageStore(field_map,id,vec4(line,clamp(vec2(.5)+deriv,vec2(0.0),vec2(1.0)),shafts));
}
