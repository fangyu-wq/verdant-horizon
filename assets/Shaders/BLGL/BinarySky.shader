// Mare 7. The two satellites intercept starlight, but never duplicate the sun in the IBL.
shader_type sky;
uniform sampler2D star_lace : filter_linear_mipmap, repeat_enable;
uniform float dusk = 1.0;
uniform float darkness = 0.0;
uniform float storm = 0.0;
uniform float calendar = 0.0;
uniform float lightning = 0.0;
uniform vec3 discharge_axis = vec3(0.,1.,0.);
uniform vec3 moon_axis = vec3(0.085,0.257,1.0);

vec3 satellite(vec3 sky_col, vec3 dir, vec3 axis, vec3 tint, float radius, bool is_probe) {
    float separation = length(dir - axis);
    vec3 haze = tint * exp(-separation * 12.0) * 0.16;
    vec3 col = sky_col + haze;
    if (!is_probe && separation < radius * 1.1) {
        vec3 dx = normalize(cross(vec3(0.0,1.0,0.0),axis));
        vec3 dy = cross(axis,dx);
        vec2 p = vec2(dot(dir,dx),dot(dir,dy))/radius;
        float z = sqrt(max(0.0, 1.0-dot(p,p)));
        vec2 lunar=p/(z+.92)+vec2(.73,.44);
        float terrain=texture(star_lace,lunar*.57).b;
        float speckle=texture(star_lace,lunar*1.62).r;
        terrain=clamp(.4+1.9*(terrain-.6)+.36*(speckle-.45),0.0,1.0);
        float irrad = smoothstep(-0.1,0.82,dot(vec3(p,z),normalize(vec3(-0.84,0.44,0.19))));
        vec3 disc = vec3(.026,.037,.062)+tint*(.031+1.13*irrad)*(.39+1.03*terrain);
        disc += tint * (.14+.47*irrad)*pow(1.0-z,3.0);
        col=mix(col,disc,1.0-smoothstep(.973,1.018,separation/radius));
    }
    return col;
}

// A spherical star lattice. Individual stars stay round instead of inheriting square texture alpha.
float firefly(vec3 d, float frequency, float threshold) {
    vec3 grid=d*frequency;
    vec3 id=floor(grid);
    vec3 h=fract(id*vec3(.12712,.16431,.1378));
    h+=dot(h,h.yzx+19.31);
    h=fract((h.xxy+h.yzz)*h.zyx);
    vec3 delta=fract(grid)-(.17+.66*h);
    float s=fract((h.x+2.0*h.y+h.z)*45.0);
    return smoothstep(threshold,1.0,s)*exp(-dot(delta,delta)*85.0);
}
void sky() {
    vec3 d=normalize(EYEDIR_WORLD);
    vec3 sun=ATMOSPHERE_LIGHT0_DIRECTION;
    float a=max(0.0,dot(d,sun));
    float alt=max(d.y,0.0);
    float haze=exp(-alt*6.5);
    float forward_light=pow(a,12.0);
    vec3 trans=ATMOSPHERE_TRANSMITTANCE_TO_SPACE;
    vec3 physical=ATMOSPHERE_SKY_LUMINANCE;
    vec3 tint=mix(vec3(.25,.48,.79),vec3(1.0,.54,.34),dusk*haze);
    vec3 azimuth=physical*mix(vec3(.74,.92,1.0),vec3(.86,.69,.61),dusk);
    // Separate the cool vault from the low, warm solar aureole.
    vec3 vault=mix(vec3(.97,.94,.91),vec3(.49,.755,1.095),smoothstep(.033,.364,alt));
    vec3 day=(azimuth*.55+tint*(.134+.168*haze))*mix(vec3(1.),vault,dusk);
    day+=dusk*vec3(2.03,.566,.112)*forward_light*(.21+.64*haze);
    day=mix(day,vec3(.016,.042,.104)+azimuth*vec3(.058,.104,.161),storm*.95);
    vec2 map_uv=SKY_COORDS;
    map_uv.x+=calendar*.000014;
    vec4 samples=texture(star_lace,map_uv*vec2(10.2,5.1));
    vec4 far_noise=texture(star_lace,map_uv*vec2(4.71,2.34)+vec2(.102,.27));
    float b=abs(dot(d,normalize(vec3(.47,.83,.347)))+.09*(far_noise.g-.45));
    float belt=exp(-b*14.6);
    float dust=max(0.0,samples.g*.46+far_noise.g*.65-.12);
    vec3 nebula=mix(vec3(.26,.16,.49),vec3(.065,.45,.56),samples.b);
    vec3 stars=firefly(d,356.0,.92)*vec3(1.14,1.72,2.21);
    stars+=firefly(d.zxy,194.0,.94)*vec3(1.3,1.04,.68);
    stars+=pow(samples.a,2.1)*.051*vec3(.82,.87,1.0);
    vec3 night=vec3(.004,.012,.043)+vec3(.044,.116,.15)*haze;
    night+=(stars*(.79+belt*3.76)+nebula*dust*belt*1.06)*trans*smoothstep(.013,.176,alt);
    night+=physical*vec3(.18,.31,.67);
    night=satellite(night,d,normalize(moon_axis),vec3(.78,1.14,1.28),.041,AT_CUBEMAP_PASS);
    night=satellite(night,d,normalize(moon_axis+vec3(-.119,.036,.02)),vec3(1.51,.64,.31),.013,AT_CUBEMAP_PASS);
    vec3 background=mix(day,night,darkness);
    vec2 flow=d.xz/(.22+alt)*vec2(.38,.082);
    float thin=texture(star_lace,flow+vec2(calendar*.00062,0.03)).r;
    float cirrus=smoothstep(.56,.94,thin)*smoothstep(.025,.28,alt);
    vec4 ap=atmosphere_aerial_perspective(17500.0);
    vec3 ice=mix(vec3(.62,.77,.95),vec3(1.3,.69,.36),forward_light*dusk);
    background=mix(background,ice*ap.a+ap.rgb,cirrus*.32*(1.0-darkness*.91)*(1.0-storm*.64));
    if (!AT_CUBEMAP_PASS) {
        background+=ATMOSPHERE_LIGHT0_DISK_LUMINANCE*(1.0-darkness)*pow(1.0-storm,4.0);
        vec3 strike=d-discharge_axis;
        float radial=dot(strike,strike);
        float scatter=.62*exp(-19.*radial)+1.13*exp(-76.*radial);
        background+=lightning*vec3(.59,1.06,2.27)*scatter*(.23+.89*thin+.46*far_noise.g);
    }
    COLOR=background+lightning*vec3(.079,.166,.27)*pow(a,3.0);
}
