// Windblown saline beads drawn over the ocean. The lower lobe follows the velocity axis.
shader_type spatial;
render_mode shading_model_particle_unlit, blend_mix, depth_draw_never, cull_disabled;
uniform highp sampler2D scene_z : hint_depth_texture;
void fragment(){
    float raw=texture(scene_z,SCREEN_UV).r;
    vec4 hit=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
    float z=abs((VIEW_MATRIX*vec4(VERTEX,1.)).z);
    float clip=smoothstep(.0,.095,abs(hit.z/hit.w)-z)*smoothstep(.32,1.52,z);
    vec2 p=UV*2.-1.;
    float aa=clamp(fwidth(p.x),.03,.57);
    float radius=length((p+vec2(.04,.41))*vec2(1.,1.48));
    float head=1.-smoothstep(.63-.48*aa,.63+.48*aa,radius);
    float tail=exp(-p.x*p.x/(.047+aa*aa*.41)-p.y*p.y*4.8);
    float fleck=exp(-dot(vec2(12.,31.),pow(abs(p-vec2(.17,.59)),vec2(2.))));
    float spec=exp(-16.*dot(p+vec2(.24,.61),p+vec2(.24,.61)));
    float rim=smoothstep(.26,.67,radius);
    ALBEDO=COLOR.rgb*(.14+.81*rim+spec*1.98+.46*tail);
    ALPHA=clip*COLOR.a*min(1.,head+.78*tail+.67*fleck);
}
