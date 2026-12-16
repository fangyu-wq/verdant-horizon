shader_type spatial;
render_mode shading_model_pbr, blend_mix, depth_draw_never, cull_disabled;

uniform sampler2D spume : filter_linear_mipmap, repeat_enable;
uniform sampler2D veil : filter_linear_mipmap, repeat_enable;
uniform float inflow = 0.0;
uniform float radiance = 1.0;
varying vec3 plume;

void vertex() {
    float height=max(1.,80.*COLOR.r);
    float drop=max(.0,.32*COLOR.b-VERTEX.y);
    float life=sqrt(drop/height);
    float t=sqrt(drop*(2./9.81));
    float gust=COLOR.g*31.42+UV.x*4.23;
    plume=vec3(t,life,height+VERTEX.y);
    if(COLOR.b>.93) {
        vec3 right=(INV_VIEW_MATRIX*vec4(1.,0.,0.,0.)).xyz;
        vec3 up=(INV_VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;
        float a=6.2831853*COLOR.r;
        float roll=fract(COLOR.g*27.15);
        float s=fract(inflow*(.431+.18*roll)+COLOR.g*9.);
        float rise=sin(s*3.141593);
        float extent=(.927+.483*roll)*(1.75+2.43*s);
        vec2 p=UV-.5;
        VERTEX.xz+=vec2(sin(a),cos(a))*s*(2.47+1.867*roll)+s*vec2(1.,-.175);
        VERTEX.y+=rise*(.815+1.44*roll)+.431*s-.55;
        VERTEX+=(p.x*right+p.y*up)*extent;
        plume=vec3(s,rise,roll);
    } else if(COLOR.b>.836) {
        float a=6.2831853*COLOR.r;
        float s=fract(inflow*(.511+.18*fract(COLOR.g*33.))+COLOR.g*7.);
        float k=fract(COLOR.g*17.);
        VERTEX.xz+=vec2(sin(a),cos(a))*s*(2.91+1.993*k);
        VERTEX.y+=s*(1.-s)*(5.+11.49*k)-.49;
        plume.z=sin(s*3.141593);
    } else {
        float e=(t-inflow)*7.32;
        VERTEX.xz+=life*life*vec2(.384*sin(e+gust),.316*cos(e*1.74-gust));
        VERTEX.y+=.026*sin(4.*gust+e);
    }
}

void fragment() {
    float seed=COLOR.g;
    float side=abs(UV.x*2.-1.);
    float v=plume.x-inflow;
    float x=UV.x+seed*4.;
    vec2 uv=vec2(x,v);
    vec3 lace=texture(spume,uv*vec2(.664,.394)).rgb;
    vec3 swell=texture(veil,uv*vec2(.27,.17)+vec2(.04*lace.g,.013*lace.r)).rgb;
    float scatter=clamp(.41*lace.b+.894*swell.r-.041,.0,1.);
    float strand=texture(veil,uv*vec2(.621,.41)+.027*swell.rb).g;
    float striae=smoothstep(.083,.58,strand*.552+scatter*.69);
    float seam=texture(spume,uv*vec2(2.17,.36)+.056*swell.rg).b;
    float tears=smoothstep(.19,.67,plume.y)*smoothstep(.39,.79,side+.46*(.5-strand));
    float spurs=smoothstep(.23,.68,seam+.23*scatter);
    float fizzy=smoothstep(.039,.872,plume.y)*.713+scatter*.29;
    float rim=pow(1.-clamp(abs(dot(NORMAL,VIEW)),.0,1.),3.);
    float edge=1.-smoothstep(.59+.26*scatter,1.,side);
    float wave=clamp(fizzy*.495+scatter*.587+rim*.32,0.,1.);
    ALBEDO=mix(vec3(.037,.286,.344),vec3(.729,.88,.852),wave);
    ROUGHNESS=.145+.34*fizzy;
    SPECULAR=.65;
    NORMAL=normalize(NORMAL+vec3(lace.x-.5,lace.y-.5,swell.r-.43)*.574);
    EMISSION=vec3(.083,.186,.202)*radiance*(.33+wave*(.93+.77*spurs));
    ALPHA=COLOR.b*edge*(.29+.43*striae+.19*rim)*mix(1.,striae,plume.y*.669);
    ALPHA*=mix(1.,spurs,tears);
    vec2 p=UV*2.-1.;
    float circular=max(0.,1.-dot(p,p));
    if(COLOR.b>.93) {
        float a=seed*53.617+plume.x*2.778;
        vec2 billow=vec2(p.x*cos(a)+p.y*sin(a),p.y*cos(a)-p.x*sin(a))*.166+seed*7.;
        vec3 gas=texture(veil,billow).rgb;
        float steam=smoothstep(.03,.71,gas.r+.41*gas.g-.17*lace.b);
        float back=pow(max(0.,-dot(VIEW,MAIN_LIGHT_DIRECTION)),4.);
        ALBEDO=mix(vec3(.22,.37,.46),vec3(.62,.77,.81),steam);
        EMISSION=(vec3(.096,.163,.18)+MAIN_LIGHT_COLOR*back*.38)*radiance;
        NORMAL=normalize(VIEW+vec3(p.x*.63,.73+.29*p.y,p.y*.41));
        ROUGHNESS=.926;
        ALPHA=.546*(.21+.884*steam)*plume.y*circular*circular;
    } else if(COLOR.b>.836) {
        ALBEDO=vec3(.751,.936,.899);
        EMISSION=vec3(.152,.294,.28)*radiance;
        SPECULAR=.81;
        ALPHA=.847*plume.z*circular;
    }
}
