// The same 24 strips have two topologies. Air: independent vanes. Water:
// twelve welded sectors around the jet, twelve fragmenting sheets of spray.
shader_type spatial;
render_mode shading_model_unlit, blend_mix, cull_disabled, depth_draw_never;
uniform sampler2D background : hint_screen_texture;
uniform highp sampler2D scene_z : hint_depth_texture;
uniform vec3 span=vec3(0.,0.,1.);
uniform float phase=0.;
uniform float hydraulic=0.;
uniform float hoist=0.;
uniform float handed=1.;
uniform float clock_s=0.;
uniform sampler3D eddies : repeat_enable, filter_linear;
varying vec3 thread;
varying vec3 braid;
varying vec3 radial;
varying vec3 drift;
void vertex(){
    float id=floor(COLOR.r*255.+.5);
    float k=fract(.618034*id+.17*handed);
    float strand=fract(.38612*id+.1*handed);
    float u=VERTEX.x+.5;
    float edge=VERTEX.y*2.;
    float bow=sin(3.14159*u);
    vec3 across=normalize(vec3(span.z+.001,0.,-span.x));
    vec3 up=vec3(0.,1.,0.);
    vec3 eye=CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz;
    float core=1.-step(11.5,id);
    float head=phase*1.79-.21*k;
    if(hydraulic>.5) {
        // Winding pauses while the player is inside. Only the arrival and
        // cutoff fronts use that clock; the fluid keeps advecting underneath.
        head=phase*2.65-(1.-core)*.16*k;
        float stream=u-1.82*clock_s+.23*handed;
        vec3 apex=up*(clamp(.143*length(span),.54,4.4)+.14*handed)+across*(handed*.52);
        vec3 center=span*u+apex*(4.*u*(1.-u));
        vec3 tangent=normalize(span+apex*(4.-8.*u));
        vec3 y=normalize(cross(tangent,across));
        vec3 x=cross(y,tangent);
        float spin=.52*sin(6.*u+handed)+.76*u;
        float angle=(id+(edge*.5+.5)*core)*.52359878+spin;
        vec2 ring=vec2(cos(angle),sin(angle));
        radial=x*ring.x+y*ring.y;
        drift=vec3(vec2(cos(angle-spin),sin(angle-spin))*.22,stream*.81);
        vec2 fold=textureLod(eddies,drift,0.).rg-.5;
        float turbulence=.28+.72*u;
        center+=bow*(x*(.052*sin(26.*stream)+.021*sin(73.*stream))+y*.064*cos(19.*stream));
        float radius=(.113+.073*u+.034*bow)*(.92+turbulence*(.94*fold.x+.76*fold.y+.147*sin(angle*4.+stream*105.)));
        if(core>.5) {
            VERTEX=center+radial*radius;
        } else {
            vec3 sheet=normalize(cross(eye-center,tangent)+vec3(.0001));
            float peel=smoothstep(.03,.78,u)*(.08+.49*strand*strand);
            float breakup=.69+.35*sin(stream*11.+id)+.27*fold.r;
            VERTEX=center+radial*(radius+peel*breakup)-up*(peel*u*.87);
            VERTEX+=sheet*edge*(.012+.041*k*k)*(.42+u)+x*.064*fold.y;
            drift+=vec3(k+edge*.071,strand,stream*.72);
        }
    } else {
        float theta=2.4*id+u*(3.1+k*2.)-phase*2.3;
        float gust=sin(u*6.-phase*4.+handed)*.26;
        vec3 air=across*(handed*(1.47+.84*k+gust)+.71*cos(theta))+up*(.92+.24*handed+.76*sin(theta)+gust);
        air+=hoist*(up*(.57+1.88*u)+across*handed*1.08);
        vec3 center=span*u+air*bow;
        vec3 tangent=span+air*3.14159*cos(3.14159*u);
        radial=normalize(cross(eye-center,tangent)+vec3(.001));
        VERTEX=center+radial*edge*(.075+.24*strand*strand)*(.51+bow);
        drift=vec3(u*.47-phase*.79,edge*.023+k,strand);
    }
    thread=vec3(u,edge,head-u);
    braid=vec3(k,strand,core);
}
void fragment(){
    float u=thread.x;
    float d=thread.z, v=thread.y;
    vec2 waves=texture(eddies,drift).rg-.5;
    vec2 fine=texture(eddies,drift*2.69+waves.x*.023).rg-.5;
    float lace=waves.y+.51*fine.x+.24*fine.y;
    float fade=smoothstep(-.042,.009,d)*smoothstep(.0,.01,u);
    if(hydraulic>.5) {
        fade*=1.-smoothstep(.72+u*.24,.798+u*.2,phase);
        vec3 n=normalize(radial);
        vec3 view=normalize(CAMERA_POSITION_WORLD-VERTEX);
        float facing=dot(n,view);
        vec2 grain=texture(eddies,drift*vec3(9.2,9.2,5.1)+fine.x*.11).rg-.5;
        lace+=.47*grain.y;
        vec3 ripple=normalize(n+1.31*vec3(waves.xy,fine.x)+.92*vec3(fine,lace)+.74*vec3(grain,grain.x));
        vec3 reflected=reflect(-view,ripple);
        float fresnel=pow(1.-clamp(abs(dot(ripple,view)),.0,1.),3.);
        vec2 bend=(VIEW_MATRIX*vec4(ripple,0.)).xy*vec2(1.,-1.);
        vec2 uv=clamp(SCREEN_UV+bend*vec2(.009,.016),vec2(.001),vec2(.999));
        float depth=texture(scene_z,uv).r;
        vec4 scene=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,depth,1.);
        float gap=abs(scene.z/scene.w)-abs((VIEW_MATRIX*vec4(VERTEX,1.)).z);
        vec3 behind=texture(background,mix(SCREEN_UV,uv,smoothstep(.0,.36,gap))).rgb;
        float skylight=smoothstep(.12,.96,reflected.y);
        float lamp=pow(max(.0,dot(reflected,vec3(.57,.43,.7))),32.);
        float froth=smoothstep(.078,.51,lace+.17*u);
        vec3 reflection=vec3(.086,.32,.49)+vec3(.61,1.01,1.64)*skylight;
        vec3 water=behind*vec3(.41,.76,.87)+vec3(.013,.053,.084);
        water=mix(water,reflection,.14+.72*fresnel+.09*skylight);
        water+=vec3(.49,.83,.93)*froth+vec3(3.8,1.37,.33)*lamp;
        float beads=smoothstep(.042,.38,lace+.14*sin(drift.z*290.)-.24*v*v);
        vec3 foam=vec3(.19,.51,.68)+vec3(.62,.84,.91)*(beads+fresnel);
        ALBEDO=mix(foam,water,braid.z);
        ALPHA=fade*mix(exp(-v*v*4.)*beads*.82,smoothstep(-.09,.02,facing)*.91,braid.z);
    } else {
        fade*=(1.-smoothstep(.69,1.,phase))*(1.-smoothstep(.98,1.,u));
        float vane=v+.54*waves.x+.32*fine.x;
        float silk=exp(-vane*vane*71.)*(.073+.29*smoothstep(-.18,.32,lace));
        float seed=exp(-abs(d)*108.-vane*vane*9.);
        float veil=exp(-vane*vane*3.4)*smoothstep(-.25,.32,lace);
        vec3 straw=mix(vec3(2.46,1.42,.36),vec3(1.14,1.83,1.71),smoothstep(.36,.8,braid.x));
        ALBEDO=straw*(1.+lace)+seed*vec3(1.9,1.37,.69);
        ALPHA=fade*((silk+.141*veil)*exp(-abs(d)*2.93)+seed*.87);
    }
}
