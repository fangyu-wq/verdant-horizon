// Thirteen signal flares leave short, wind-sheared wakes above the strait.
shader_type spatial;
render_mode shading_model_unlit, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform float elapsed=0.0;
varying vec3 tone;
varying vec3 streak;

vec3 plume(float u,float a,float k,float seed) {
    float curl=a+.61*u+.21*sin(u*2.97+1.32*k);
    float radius=2.4+u*(39.0+u*(94.0+23.0*sin(k*31.17)));
    float y=12.0+u*(227.0+48.0*sin(17.0*k)-218.0*u);
    float spread=.24+u*(.56+3.1*seed);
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
        float age=t-.08-3.47*fract(k*.617)-life*1.27;
        float u=fract(max(age,0.)*(.179+.012*cos(k*4.72)));
        float lead=1.-smoothstep(.01,.28,life);
        f=smoothstep(.0,.056,u)*(1.-smoothstep(.62,.99,u))*(1.-smoothstep(.06,1.,life));
        point=plume(u,theta,k,seed*life);
        vec3 velocity=plume(u+.004,theta,k,seed*life)-point;
        vec2 aim=normalize(vec2(dot(velocity,right),dot(velocity,up))+vec2(.0001));
        x=(right*aim.x+up*aim.y)*(1.36+2.58*lead);
        y=up*aim.x-right*aim.y;
        extent=.62+.73*seed+.35*lead;
        tone=mix(vec3(1.68,.71,.136),vec3(.216,.92,1.),step(.47,fract(.31*k)))*(1.01+3.36*lead)*f;
        streak=vec3(p,1.);
    }else{
        float a=life*6.2831853+t*(.106+seed*.143);
        float r=7.2+19.*seed+1.63*cos(spin*.72);
        float delta=fract(life*5.6+t*(.054+.026*seed));
        point=vec3(-60.+r*cos(a),26.+delta*16.+.69*sin(spin),172.+r*sin(a));
        extent=.052+seed*.093;
        f=smoothstep(.01,.18,delta)*(1.-smoothstep(.74,.96,delta))*smoothstep(1.5,4.62,t);
        tone=mix(vec3(1.,.594,.148),vec3(1.,.86,.49),life)*3.47*f;
        streak=vec3(p,0.);
    }
    VERTEX=point+(p.x*x+p.y*y)*extent;
    tone*=sparkle*smoothstep(.7,3.14,length((MODEL_MATRIX*vec4(point,1.)).xyz-CAMERA_POSITION_WORLD));
}
void fragment() {
    vec2 z=streak.xy;
    float r2=dot(z,z);
    float tail=exp(-z.y*z.y*113.-abs(z.x+.28)*3.)*streak.z;
    float glow=exp(-r2*5.7);
    ALBEDO=tone*(.078*glow+1.36*exp(-r2*65.)+.56*tail);
    ALPHA=1.-smoothstep(.46,.99,r2);
}
