// Ballistic crown and the expanding foot of one drop, in a 4 x 4 seeded SubUV sequence.
shader_type spatial;
render_mode shading_model_particle_unlit, blend_add, depth_draw_never, cull_disabled;
uniform highp sampler2D depth_tex : hint_depth_texture;
varying float mist;
void vertex(){ mist=INSTANCE_CUSTOM.x; }
void fragment(){
    float raw_depth=texture(depth_tex,SCREEN_UV).r;
    vec4 scene_view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,raw_depth,1.0);
    float eye=abs((VIEW_MATRIX*vec4(VERTEX,1.0)).z);
    float gap=abs(scene_view.z/scene_view.w)-eye;
    float zfade=smoothstep(0.,.041,gap)*smoothstep(.46,1.93,eye);
    // At a bridge edge the first visible surface may be the bay far below.
    float slope=max(.12,(CAMERA_POSITION_WORLD.y-VERTEX.y)/max(eye,.1));
    zfade*=1.-smoothstep(.124,.289,gap*slope);
    vec2 chart=UV*4.0;
    vec2 p=(fract(chart)*2.0-1.0)*vec2(1.0,-1.0);
    float age=(floor(chart.x)+floor(chart.y)*4.0+.5)/16.0;
    float width=clamp(.52*eye/167.0,.016,.17);
    float r=.103+.74*sqrt(age);
    float base=-.302;
    float edge=abs(length((p-vec2(0.,base))*vec2(1.,3.81))-r);
    float ring=exp(-edge*edge/(.0035+width*width*1.76))*(1.0-age);
    float bead=0.0;
    for(int i=0;i<7;i++){
        float a=float(i)*2.4;
        vec2 at=vec2(cos(a)*(.083+.85*age),base+age*(3.25+.888*cos(a*4.)-3.68*age)+sin(a)*r*.18);
        vec2 d=(p-at)*vec2(1.,.68);
        bead+=max(0.,1.-dot(d,d)/(.0057+width*width));
    }
    float envelope=1.-smoothstep(.834,.985,max(abs(p.x),abs(p.y)));
    ALBEDO=COLOR.rgb*vec3(.79,.94,1.);
    ALPHA=COLOR.a*envelope*(.578*ring+bead)*zfade*(1.-mist*.76);
}
