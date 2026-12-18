// Red sheaths protect the honey cups; their inner keel stays in shadow.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
#include "Brush.shaderinc"
uniform sampler2D cuticle : filter_linear_mipmap, repeat_disable;
uniform float rain=0.;
varying vec2 cluster;
void vertex(){
    float rise=clamp(VERTEX.y,0.,1.17);
    float phase=INSTANCE_CUSTOM.x+TIME*2.17;
    float ripe=smoothstep(.18,.74,INSTANCE_CUSTOM.z);
    float bend=INSTANCE_CUSTOM.y-.5;
    VERTEX.x+=rise*((.036+.043*rain)*sin(phase+rise)+.47*bend*rise);
    VERTEX.z+=.014*rise*cos(phase*.91+VERTEX.x)+.111*rise*rise;
    VERTEX.y*=.34+.724*ripe;
    cluster=vec2(rise,ripe);
    mat3 frame=brush_stem(VERTEX,NORMAL,TANGENT,MODEL_MATRIX,INSTANCE_CUSTOM.z,.74);
    VERTEX=frame[0];
    NORMAL=frame[1];
    TANGENT=frame[2];
}
void fragment(){
    float lip=abs(UV.x-.5);
    vec4 tissue=texture(cuticle,UV);
    float tip=UV.y+(tissue.g-.5)*.13;
    float red=smoothstep(.22,.52,COLOR.r);
    float mustard=smoothstep(.357,.72,COLOR.g);
    float lit=smoothstep(.278,1.1,cluster.x);
    vec3 gold=vec3(.854,.374+.117*cluster.y,.067);
    vec3 sheath=mix(vec3(.129,.013,.053),vec3(.631,.057,.044),smoothstep(.019,.73,tip));
    sheath=mix(vec3(.082,.145,.065),sheath,smoothstep(.01,.61,cluster.y));
    sheath=mix(sheath,gold,max(mustard,.91*smoothstep(.716,1.,tip)));
    vec3 color=mix(vec3(.067,.151,.037),sheath,red);
    color*=(.247+.862*tissue.g+.139*smoothstep(.31,.48,lip))*(.59+.35*cluster.y);
    ALBEDO=color;
    NORMAL=normalize(NORMAL+TANGENT*(tissue.r-.5)*.83);
    ROUGHNESS=.708-.173*tip-.12*rain;
    SPECULAR=.37;
    BACKLIGHT=color*(.16+.51*tissue.a);
    AO=.51+.26*lit+.117*tip;
}
