// Measure the light shaft perpendicular to its moving axis, even on a banked beacon.
shader_type spatial;
render_mode shading_model_unlit, blend_add, depth_draw_never, cull_back, fog_disabled;
uniform float elapsed=0.0;
uniform float amplitude=1.0;
uniform float originating=0.0;
uniform float response=0.;
uniform sampler3D eddies : repeat_enable, filter_linear;
uniform vec3 hue=vec3(.236,1.733,2.73);
varying vec3 center_axis;
varying vec3 direction;
varying float altitude;
void vertex(){
    center_axis=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
    direction=normalize(MODEL_MATRIX[1].xyz);
    altitude=VERTEX.y;
    if(originating<.5) VERTEX.xz*=.129+.871*altitude;
}
void fragment(){
    vec3 ray=center_axis-CAMERA_POSITION_WORLD;
    vec3 offset=VERTEX-center_axis;
    float h=dot(direction,offset);
    vec3 normal=normalize(offset-direction*h+vec3(.00001));
    float lateral=dot(normal,normalize(cross(ray,direction)+vec3(.0001)));
    float edge=1.-smoothstep(.47,.973,abs(lateral));
    vec3 sample_at=VERTEX*.024-vec3(.042,.076,.017)*elapsed;
    vec2 mist=texture(eddies,sample_at).rg;
    vec2 lace=texture(eddies,sample_at*3.84+mist.x*.17).gr;
    float density=.31+.84*smoothstep(.29,.88,.62*mist.x+.24*mist.y+.29*lace.y);
    float core=exp(-lateral*lateral*112.);
    float fade=1.-smoothstep(.081,.94,altitude+.14*(mist.g-.51)+.048*(lace.g-.5));
    fade*=fade*smoothstep(.0,.004,altitude);
    vec3 glow;
    vec3 amber=vec3(2.51,1.06,.26);
    if(originating>.5){
        // Two currents open into a fan. The leading wire stays sharp while the
        // weaker filaments drift through the mist. Heights are in world metres.
        float a=.088*h-2.31*elapsed+.46*mist.x;
        float b=.047*h-1.69*elapsed+.53*mist.y;
        float mouth=.09+.35*smoothstep(9.,112.,h);
        float x=lateral+.081*(mist.x-.5)+.037*(lace.y-.5);
        float k=x-mouth*cos(a)-.082*sin(b-.4);
        float l=x+mouth*cos(a+.75)+.098*sin(b+.21);
        float crown=smoothstep(14.,44.,h)*(1.-smoothstep(119.,260.,h));
        float stride=1.-smoothstep(.071,.31,abs(fract(h*.012-elapsed*.51)-.5));
        float lacework=pow(.5+.5*sin(85.*x+9.*mist.x+4.*lace.x-2.*a),5.);
        float veil=exp(-x*x*6.)*(.056+.084*lacework+.097*crown*stride);
        float wire=exp(-k*k*1120.)+.21*exp(-k*k*87.);
        float silk=exp(-l*l*831.)+.29*exp(-l*l*119.);
        float filament=exp(-x*x*520.)*(.11+.19*stride);
        glow=hue*(veil*density+.17*silk)+vec3(.72,1.62,2.03)*(filament+.23*wire);
        glow+=amber*(.27*silk+.068*lacework*exp(-abs(k)*7.))*(.44+.56*density);
        glow*=.77+.27*density;
    }else{
        vec3 tint=mix(hue,amber,step(.31,sin(center_axis.x*11.8))*.87);
        float phase=fract((elapsed-dot(center_axis.xz,vec2(.002,.004)))*.19);
        float reply=1.-smoothstep(.018,.048,abs(fract(phase*3.)-.5));
        float lens=exp(-lateral*lateral*5.2)*(.12+.43*exp(-altitude*14.));
        float dust=.032*pow(.5+.5*cos(28.*lateral+3.51*mist.g),3.);
        float side=exp(-abs(abs(lateral)-.31)*18.)*.051;
        float f=(.127*core+lens+side+dust)*density*(.79+reply*.44);
        glow=mix(tint,vec3(.81,1.36,1.52),altitude*.61)*f;
    }
    float answer=abs(response);
    float crest=exp(-abs(altitude-.19-.32*answer)*11.);
    glow+=answer*vec3(.91,1.83,1.56)*(.13*core+.11*crest*density*exp(-lateral*lateral*7.));
    ALBEDO=glow*amplitude*(1.+answer*.36)*fade*edge;
    ALPHA=1.;
}
