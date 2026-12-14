// Fibrous, salt-tolerant rosettes and shed leaves. Wind fades into the buried end.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D cuticle : filter_linear_mipmap, repeat_disable;
void vertex() {
    float phase=TIME*1.85+VERTEX.z*.82+VERTEX.x*1.92;
    float flex=UV.y*UV.y*(1.-step(1.5,UV.x));
    VERTEX.x+=flex*(.008*sin(phase)+.0031*cos(phase*3.07));
    VERTEX.y+=flex*.004*cos(phase+1.44);
}
void fragment() {
    float shed=step(1.5,UV.x);
    float x=UV.x-2.*shed-.5;
    vec4 vein=texture(cuticle,vec2(x+.5,UV.y));
    float tree=UV.y*61.-abs(x)*(12.+14.*UV.y)+sin(x*6.+UV.y*7.);
    float rib=pow(.5+.5*cos(tree),6.)*(1.-smoothstep(.9,3.,fwidth(tree)));
    float base=mix(.22+.78*smoothstep(.01,.88,UV.y),.663,shed);
    vec3 pigment=COLOR.rgb*base*(.28+1.41*vein.g+.17*rib);
    ALBEDO=mix(pigment,vec3(.259,.139,.051),.614*vein.b);
    NORMAL=normalize(NORMAL+TANGENT*((vein.r-.5)*1.57+.32*x)+BINORMAL*(rib*.163));
    BACKLIGHT=pigment*vec3(1.,.94,.66)*(.31+vein.a)*(1.-.75*shed);
    AO=.29+.67*base;
    ROUGHNESS=.749+.12*shed-.19*vein.g;
    SPECULAR=.31;
}
