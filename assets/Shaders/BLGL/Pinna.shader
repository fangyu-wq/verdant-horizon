// The entire crown shares a coherent gust. Displacement vanishes at the rachis base.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D leaf_map : source_color,filter_linear_mipmap;
uniform vec3 tint=vec3(.72,.87,.71);
uniform float flex=.026;
uniform float alpha_cut=.4;
uniform float rain=0.;
uniform vec3 tissue=vec3(.72,.984,.51);
varying vec2 variation;
void vertex(){
    vec2 offset=VERTEX.xz-vec2(.01,.055);
    float s=clamp(length(offset)*2.3,0.,1.);
    vec3 root=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
    vec2 axis=normalize((MODEL_MATRIX*vec4(1.,0.,0.,0.)).xz);
    vec2 flow=vec2(.85,-.53);
    float phase=dot(root.xz,flow)*.76-TIME*2.84;
    float gust=sin(phase+VERTEX.x*2.37+VERTEX.z*2.81);
    float wave=sin(phase*2.41+14.7*VERTEX.z+4.7*VERTEX.y+INSTANCE_CUSTOM.x);
    float swing=flex*s*s*(.67+.66*rain);
    VERTEX.xz+=swing*(.39+.63*gust+.097*wave)*vec2(dot(axis,flow),dot(vec2(-axis.y,axis.x),flow));
    VERTEX.y+=swing*(.191*gust+.145*wave-.107*rain);
    variation=vec2(s,INSTANCE_CUSTOM.z);
}
void fragment(){
    vec4 distant=texture(leaf_map,UV);
    float single=step(1.5,UV.x);
    float stem=step(3.5,UV.x);
    ALPHA=mix(distant.a,1.,single);
    ALPHA_SCISSOR_THRESHOLD=alpha_cut;
    float u=fract(UV.x)-.5;
    float central=1.-smoothstep(.012,.047,abs(u));
    float ridge=sin(u*141.+.411*sin(9.2*UV.y))*(1.-smoothstep(.004,.029,fwidth(u)));
    float dry=smoothstep(.86,1.24,variation.x+variation.y*.19+UV.y*.19+sin(u*23.)*.04);
    vec3 hue=mix(vec3(.026,.147,.092),vec3(.17,.249,.063),variation.y);
    hue=mix(hue,vec3(.302,.176,.057),dry*.564);
    hue=mix(hue*(.97+.193*central+.072*ridge+.119*sign(u)),vec3(.231,.169,.072),stem);
    vec3 blade=mix(distant.rgb,hue,single)*COLOR.rgb*tint;
    ALBEDO=blade*(1.-.132*rain);
    BACKLIGHT=blade*tissue*(1.48-.38*central+.45*UV.y)*(1.-.78*stem);
    ROUGHNESS=.63+.069*ridge+.128*dry-.13*rain;
    SPECULAR=.294;
    AO=.63+.331*variation.x;
    vec3 face=NORMAL.y<0.?-NORMAL:NORMAL;
    NORMAL=normalize(face+vec3(0.,.724,0.)+TANGENT*(.47*u+ridge*.087));
}
