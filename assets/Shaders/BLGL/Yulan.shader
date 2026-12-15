// NerisSkin owns the face. Keep the other panels on their native V7 UVs.
shader_type spatial;
render_mode shading_model_clearcoat, cull_back;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detail_tex : filter_linear_mipmap_anisotropic;
uniform float inlay = 0.;
uniform float twill = 0.;
instance uniform float shutter = 0.; // Same instance layout as Neris.shader.
instance uniform vec2 billow = vec2(0.);
instance uniform vec2 sky_state = vec2(0.);
instance uniform vec4 thread_glow = vec4(0.);
varying float upper_body;
varying float throat;

void vertex() {
    upper_body=smoothstep(.1,.89,VERTEX.y);
    throat=smoothstep(1.34,1.469,VERTEX.y)*(1.-smoothstep(1.47,1.54,VERTEX.y));
    throat*=1.-smoothstep(.055,.079,VERTEX.z);
    if (twill>.5 && COLOR.g>.01) {
        float drop=max(1.166-VERTEX.y,0.);
        float swell=sin(11.*drop-billow.x+13.*VERTEX.x);
        VERTEX.z-=drop*COLOR.g*(.009+.039*billow.y)*swell;
    }
}

void fragment() {
    vec3 cloth=texture(pigment,UV).rgb;
    vec4 packed_tex=texture(detail_tex,UV);
    // The crown and sleeve atlas also contains the ears, forearms and fingers.
    float skin=COLOR.r*smoothstep(.063,.173,cloth.g)*smoothstep(.14,.31,cloth.r);
    // V7 has rectangular colour and gloss patches between the cuff and glove.
    // Retain the relief but bring both sides of the patch to the cheek pigment.
    float forearm=twill*COLOR.b*skin;
    cloth=mix(cloth,vec3(.609,.318,.223),.87*forearm);
    packed_tex.b=mix(packed_tex.b,.5,forearm);
    if (inlay>.5) {
        cloth=pow(COLOR.rgb,vec3(2.2));
        packed_tex=vec4(.5,.5,COLOR.a,UV.x);
        skin=UV.y;
    }
    vec2 xy=packed_tex.rg*2.-1.;
    NORMAL_MAP=vec3(packed_tex.rg,.5+.5*sqrt(max(0.,1.-dot(xy,xy))));
    NORMAL_MAP_DEPTH=mix(.85,.79*.65,skin);
    ALBEDO=cloth*(vec3(1.)+skin*vec3(-.208,-.169,.059));
    AO=1.-.23*throat*skin;
    METALLIC=mix(packed_tex.a,.006,skin);
    ROUGHNESS=mix(clamp(packed_tex.b,.136,.903),.532+.23*(packed_tex.b-.5),skin);
    SPECULAR=mix(.31,.321,skin);
    CLEARCOAT=.13*METALLIC;
    CLEARCOAT_ROUGHNESS=.145;

    // Use the same weather and near-field light as the travel costume.
    float sea=smoothstep(.1,2.6,-VERTEX.y)*(1.-smoothstep(81.,103.,VERTEX.z));
    float clear=(1.-sky_state.x)*(1.-sky_state.y)*(1.-sea);
    float sun=dot(NORMAL,MAIN_LIGHT_DIRECTION);
    float sky=clamp(.65+.47*NORMAL.y-.21*sun*clear,.12,1.);
    sky*=1.-clear*smoothstep(-.3,.61,sun);
    vec3 bounce=mix(vec3(.31,.319,.344),vec3(.28,.291,.325),sky_state.x);
    bounce=mix(bounce,vec3(.227,.287,.341),sea);
    bounce=mix(bounce,vec3(.145,.133,.154),sky_state.y);
    bounce*=mix(vec3(1.),vec3(1.08,1.09,.79),skin);
    EMISSION=ALBEDO*bounce*(sky*AO*AO*(1.-.82*METALLIC)*(1.+.41*skin)*mix(.18,1.,upper_body));
    if (thread_glow.w>0.) {
        vec3 delta=thread_glow.xyz-VERTEX;
        float d2=dot(delta,delta);
        float wrap=clamp(.31+.69*dot(NORMAL,delta)*inversesqrt(d2+.009),0.,1.);
        EMISSION+=ALBEDO*vec3(.313,.155,.048)*thread_glow.w*wrap*(1.-smoothstep(.035,.52,d2));
    }
}
