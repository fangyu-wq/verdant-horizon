// A short exposure resolves a meniscus and a broken ligament. A rain streak
// integrates the same highlight over its travel instead of glowing like iron.
shader_type spatial;
render_mode shading_model_particle_unlit, blend_mix, depth_draw_never, cull_disabled;
uniform highp sampler2D dry_depth : hint_depth_texture;
uniform sampler2D dry_color : hint_screen_texture;
uniform float shutter=0.;
void fragment() {
    float raw=texture(dry_depth,SCREEN_UV).r;
    vec4 hit=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
    float eye=abs((VIEW_MATRIX*vec4(VERTEX,1.)).z);
    float soft=smoothstep(.0,.086,abs(hit.z/hit.w)-eye)*smoothstep(.34,1.48,eye);
    vec2 p=UV*2.-1.;
    float aa=clamp(.53*fwidth(p.x),.038,.39);
    float y=p.y+.36;
    float r=length(vec2(p.x,y*1.76));
    float film=1.-smoothstep(.55-aa,.55+aa,r);
    float dark=exp(-29.*(r-.355)*(r-.355));
    float thread=exp(-p.x*p.x/(.049+.37*aa*aa))*(1.-smoothstep(.13,.94,y))*smoothstep(-.46,-.18,y);
    float bead=exp(-dot(vec2(12.,84.),pow(abs(p-vec2(.08,.58)),vec2(2.))));
    float edge=exp(-18.*dot(p+vec2(.19,.52),p+vec2(.19,.52)));
    vec2 n=vec2(p.x,y*1.74);
    vec2 uv=clamp(SCREEN_UV+n*min(4.,10./max(eye,.21))/VIEWPORT_SIZE,vec2(.001),vec2(.999));
    vec3 room=texture(dry_color,uv).rgb;
    vec3 sky=COLOR.rgb*(.24+1.67*edge+.38*thread+.49*bead);
    vec3 drop=room*(.73-.51*dark)+sky;
    float streak=exp(-p.x*p.x/(.069+.46*aa*aa))*(1.-smoothstep(.52,.99,abs(p.y)));
    float sun=clamp(dot(normalize(VERTEX-CAMERA_POSITION_WORLD),MAIN_LIGHT_DIRECTION),0.,1.);
    vec3 rain=room*.86+COLOR.rgb*(.25+.39*streak)+MAIN_LIGHT_COLOR*pow(sun,8.)*.31;
    float coverage=mix(max(film,.61*thread)+bead,streak,shutter);
    ALBEDO=mix(drop,rain,shutter);
    ALPHA=clamp(coverage*COLOR.a*soft,0.,.98);
}
