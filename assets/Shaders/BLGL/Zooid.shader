shader_type spatial;
render_mode shading_model_unlit, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform sampler2D refraction : filter_linear, repeat_enable;
uniform vec3 sun_path=vec3(0.);
uniform vec4 lamp=vec4(0.);
uniform vec4 cone=vec4(0.,0.,1.,0.);
uniform vec4 echo=vec4(0.);
varying vec4 mote;
varying float gleam;
void vertex() {
    float i=floor((UV.x+.2)*.5);
    float seed=fract(INSTANCE_CUSTOM.y+.382*i);
    float phase=INSTANCE_CUSTOM.x+i*2.4;
    float t=TIME*.3141593+phase;
    float bubble=step(.902,seed);
    vec3 p=vec3(17.*sin(t)+2.2*cos(t*3.),18.4*cos(t+seed*5.),15.8*cos(t)-3.24*sin(t*2.));
    p.y=mix(p.y,54.*(fract(TIME*.2+seed+phase)-.5),bubble);
    vec3 pos=(MODEL_MATRIX*vec4(p,1.)).xyz;
    float dist=length(CAMERA_POSITION_WORLD-pos);
    float blur=1.-smoothstep(.23,2.35,dist);
    float light=.49+1.52*pow(.5+.5*cos(t*5.+seed*5.4),3.);
    light*=smoothstep(.27,1.24,dist)*(1.-smoothstep(12.,31.,dist));
    light*=smoothstep(.38,1.71,-pos.y)*smoothstep(.1,.95,-CAMERA_POSITION_WORLD.y);
    light*=mix(1.,1.-smoothstep(19.,27.,abs(p.y)),bubble);
    vec3 offset=pos-echo.xyz;
    float range_m=length(offset);
    float age=echo.w-range_m/10.4-seed*.19;
    gleam=smoothstep(.0,.14,age)*(1.-smoothstep(.16,.82,age))*(1.-smoothstep(9.,17.,range_m));
    gleam*=smoothstep(.17,1.31,range_m)*(1.-bubble);
    float diam=1.09+seed*seed*1.28+.54*bubble+blur*1.48+gleam*1.32;
    // Remove random site squash from the reflection, but retain the authored diameter.
    vec3 disp=(INV_VIEW_MATRIX*vec4(VERTEX.xy*diam*INSTANCE_CUSTOM.w,0.,0.)).xyz;
    disp+=gleam*(offset*.37/max(.1,range_m)+vec3(.12,.18,-.13));
    vec3 x=(MODEL_MATRIX*vec4(1.,0.,0.,0.)).xyz;
    vec3 y=(MODEL_MATRIX*vec4(0.,1.,0.,0.)).xyz;
    vec3 z=(MODEL_MATRIX*vec4(0.,0.,1.,0.)).xyz;
    mote=vec4(VERTEX.xy*2.,light*(1.-.66*blur),bubble);
    VERTEX=p+vec3(dot(x,disp),dot(y,disp),dot(z,disp))/max(vec3(1e-6),vec3(dot(x,x),dot(y,y),dot(z,z)));
}
void fragment() {
    vec2 p=mote.xy;
    float r=length(p);
    float rim=exp(-190.*(r-.74)*(r-.74))*(.49+.37*p.y);
    vec2 h=p-vec2(-.26,.48);
    float glint=1.71*exp(-38.*dot(h,h));
    float dust=exp(-7.*r*r)+.12*exp(-3.*r*r);
    // The warm glints travel in the same refracted columns as the light on the reef.
    vec2 sun=VERTEX.xz-VERTEX.y*sun_path.xy;
    float bars=texture(refraction,sun.yx*vec2(.116,.083)).a;
    float curtain=texture(refraction,vec2(sun.x-.34*sun.y,sun.y+.34*sun.x)*vec2(.067,.018)).a;
    float sky=texture(refraction,sun*.042).a*(.067+.54*bars)+curtain*curtain*(.27+2.73*bars);
    sky*=sun_path.z*(1.-smoothstep(31.,40.,VERTEX.z)*(1.-smoothstep(9.,15.,abs(VERTEX.x+26.))));
    vec3 d=VERTEX-lamp.xyz;
    float t=dot(d,cone.xyz);
    float radius=.117+max(0.,t)*cone.w;
    float sweep=smoothstep(.0,.34,t)*(1.-smoothstep(.28*radius,radius,length(d-t*cone.xyz)));
    sweep*=1.-smoothstep(.15,.71,t/max(.01,lamp.w));
    vec3 light=vec3(.32,.52,.63)+sky*vec3(1.43,1.32,.96)+sweep*vec3(.96,4.87,6.13);
    light+=vec3(.31,4.63,5.72)*gleam;
    float flux=mote.z*mix(dust,rim+glint,mote.w)*(1.-smoothstep(.85,1.,r));
    ALBEDO=(light+vec3(.31,.37,.42)*mote.w)*sqrt(flux);
    ALPHA=clamp(sqrt(flux),0.,1.);
}
