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
    float pixel=clamp(fwidth(p.x),.015,1.4);
    float ellipse=dot(p,p*vec2(1.32,.73));
    float width=.052+.23*pixel*pixel;
    float grain=exp(-ellipse/width)*(.052/width);
    float glimmer=pow(.5+.5*sin(dot(VERTEX,vec3(9.2,5.2,8.4))+TIME*6.283185),6.);
    float halo=exp(-l*4.7)*(.067+.079*glimmer);
    float contact=(1.-smoothstep(.62,.98,l))*zfade;
    ALBEDO=COLOR.rgb*glint*(.69+.67*glimmer);
    ALPHA=clamp(COLOR.a*contact*(grain+halo),0.,1.);
}
