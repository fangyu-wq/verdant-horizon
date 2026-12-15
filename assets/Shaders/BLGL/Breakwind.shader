// Strips connect two moving sockets. The leading edge travels in world space;
// outer streamers peel off in the slipstream, then rejoin the bell mouth.
shader_type spatial;
render_mode shading_model_unlit, blend_mix, cull_disabled, depth_draw_never;
uniform sampler2D background : hint_screen_texture;
uniform highp sampler2D scene_z : hint_depth_texture;
uniform vec3 span=vec3(0.,0.,1.);
uniform float phase=0.;
uniform float hydraulic=0.;
uniform float hoist=0.;
uniform float handed=1.;
varying vec3 thread;
varying vec3 braid;
varying vec2 deflect;
void vertex(){
    float id=floor(COLOR.r*255.+.5);
    float k=fract(.618034*id+.17*handed);
    float strand=fract(.38612*id+.1*handed);
    float core=1.-step(.5,id);
    float u=VERTEX.x+.5;
    float edge=VERTEX.y*2.;
    float t=phase*mix(1.83,2.63,hydraulic)-.185*k;
    float theta=2.4*id+u*(3.1+k*2.)-phase*2.3;
    float bow=sin(3.14159*u);
    vec3 across=normalize(vec3(span.z+.001,0.,-span.x));
    vec3 up=vec3(0.,1.,0.);
    // A curling eddy clears the rider and tightens as it enters the gate.
    float gust=sin(u*6.-phase*4.+handed)*.26;
    vec3 air=across*(handed*(1.47+.84*k+gust)+.71*cos(theta))+up*(.92+.24*handed+.76*sin(theta)+gust);
    air+=hoist*(up*(.57+1.88*u)+across*handed*1.08);
    float arch=clamp(.164*length(span),.74,4.4);
    float spindrift=(.069+.55*k*k)*(.19+u)*(1.-core);
    vec3 jet=up*(arch+.23*handed+spindrift*(sin(theta)-1.35*u));
    jet+=across*(handed*.77+spindrift*cos(theta));
    vec3 center=span*u+mix(air*bow,jet*(4.*u*(1.-u)),hydraulic);
    center+=(across*.67+up)*(.012+.045*k)*sin(19.*u+theta-14.*phase)*bow;
    vec3 eye=CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz-center;
    vec3 tangent=span+mix(air*3.14159*cos(3.14159*u),jet*(4.-8.*u),hydraulic);
    vec3 side=normalize(cross(eye,tangent)+vec3(.001));
    float width=mix(.039,.19,strand*strand);
    float w=mix(width*(.41+bow),mix(width*.67,.144+.052*bow,core)*(.73+.61*u),hydraulic);
    VERTEX=center+side*edge*w;
    deflect=(VIEW_MATRIX*vec4(side,0.)).xy*vec2(1.,-1.);
    thread=vec3(u,edge,t-u);
    braid=vec3(k,strand,core);
}
void fragment(){
    float u=thread.x;
    float d=thread.z, v=thread.y;
    float flow=u-phase*mix(1.48,2.67,hydraulic)+braid.y*9.7;
    float lace=.5+.24*sin(flow*41.+v*2.)+.16*sin(flow*117.+v*3.)+.1*cos(flow*209.-v*5.);
    float fade=smoothstep(0.,.087,phase)*(1.-smoothstep(.84,1.,phase));
    fade*=smoothstep(-.057,.011,d)*smoothstep(.0,.012,u)*(1.-smoothstep(.982,1.,u));
    if (hydraulic>.5) {
        // The shared centre sheet lenses the room, while the outer strips separate
        // into white lacing and individual flecks instead of stacking to solid white.
        float r=abs(v+.38*(lace-.5));
        float crest=smoothstep(.6,.94,lace);
        float lip=exp(-abs(r-.76)*14.);
        vec2 uv=clamp(SCREEN_UV+deflect*(v*5.+(lace-.5)*13.)/VIEWPORT_SIZE,vec2(.001),vec2(.999));
        float depth=texture(scene_z,uv).r;
        vec4 scene=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,depth,1.);
        float gap=abs(scene.z/scene.w)-abs((VIEW_MATRIX*vec4(VERTEX,1.)).z);
        vec3 behind=texture(background,mix(SCREEN_UV,uv,smoothstep(.0,.36,gap))).rgb;
        vec3 glass=behind*vec3(.37,.73,.81)+vec3(.018,.083,.124);
        vec3 silver=vec3(.43,.77,.99)*(lip+1.72*crest)+vec3(1.34,.51,.153)*lip*max(0.,v);
        vec3 spray=mix(vec3(.073,.269,.356),vec3(.84,1.17,1.29),lace)+crest*vec3(.92,1.41,1.53);
        float beads=smoothstep(.26+.34*braid.x,.69+.21*braid.x,lace+.14*(1.-u));
        float thin=exp(-v*v*6.)*(beads+.12*(1.-braid.x));
        float lens=(.63+.29*lip)*(1.-smoothstep(.74,1.,r));
        ALBEDO=mix(spray,glass+silver,braid.z);
        ALPHA=fade*mix(thin,lens,braid.z);
    } else {
        vec3 straw=mix(vec3(2.26,1.33,.47),vec3(1.21,1.58,1.51),smoothstep(.31,.78,braid.x));
        float silk=exp(-v*v*53.)*(.06+.27*lace)+.037*exp(-v*v*3.6);
        float seed=exp(-abs(d)*117.-v*v*12.);
        float whorl=exp(-abs(d)*1.82)*(.36+.64*smoothstep(.12,.77,lace));
        ALBEDO=straw*(.56+.71*lace)+seed*vec3(1.9,1.37,.69);
        ALPHA=fade*(silk*whorl+seed*.69);
    }
}
