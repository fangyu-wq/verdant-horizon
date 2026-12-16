// Exposure follows the hot shard; its cooling tail fragments under drag.
shader_type spatial;
render_mode shading_model_particle_unlit, blend_add, depth_draw_never, cull_disabled;
uniform highp sampler2D depth_tex : hint_depth_texture;
void fragment() {
    float raw=texture(depth_tex,SCREEN_UV).r;
    vec4 scene=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
    float eye=abs((VIEW_MATRIX*vec4(VERTEX,1.)).z);
    float soft=smoothstep(0.,.16,abs(scene.z/scene.w)-eye)*smoothstep(.37,1.88,eye);
    vec2 p=UV*2.-1.;
    float curve=.089*sin(dot(VERTEX,vec3(4.1,7.2,2.1))+TIME*3.14159);
    p.x+=curve*(p.y+.55)*(p.y+.55);
    float x=p.x*p.x;
    float blur=clamp(fwidth(p.x),.1,1.7);
    float width=.045+.14*blur*blur;
    float thread=exp(-x/width)*smoothstep(-.99,-.48,p.y)*(1.-smoothstep(-.38,.87,p.y));
    float bead=exp(-6.*x-60.*(p.y+.56)*(p.y+.56));
    float drop=exp(-12.*x-135.*(p.y-.72)*(p.y-.72));
    float f=(.76*thread+.92*bead+.26*drop)*(1.-smoothstep(.64,.979,abs(p.x)));
    vec3 hot=mix(COLOR.rgb,vec3(1.16,1.,.74)*length(COLOR.rgb),.38*bead);
    ALBEDO=hot*mix(1.,.31,smoothstep(-.14,.91,p.y));
    ALPHA=clamp(f*soft*COLOR.a,0.,1.);
}
