// The searchlight stirs a shaft of plankton. Clip the integral against opaque rock and fronds.
shader_type spatial;
render_mode shading_model_unlit, blend_add, depth_draw_never, cull_back;
uniform highp sampler2D depth_tex : hint_depth_texture;
uniform vec3 scatter=vec3(.159,1.134,1.58);
varying vec3 emitter;
varying vec3 shaft;
void vertex() {
    emitter=(MODEL_MATRIX*vec4(0.0,0.0,0.0,1.0)).xyz;
    shaft=normalize((MODEL_MATRIX*vec4(0.0,0.0,1.0,0.0)).xyz);
}
void fragment() {
    float raw=texture(depth_tex,SCREEN_UV).r;
    vec4 s=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,raw,1.0);
    float limit=abs(s.z/s.w);
    float start=abs((VIEW_MATRIX*vec4(VERTEX,1.0)).z);
    vec3 dir=normalize(VERTEX-CAMERA_POSITION_WORLD);
    float nearDistance=length(VERTEX-CAMERA_POSITION_WORLD);
    float delta=clamp((limit-start)*nearDistance/max(.01,start),0.0,16.0);
    vec3 p0=VERTEX-emitter;
    float sum=0.0;
    for (int i=0; i<16; i++) {
        vec3 p=p0+dir*(delta*(float(i)+.5)*.0625);
        float t=dot(p,shaft);
        float r=.117+.263*max(0.0,t);
        vec3 radial=p-shaft*t;
        float edge=dot(radial,radial)/(r*r);
        float shape=1.0-smoothstep(.03,1.0,edge);
        float core=1.0-smoothstep(.01,.26,edge);
        float fading=(1.0-smoothstep(3.4,15.8,t))/(.47+t*t*.061);
        sum+=smoothstep(-.08,.14,t)*fading*(shape*.59+core*.181);
    }
    float phase=.473+.61*pow(max(0.0,dot(shaft,-dir)),3.0);
    ALBEDO=scatter*(sum*delta*.0625*phase);
    ALPHA=.349;
}
