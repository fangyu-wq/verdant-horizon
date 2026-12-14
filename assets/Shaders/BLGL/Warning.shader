shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec3 spectrum=vec3(3.18,.217,.019);
uniform float ratio=0.;
uniform float energy=1.;
void fragment(){
    vec2 p=UV*2.0-1.;
    float r=length(p);
    float a=atan(p.y,p.x);
    float outline=smoothstep(.319,.914,r)*(1.-smoothstep(.903,.99,r));
    float rim=exp(-abs(r-.919)*134.);
    float line=exp(-abs(r-.751)*114.)*.58;
    float close=exp(-abs(r-(.961-.833*ratio))*56.);
    float ticks=smoothstep(.84,.97,cos(56.*a))*(.12+smoothstep(.14,.55,cos(8.*a)));
    float glyph=smoothstep(.13,.23,cos(4.*a+ratio*4.2));
    float fade=energy*(rim+.094*outline+glyph*line+close*.53+ticks*outline*.328);
    ALBEDO=spectrum*sqrt(fade);
    ALPHA=sqrt(fade);
}
