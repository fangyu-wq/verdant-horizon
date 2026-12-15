shader_type spatial;
render_mode shading_model_particle_unlit, blend_add, depth_draw_never, cull_disabled;
uniform highp sampler2D depth_tex : hint_depth_texture;
uniform float softness=.27;

uniform float glint=1.0;
void fragment(){
    float raw_depth=texture(depth_tex,SCREEN_UV).r;
    vec4 scene_view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,raw_depth,1.0);
    float near_view=abs((VIEW_MATRIX*vec4(VERTEX,1.0)).z);
    float zfade=smoothstep(0.,softness,abs(scene_view.z/scene_view.w)-near_view)*smoothstep(.16,1.62,near_view);
    vec2 p=UV*2.0-1.0;
    float l=dot(p,p);
    float fall=max(0.0,1.0-l);
    float gauss=exp(-l*21.)*.86+fall*fall*.14;
    float spark=COLOR.a*gauss*zfade;
    ALBEDO=COLOR.rgb*glint*spark;
    ALPHA=clamp(spark*4.,0.,1.);
}
