// A four-winged saltmarsh pollinator. The vane, not the entire insect, rotates about its joint.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform vec4 pathfinder=vec4(0.0);
uniform float rain=0.0;
varying vec3 plumage;
void vertex(){
    vec3 center=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
    float phase=INSTANCE_CUSTOM.x;
    float leap=1.-smoothstep(.61,4.81,length(center-pathfinder.xyz));
    float cruise=1.-smoothstep(.18,.74,rain);
    float flap=TIME*(26.0+14.*INSTANCE_CUSTOM.y)+phase;
    float arc=TIME*(1.4+.44*INSTANCE_CUSTOM.z)+phase;
    float wing=(.5+.5*sin(flap+.21*cos(arc)))*cruise;
    float turn=sin(arc+.51*sin(arc*1.6))*.73;
    float hinge=mix(1.222,-.32+1.44*wing,cruise);
    float spread=abs(VERTEX.x);
    float lift=smoothstep(.118,.42,COLOR.r);
    VERTEX.x*=mix(1.,cos(hinge),lift);
    VERTEX.y+=spread*sin(hinge)*lift;
    VERTEX.y+=VERTEX.x*.23*turn;
    float yaw=arc+.45*sin(arc)*cruise;
    vec2 aim=vec2(cos(yaw),sin(yaw));
    VERTEX.xz=vec2(dot(VERTEX.xz,aim.yx*vec2(1.,-1.)),dot(VERTEX.xz,aim));
    VERTEX+=vec3(3.52*sin(arc)+.59*cos(2.91*arc),
        1.14*sin(arc*1.71)+.41*cos(3.15*arc)+wing*.19+leap*4.88,
        2.31*cos(arc*1.22)+.47*sin(3.12*arc))*cruise;
    VERTEX.y-=2.7*(1.-cruise);
    plumage=vec3(lift,INSTANCE_CUSTOM.z,wing);
}
void fragment(){
    vec2 p=vec2(abs(UV.x-.5),UV.y);
    float border=1.-smoothstep(.345,.447,p.x+.066*sin(p.y*8.71));
    border*=smoothstep(.078,.179,p.y);
    float vein=pow(.5+.5*sin((p.y+.41*p.x)*42.1),8.0);
    float eyespot=1.-smoothstep(.047,.091,length(vec2(p.x-.187,p.y-.251)));
    vec3 orange=vec3(.899,.218,.052);
    vec3 blue=vec3(.012,.369,.516);
    vec3 shell=vec3(.009,.023,.046);
    vec3 pigment=mix(blue,orange,smoothstep(.62,.81,plumage.y));
    vec3 shade=mix(shell,pigment,border*(1.-vein*.43));
    vec3 gold=mix(shade,vec3(.927,.84,.457),eyespot);
    vec3 dust=mix(shell,gold,plumage.x);
    ALBEDO=dust;
    SPECULAR=.44;
    METALLIC=.163;
    BACKLIGHT=dust*.82;
    EMISSION=dust*(.164+.245*plumage.z);
    ROUGHNESS=.473;
}
