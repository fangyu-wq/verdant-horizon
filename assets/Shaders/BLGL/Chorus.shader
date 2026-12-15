// Measure the light shaft perpendicular to its moving axis, even on a banked beacon.
shader_type spatial;
render_mode shading_model_unlit, blend_add, depth_draw_never, cull_back, fog_disabled;
uniform float elapsed=0.0;
uniform float amplitude=1.0;
uniform float originating=0.0;
uniform vec3 hue=vec3(.236,1.733,2.73);
varying vec3 center_axis;
varying vec3 direction;
varying float altitude;
void vertex(){
    center_axis=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
    direction=normalize(MODEL_MATRIX[1].xyz);
    altitude=VERTEX.y;
    if(originating<.5) VERTEX.xz*=.18+.82*altitude;
}
void fragment(){
    vec3 ray=center_axis-CAMERA_POSITION_WORLD;
    vec3 offset=VERTEX-center_axis;
    vec3 normal=normalize(offset-direction*dot(direction,offset));
    float lateral=dot(normal,normalize(cross(ray,direction)+vec3(.0001)));
    float relief=exp(-lateral*lateral*7.84);
    float core=exp(-lateral*lateral*165.0);
    float beat=.8+.2*cos(elapsed*4.36+altitude*8.);
    float t=fract(altitude*3.74-elapsed*.741);
    float vane=exp(-abs(t-.5)*31.);
    float fade=pow(1.0-smoothstep(.0,.972,altitude),1.79);
    fade*=smoothstep(.0,.0071,altitude);
    float f=(.122*relief+1.23*core+relief*.079*vane)*beat*fade*amplitude;
    vec3 tint=mix(hue,vec3(2.67,.961,.209),step(.53,sin(center_axis.x*11.8))*.78);
    if(originating>.5){
        // A pair of ribbons turns up through the primary column. Phase in metres
        // keeps the rate consistent while the initial front rises through the storm.
        float h=VERTEX.y-center_axis.y;
        float a=.074*h-2.92*elapsed;
        float b=.061*h-3.67*elapsed;
        float k=lateral-.37*cos(a)-.082*sin(b-.4);
        float l=lateral+.267*cos(a+.75)+.098*sin(b+.21);
        float ribbons=exp(-k*k*645.)+.61*exp(-l*l*518.);
        float heat=exp(-.013*abs(h-25.))*(.57+.43*cos(a*.74));
        float plume=f*f+heat*.36+core*.71;
        f=f*(.58+.16*sin(b))+.35*amplitude*fade*ribbons;
        tint=mix(tint,vec3(1.83,2.24,1.72),clamp(.39*plume+.41*ribbons,0.,1.));
    }else{
        float distanceAlong=dot(direction,offset);
        float mist=.81+.13*sin(distanceAlong*.27+center_axis.z-elapsed)+.06*sin(distanceAlong*.74+elapsed*.8);
        float phase=fract((elapsed-dot(center_axis.xz,vec2(.002,.004)))*.19);
        float reply=1.-smoothstep(.018,.048,abs(fract(phase*3.)-.5));
        float lens=exp(-lateral*lateral*2.74)*(.062+.32*exp(-altitude*14.));
        f=(.46*f+lens*fade)*mist*(.66+reply*.59);
        tint=mix(tint,vec3(.81,1.36,1.52),altitude*.64);
    }
    f=max(f,0.);
    ALBEDO=tint*(1.+.47*core)*sqrt(f);
    ALPHA=sqrt(f);
}
