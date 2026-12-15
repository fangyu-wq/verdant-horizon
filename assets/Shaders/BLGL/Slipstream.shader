// Velocity-aligned lobes: the leading bead, its fading thread and a detached droplet.
shader_type spatial;
render_mode shading_model_particle_unlit, blend_add, depth_draw_never, cull_disabled;
uniform highp sampler2D depth_tex : hint_depth_texture;
void fragment() {
    float raw=texture(depth_tex,SCREEN_UV).r;
    vec4 scene=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
    float eye=abs((VIEW_MATRIX*vec4(VERTEX,1.)).z);
    float soft=smoothstep(0.,.16,abs(scene.z/scene.w)-eye)*smoothstep(.37,1.88,eye);
    vec2 p=UV*2.-1.;
    float x=p.x*p.x;
    float blur=clamp(fwidth(p.x),.1,1.7);
    float width=.045+.14*blur*blur;
    float thread=exp(-x/width)*smoothstep(-.99,-.48,p.y)*(1.-smoothstep(-.38,.87,p.y));
    float bead=exp(-6.*x-60.*(p.y+.56)*(p.y+.56));
    float drop=exp(-12.*x-135.*(p.y-.72)*(p.y-.72));
    float f=(.84*thread+.69*bead+.32*drop)*(1.-smoothstep(.64,.979,abs(p.x)));
    ALBEDO=COLOR.rgb*(.91+bead*.52);
    ALPHA=clamp(f*soft*COLOR.a,0.,1.);
}
