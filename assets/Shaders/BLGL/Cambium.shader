shader_type spatial;
render_mode shading_model_pbr;
#include "Crown.shaderinc"
uniform sampler2D bast : repeat_enable,filter_linear_mipmap;
uniform sampler2D cork : source_color,repeat_enable,filter_linear_mipmap;
varying vec2 growth;
void vertex() {
    mat3 frame=shape_crown(VERTEX,NORMAL,TANGENT,1.18*(INSTANCE_CUSTOM.y-.5));
    VERTEX=frame[0];
    NORMAL=frame[1];
    TANGENT=frame[2];
    growth=vec2(VERTEX.y,INSTANCE_CUSTOM.y);
}
void fragment() {
    // Project across the root buttresses, but unwrap the curved lateral limbs
    // along their own axes. This avoids cutting stripes across horizontal bark.
    float branch=step(3.5,UV.x);
    float palm=step(1.5,UV.x)-branch;
    vec3 p=VERTEX*vec3(.79,.68,.79)+growth.y*4.8;
    vec3 w=NORMAL*NORMAL;
    w=mix(w*w/dot(w,w),vec3(1.,0.,0.),branch);
    vec2 grain=mix(p.zy,UV+growth.y,branch);
    vec4 a=texture(bast,grain);
    vec4 b=texture(bast,p.xz);
    vec4 c=texture(bast,p.xy);
    vec4 wood=w.x*a+w.y*b+w.z*c;
    vec4 pigment=w.x*texture(cork,grain)+w.y*texture(cork,p.xz)+w.z*texture(cork,p.xy);
    float shade=texture(cork,(p.xz+p.yy*.48)*.296).a;
    float damp=1.-smoothstep(.04,.36,growth.x);
    float moss=smoothstep(.43,.75,pigment.a*.76+shade*.25+.23*NORMAL.y+.22*damp)*(1.-.81*palm);
    float t=growth.x/.826;
    float ring=35.*t+.21*sin(6.2832*UV.x)+.29*sin(t*15.);
    float scar=smoothstep(.62,.97,cos(6.2832*ring))*palm*(1.-smoothstep(.15,.49,fwidth(ring)));
    vec3 bark=pigment.rgb*mix(vec3(.82,.91,.99),vec3(1.04,1.09,1.11),palm)*(1.-.39*scar);
    vec3 patina=mix(vec3(.049,.082,.038),vec3(.224,.282,.143),pigment.a*wood.a);
    ALBEDO=mix(bark,patina,moss*.93)*COLOR.rgb*(.91+.32*shade-.14*damp);
    ROUGHNESS=mix(wood.b,.91,moss);
    SPECULAR=.24;
    AO=.44+.56*wood.a;
    vec3 relief=w.x*vec3(0.,a.g-.5,a.r-.5)+w.y*vec3(b.r-.5,0.,b.g-.5)+w.z*vec3(c.r-.5,c.g-.5,0.);
    relief=mix(relief,(a.r-.5)*TANGENT+(a.g-.5)*BINORMAL,branch);
    NORMAL=normalize(NORMAL+1.51*(relief-NORMAL*dot(NORMAL,relief)));
}
