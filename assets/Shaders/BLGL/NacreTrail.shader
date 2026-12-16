// Cross-section of a rolled-up wake. Break the filament up in world space
// so the little flurries stay behind when the emitter changes direction.
shader_type spatial;
render_mode shading_model_particle_unlit, blend_add, depth_draw_never, cull_disabled;
uniform sampler3D eddies : repeat_enable, filter_linear;
uniform highp sampler2D depth_tex : hint_depth_texture;
void fragment() {
    float depth=texture(depth_tex,SCREEN_UV).r;
    vec4 scene=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
    float eye=abs((VIEW_MATRIX*vec4(VERTEX,1.)).z);
    float soft=smoothstep(.01,.14,abs(scene.z/scene.w)-eye)*smoothstep(.48,1.68,eye);
    vec2 curl=texture(eddies,VERTEX*.21).rg-.5;
    float micro=texture(eddies,VERTEX*.78+curl.r*.08).g;
    float v=UV.y*2.-1.;
    float fold=v+.52*curl.x+.18*curl.y;
    float wisp=exp(-fold*fold*43.)+.37*exp(-abs(fold-.38)*23.);
    float fog=exp(-v*v*5.2)*smoothstep(.12,.76,micro);
    float vein=smoothstep(-.27,.27,curl.y+.63*(micro-.5));
    ALBEDO=COLOR.rgb*(.23*fog+.56*wisp*vein);
    ALPHA=soft*COLOR.a*(1.-smoothstep(.74,.98,abs(v)));
}
