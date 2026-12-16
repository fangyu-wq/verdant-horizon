// Bend the view behind hot air without pulling the foreground across an edge.
shader_type spatial;
render_mode shading_model_particle_unlit, blend_mix, depth_draw_never, cull_disabled;
uniform highp sampler2D opaque_depth : hint_depth_texture;
uniform sampler2D backdrop : hint_screen_texture;
uniform sampler3D eddies : repeat_enable, filter_linear;
void fragment(){
    vec2 p=UV*2.-1.;
    float window=1.-smoothstep(.01,.92,dot(p,p));
    vec3 coord=VERTEX*vec3(.24,.14,.24)-vec3(.05,.35,0.)*TIME;
    vec2 fold=texture(eddies,coord).rg-.5;
    fold+=.52*(texture(eddies,coord*3.+fold.x*.18).gr-.5);
    float eye=abs((VIEW_MATRIX*vec4(VERTEX,1.)).z);
    vec2 uv=clamp(SCREEN_UV+fold*vec2(.043,.031)*window/max(eye,2.),vec2(.001),vec2(.999));
    float z=texture(opaque_depth,uv).r;
    vec4 target=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,z,1.);
    float free=smoothstep(.03,.44,abs(target.z/target.w)-eye);
    ALBEDO=texture(backdrop,uv).rgb;
    ALPHA=COLOR.a*window*free*smoothstep(.34,2.,eye);
}
