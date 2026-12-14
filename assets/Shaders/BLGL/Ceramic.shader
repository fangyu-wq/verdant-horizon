// High-fired cladding. Coordinates stay on the articulated plates during motion.
shader_type spatial;
render_mode shading_model_clearcoat, cull_back;
uniform sampler2D glaze : repeat_enable,filter_linear_mipmap;
uniform vec3 slip=vec3(.886,.914,.873);
uniform float wear=.46;
void fragment() {
    vec4 flakes=texture(glaze,UV*5.37+vec2(.1,.21));
    float polish=texture(glaze,UV*vec2(13.08,73.37)).b;
    float scratch=smoothstep(.74,.84,polish+.19*flakes.r)*smoothstep(.63,.93,flakes.g);
    float rust=clamp(scratch+.14*smoothstep(.4,.94,flakes.r),.0,1.0)*wear;
    ALBEDO=mix(slip*COLOR.rgb*(.902+.133*flakes.b),vec3(.092,.078,.047),rust);
    ROUGHNESS=.28+.163*flakes.r+.18*scratch;
    METALLIC=.109+.65*rust;
    CLEARCOAT=.948-.73*rust;
    CLEARCOAT_ROUGHNESS=.135+.093*polish+.31*rust;
    SPECULAR=.54;
    AO=.94+.06*flakes.g;
}
