shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform vec3 swimmer=vec3(0.,0.,0.);
varying vec4 flank;
varying float bank;
void vertex() {
    vec3 root=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
    vec2 x=(MODEL_MATRIX*vec4(1.,0.,0.,0.)).xz;
    vec2 z=(MODEL_MATRIX*vec4(0.,0.,1.,0.)).xz;
    vec2 axis=normalize(x);
    vec2 front=vec2(-axis.y,axis.x);
    // Below 17.5 cm the silversides turn in a wave running through the school.
    float size=INSTANCE_CUSTOM.w;
    float silver=1.-step(.175,size);
    float school=dot(floor(root.xz/11.),vec2(.81,1.32));
    float t=mix(TIME*.3141593+school+.087*INSTANCE_CUSTOM.x,
                TIME*.6283185+dot(root.xz,vec2(.13,.36))+.042*INSTANCE_CUSTOM.x,silver);
    vec2 radius=mix(vec2(6.21,3.9)*size,vec2(1.46,.87),silver);
    vec2 orbit=vec2(sin(t),cos(t))*radius;
    float lift=mix(t*3.+INSTANCE_CUSTOM.z*2.1,t*2.+root.x*.48,silver);
    float rise=mix(.73*size,.31,silver)*sin(lift);
    vec3 d=root+vec3(orbit.x,rise,orbit.y)-swimmer;
    float flee=1.-smoothstep(.31,3.45,length(d));
    vec3 push=d*(1.48*flee/max(.13,length(d)));
    orbit+=push.xz;
    vec2 tangent=normalize(vec2(cos(t),-sin(t))*radius+.44*push.xz);
    vec2 heading=vec2(dot(tangent,axis),dot(tangent,front));
    vec2 side=vec2(heading.y,-heading.x);
    flank=vec4(VERTEX.zy,.5+.5*sin(school+INSTANCE_CUSTOM.z),silver);
    bank=sin(3.*t+.73*root.x+.39*INSTANCE_CUSTOM.x);
    VERTEX.y*=1.-.17*silver;
    VERTEX.x+=sin(TIME*9.424778+INSTANCE_CUSTOM.x+VERTEX.z*5.2)*(.228+.14*flee)*max(.0,.29-VERTEX.z);
    float pitch=(.17+.18*silver)*cos(lift)+.35*push.y;
    vec2 up=vec2(cos(pitch),-sin(pitch));
    vec2 nose=vec2(-up.y,up.x);
    VERTEX.yz=VERTEX.y*up+VERTEX.z*nose;
    NORMAL.yz=NORMAL.y*up+NORMAL.z*nose;
    // Cancel the random per-fish stretch for travel, but retain it on the body.
    VERTEX.xz=VERTEX.x*side+VERTEX.z*heading+vec2(dot(orbit,x)/dot(x,x),dot(orbit,z)/dot(z,z));
    NORMAL.xz=NORMAL.x*side+NORMAL.z*heading;
    VERTEX.y+=(rise+push.y)/size;
}
void fragment() {
    float stripe=smoothstep(.31,.71,sin(flank.x*34.-flank.y*5.1));
    stripe*=smoothstep(-.099,.12,flank.y)*(1.-smoothstep(.291,.46,flank.x))*smoothstep(-.37,-.14,flank.x);
    float edge=pow(1.-clamp(abs(dot(VIEW,NORMAL)),0.,1.),3.);
    vec3 base=COLOR.rgb*mix(vec3(1.23,.95,.65),vec3(.77,1.06,1.14),flank.z)*(1.-.84*stripe);
    float band=1.-smoothstep(.009,.032+min(.033,fwidth(flank.y)),abs(flank.y-.007));
    float flash=pow(max(0.,bank),6.)*band*flank.w;
    vec3 foil=mix(vec3(.46,.59,.62),vec3(.016,.078,.122),smoothstep(-.13,.073,flank.y));
    foil*=.81+.19*bank-.17*stripe;
    foil+=band*vec3(.35,.29,.102);
    base=mix(base,foil,flank.w*smoothstep(-.36,-.22,flank.x)*smoothstep(.025,.21,COLOR.r+COLOR.g));
    ALBEDO=base;
    ROUGHNESS=.26+.1*flank.w;
    METALLIC=.42;
    EMISSION=base*((.38+.71*edge)*(1.-.48*flank.w)+flash*.94);
}
