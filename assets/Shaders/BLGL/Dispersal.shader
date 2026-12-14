// The seed release is evaluated in metres on thirteen bent trajectories.
// The depth-tested glow and two rotating wings move together, even in the replay.
shader_type spatial;
render_mode shading_model_unlit, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform float elapsed=0.0;
varying vec3 tone;
varying vec3 wing;

vec3 plume(float u,float a,float k,float seed) {
    float curl=a+.83*u+.35*sin(u*2.97+1.32*k);
    float radius=3.1+u*(35.0+u*(78.0+24.0*sin(k*31.17)));
    float y=12.0+sin(u*2.87)*(65.0+12.0*sin(17.0*k))-52.0*u*u;
    float spread=1.7+u*(4.0+7.0*seed);
    vec3 breeze=vec3(sin(seed*33.53+u*5.),sin(seed*72.6+u*5.68),cos(seed*12.1+4.53*u));
    return vec3(radius*cos(curl),y,radius*sin(curl))+breeze*spread;
}

void vertex(){
    float k=floor(COLOR.r*255.+.5);
    float life=COLOR.g;
    float seed=COLOR.b;
    float t=elapsed;
    vec2 p=VERTEX.xy*2.;
    vec3 right=(INV_VIEW_MATRIX*vec4(1.,0.,0.,0.)).xyz;
    vec3 up=(INV_VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;
    float spin=t*(1.03+seed*2.752)+seed*43.1;
    vec3 x=right*cos(spin)+up*sin(spin);
    vec3 y=up*cos(spin)-right*sin(spin);
    float sparkle=.59+.41*pow(.5+.5*sin(2.15*spin),3.);
    float extent;
    float f;
    vec3 point;
    if (k<13.5){
        float theta=k*2.39996323;
        float age=t-.08-.73*fract(k*.617)-.78*life;
        float u=fract(max(age,0.)*(.126+.031*seed)+.93*life);
        f=smoothstep(.0,.087,u)*(1.-smoothstep(.675,1.,u));
        f*=smoothstep(.0,.31,age-2.25*u);
        float lead=(1.-smoothstep(.0,.61,life));
        f*=.64+.78*lead;
        point=plume(u,theta,k,seed);
        float glint=.5+.5*cos(u*5.46+seed*39.54);
        extent=.47+.68*glint+.48*lead;
        tone=mix(vec3(1.,.718,.216),vec3(.241,.971,1.),smoothstep(.57,.68,seed))*(1.55+2.76*lead)*f;
        wing=vec3(p,1.);
    }else{
        float a=life*6.2831853+t*(.106+seed*.143);
        float r=7.2+19.*seed+1.63*cos(spin*.72);
        float delta=fract(life*5.6+t*(.054+.026*seed));
        point=vec3(-60.+r*cos(a),26.+delta*16.+.69*sin(spin),172.+r*sin(a));
        extent=.052+seed*.093;
        f=smoothstep(.01,.18,delta)*(1.-smoothstep(.74,.96,delta))*smoothstep(1.5,4.62,t);
        tone=mix(vec3(1.,.594,.148),vec3(1.,.86,.49),life)*3.47*f;
        wing=vec3(p,.74+.26*sin(2.1*spin));
    }
    VERTEX=point+(p.x*x+p.y*y)*extent;
    tone*=sparkle*smoothstep(.7,3.14,length((MODEL_MATRIX*vec4(point,1.)).xyz-CAMERA_POSITION_WORLD));
}
void fragment() {
    vec2 z=wing.xy;
    float r2=dot(z,z);
    vec2 d=vec2(abs(z.x),z.y)-vec2(.34,.16);
    d.y-=d.x*.51;
    float leaf=exp(-d.x*d.x*24.-d.y*d.y*133.)*wing.z;
    float glow=exp(-r2*4.74);
    vec3 colour=tone*(.124*glow+1.65*exp(-r2*68.)+.47*leaf);
    ALBEDO=colour;
    ALPHA=1.-smoothstep(.46,.99,r2);
}
