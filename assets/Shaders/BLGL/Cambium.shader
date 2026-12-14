shader_type spatial;
render_mode shading_model_pbr;
uniform sampler2D bast : repeat_enable,filter_linear_mipmap;
void fragment() {
    // Keep a continuous grain across the seams of the root buttresses and fork.
    vec3 p=VERTEX*vec3(.693,.542,.693);
    vec3 w=NORMAL*NORMAL;
    w=w*w/dot(w,w);
    vec4 a=texture(bast,p.zy);
    vec4 b=texture(bast,p.xz);
    vec4 c=texture(bast,p.xy);
    vec4 wood=w.x*a+w.y*b+w.z*c;
    float shade=texture(bast,(p.xz+p.yy*.48)*.296).a;
    float bloom=smoothstep(.54,.78,wood.a*.77+shade*.24+.117*NORMAL.y);
    vec3 cork=mix(vec3(.036,.026,.022),vec3(.241,.177,.127),wood.b);
    vec3 patina=mix(vec3(.048,.083,.046),vec3(.209,.226,.137),wood.b);
    ALBEDO=mix(cork,patina,bloom)*COLOR.rgb*(.769+.46*shade);
    ROUGHNESS=.917-.19*wood.b;
    AO=.58+.41*wood.b;
    vec3 relief=w.x*vec3(0.,a.g-.5,a.r-.5)+w.y*vec3(b.r-.5,0.,b.g-.5)+w.z*vec3(c.r-.5,c.g-.5,0.);
    NORMAL=normalize(NORMAL+1.73*relief);
}
