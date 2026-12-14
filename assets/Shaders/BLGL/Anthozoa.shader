shader_type spatial;
// beta.79 desktop compiles its PBR backlight variant on writing BACKLIGHT.
render_mode shading_model_pbr, cull_disabled;
varying vec2 tip;
void vertex() {
    tip=vec2(clamp(VERTEX.y,0.0,1.0),INSTANCE_CUSTOM.z);
    VERTEX.x+=.044*tip.x*sin(INSTANCE_CUSTOM.x+TIME*1.25+VERTEX.y*3.5);
}
void fragment() {
    vec3 glow=mix(vec3(.084,.861,.93),vec3(.95,.135,.316),smoothstep(.45,.54,tip.y));
    glow=mix(glow,vec3(1.0,.47,.108),smoothstep(.8,.94,tip.y));
    ALBEDO=mix(vec3(.112,.043,.125),glow,tip.x)*COLOR.rgb;
    BACKLIGHT=glow*.24;
    // Porous mineral base, with clear living tips.
    float polyp=smoothstep(.63,.98,tip.x);
    ROUGHNESS=mix(.82,.26,polyp);
    SPECULAR=.32+.25*polyp;
    EMISSION=glow*(.08+2.77*pow(tip.x,4.8));
}
