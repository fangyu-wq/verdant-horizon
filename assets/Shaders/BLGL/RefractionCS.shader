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
    // A fine focus riding on a wider penumbra. Both terms stay periodic so a
    // beam projected through several tiles never hits a bright seam.
    float line=.69/(1.+area*area*486.)+.29/(1.+abs(area)*5.4);
    float swell=.44*sin(3.*q.x+q.y-.37*t)+.35*cos(2.*q.y-q.x+.28*t);
    float shafts=smoothstep(.04,.54,swell+.19*sin(7.*q.y+q.x+t*.33));
    shafts*=.27+.73*smoothstep(-.18,.46,a+b+c+d);
    vec2 grid=uv*8.0;
    vec2 deriv=vec2(0.0);
    for(int y=-1;y<=1;y++){
        for(int x=-1;x<=1;x++){
            vec2 k=floor(grid)+vec2(float(x),float(y));
            float seed=rand_cell(k);
            vec2 center=k+vec2(seed,rand_cell(k+vec2(1.0)));
            vec2 d=grid-center;
            float age=fract(seed+t*(.93+.86*rand_cell(k+vec2(3.,5.))));
            float r=length(d);
            float delta=r-.72*sqrt(age);
            float rings=cos(delta*62.)+.43*cos(delta*94.+.83);
            deriv+=d/(r+.01)*rings*exp(-57.*delta*delta)*smoothstep(.0,.083,age)*pow(1.-age,1.47)*.63;
        }
    }
    imageStore(field_map,id,vec4(line,clamp(vec2(.5)+deriv,vec2(0.0),vec2(1.0)),shafts));
}
