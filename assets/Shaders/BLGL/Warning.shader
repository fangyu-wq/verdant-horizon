shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec3 spectrum=vec3(3.18,.217,.019);
uniform float ratio=0.;
uniform float energy=1.;
uniform float impulse=0.;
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
    if(impulse>.5) {
        // Leave the telegraph intact; only spent shocks shear into a fading wake.
        float swell=sin(a*7.+ratio*8.)+.45*cos(a*17.-ratio*11.)+.25*sin(a*39.);
        float radius=.88+.032*swell;
        float spread=.013+.052*ratio;
        float front=exp(-abs(r-radius)/spread);
        float wake=exp(-abs(r-radius+.081+.26*ratio)*48.);
        float wisps=smoothstep(-.67,.96,swell+.52*cos(23.*a+r*87.));
        fade=energy*(.31*front+.087*wake)*(.17+.83*wisps)*(1.-smoothstep(.94,.995,r));
    }
    ALBEDO=spectrum*sqrt(fade);
    ALPHA=sqrt(fade);
}
