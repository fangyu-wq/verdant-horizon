// V6 skin, amber eyes and V7 costume each use their own UVs and PBR maps.
shader_type spatial;
render_mode shading_model_clearcoat, cull_back;
#include "Lustre.shaderinc"
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detail_tex : filter_linear_mipmap_anisotropic;
uniform float inlay = 0.;
uniform float twill = 0.;
uniform float portrait = 0.;
uniform float iris = 0.;
uniform float crown = 0.;
uniform float plait = 0.;
instance uniform float shutter = 0.; // Same instance layout as Neris.shader.
instance uniform vec2 billow = vec2(0.);
instance uniform vec2 sky_state = vec2(0.);
instance uniform vec4 thread_glow = vec4(0.);
varying float upper_body;
varying float throat;
varying float pinna;

void vertex() {
    upper_body=smoothstep(.1,.89,VERTEX.y);
    throat=smoothstep(1.34,1.469,VERTEX.y)*(1.-smoothstep(1.47,1.54,VERTEX.y));
    throat*=1.-smoothstep(.055,.079,VERTEX.z);
    pinna=crown*smoothstep(.061,.079,abs(VERTEX.x))*(1.-smoothstep(.036,.068,VERTEX.z));
    // The lashes and upper lids follow the same arc over the cornea.
    float lid=(portrait*COLOR.g+inlay*UV.y)*shutter;
    VERTEX.y-=.010*lid;
    VERTEX.z+=.003*lid*(1.-shutter)-.0035*iris*smoothstep(.4,1.,shutter);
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
    float skin=max(portrait,COLOR.r*smoothstep(.063,.173,cloth.g)*smoothstep(.14,.31,cloth.r));
    // V7 has rectangular colour and gloss patches between the cuff and glove.
    // Retain the relief but bring both sides of the patch to the cheek pigment.
    float forearm=twill*COLOR.b*skin;
    cloth=mix(cloth,vec3(.609,.318,.223),.87*forearm);
    packed_tex.b=mix(packed_tex.b,.5,forearm);
    if (inlay>.5) {
        cloth=pow(COLOR.rgb,vec3(2.2));
        packed_tex=vec4(.5,.5,COLOR.a,UV.x);
        skin=0.;
    }
    vec3 eye=normalize(CAMERA_POSITION_WORLD-VERTEX);
    float sun=dot(NORMAL,MAIN_LIGHT_DIRECTION);
    float rim=1.-clamp(dot(eye,NORMAL),0.,1.);
    float back=smoothstep(-.1,.82,-dot(eye,MAIN_LIGHT_DIRECTION));
    float shade=COLOR.b*(1.-twill)*skin;
    float lip=0.;
    float blush=0.;
    float oil=0.;
    if (portrait>.5) {
        // Keep the colour boundary on the actual lip texture, not the UV ellipse.
        vec2 mouth=(UV-vec2(.5,.759))*vec2(6.65,14.6);
        lip=(1.-smoothstep(.7,1.25,dot(mouth,mouth)))*smoothstep(.55,.70,1.-cloth.g/max(.01,cloth.r));
        vec2 cheek=vec2(abs(UV.x-.5)-.196,UV.y-.51)*vec2(7.5,9.3);
        blush=exp(-dot(cheek,cheek));
        float bridge=1.-smoothstep(.035,.145,abs(UV.x-.5));
        float forehead=1.-smoothstep(.18,.36,UV.y);
        oil=(1.-smoothstep(.23,.48,packed_tex.b))*smoothstep(.17,.38,cloth.r);
        oil*=mix(.24,1.,max(bridge,forehead))*(1.-lip);
    }
    vec2 xy=packed_tex.rg*2.-1.;
    NORMAL_MAP=vec3(packed_tex.rg,.5+.5*sqrt(max(0.,1.-dot(xy,xy))));
    NORMAL_MAP_DEPTH=mix(.85,.275+.30*smoothstep(.03,.49,abs(sun))+.11*lip,skin);
    ALBEDO=cloth*(vec3(1.)+skin*vec3(-.266,-.174,.26));
    ALBEDO*=vec3(1.)+vec3(.041,-.031,.008)*blush-vec3(.22,.31,.34)*shade;
    // Shade the iris under the upper lid without losing the corneal highlight.
    ALBEDO*=mix(1.,.46+.40*smoothstep(.43,.57,UV.y),iris);
    AO=(1.-.23*throat*skin)*(1.-.69*shade-.48*iris*COLOR.b);
    METALLIC=packed_tex.a*(1.-skin);
    float sebum=clamp(.563+.34*(packed_tex.b-.5)-.047*oil-.072*lip+.11*shade+.15*back*rim*rim,.38,.76);
    ROUGHNESS=mix(clamp(packed_tex.b,.136,.903),sebum,skin);
    SPECULAR=mix(.31,.263+.047*oil+.065*lip-.11*shade,skin);
    CLEARCOAT=.13*METALLIC+.19*iris+.039*lip;
    CLEARCOAT_ROUGHNESS=.145+.21*lip;

    // Use the same weather and near-field light as the travel costume.
    float sea=smoothstep(.1,2.6,-VERTEX.y)*(1.-smoothstep(81.,103.,VERTEX.z));
    float clear=(1.-sky_state.x)*(1.-sky_state.y)*(1.-sea);
    float sky=clamp(.65+.47*NORMAL.y-.21*sun*clear,.12,1.);
    sky*=1.-clear*smoothstep(-.3,.61,sun);
    vec3 bounce=mix(vec3(.31,.319,.344),vec3(.28,.291,.325),sky_state.x);
    bounce=mix(bounce,vec3(.227,.287,.341),sea);
    bounce=mix(bounce,vec3(.145,.133,.154),sky_state.y);
    bounce*=mix(vec3(1.),vec3(1.15,1.16,.85),skin);
    EMISSION=ALBEDO*bounce*(sky*AO*AO*(1.-.82*METALLIC)*(1.+.41*skin)*mix(.18,1.,upper_body));
    if (skin>0.) {
        // A wider red return across the terminator, strongest through a thin ear.
        float wrap=exp(-8.*(sun+.065)*(sun+.065));
        float through=pinna*back*smoothstep(-.36,.45,-sun);
        vec3 warmth=vec3(.172,.086,.057)*wrap+vec3(.29,.076,.03)*through;
        EMISSION+=ALBEDO*warmth*skin*AO*clear;
        float fuzz=rim*rim*rim*smoothstep(-.26,.47,sun)*(.3+.7*back)*clear;
        EMISSION+=bounce*vec3(.26,.21,.17)*fuzz*skin*AO*AO;
        // Only the upward-facing facets catch the sky on the shaded side.
        vec3 micro=normalize(NORMAL+.47*(TANGENT*xy.x+BINORMAL*xy.y));
        float sheen=smoothstep(.07,.78,reflect(-eye,micro).y)*sky;
        EMISSION+=bounce*sheen*AO*AO*skin*(.016+.045*oil+.074*lip+.024*blush);
    }
    // Exclude exposed skin and the jade tie from the scalp's silk response.
    float locks=crown*(1.-smoothstep(.02,.065,max(cloth.r,cloth.g*1.6)));
    locks*=1.-smoothstep(.003,.017,cloth.g-cloth.r);
    if (locks+plait>0.) {
        float ribbon=plait*COLOR.b;
        float value=mix(clamp(5.4*sqrt(cloth.r)+.53*xy.x,.08,1.),COLOR.g,ribbon);
        vec3 ink=vec3(.005,.0036,.0035)+vec3(.061,.043,.034)*value*value;
        ink=mix(ink,vec3(.019,.012,.01)*(.6+value),ribbon);
        float hair=max(locks,plait);
        vec2 comb=COLOR.ga*2.-1.;
        vec3 strand=mix(BINORMAL,TANGENT*comb.x+BINORMAL*comb.y,crown);
        float strength=dot(strand,strand);
        strand*=inversesqrt(strength+.001);
        // At grazing angles the visible sides of the fibres face the viewer,
        // not the flat edge of the underlying clump.
        vec3 side=eye-strand*dot(strand,eye);
        NORMAL=normalize(NORMAL+(.26+.47*back)*hair*rim*side);
        float cover=1.-.65*locks*COLOR.b;
        ALBEDO=mix(ALBEDO,ink*cover,hair);
        ROUGHNESS=mix(ROUGHNESS,.72-.105*value+.12*back*rim,hair);
        SPECULAR=mix(SPECULAR,.12+.066*value,hair);
        NORMAL_MAP_DEPTH=mix(NORMAL_MAP_DEPTH,.44*(1.-ribbon),hair);
        vec3 shine=silk_return(NORMAL,strand,eye,MAIN_LIGHT_DIRECTION,MAIN_LIGHT_COLOR,value);
        float scatter=mix(.32,.82,smoothstep(.02,.62,strength));
        EMISSION=mix(EMISSION,cover*(ink*bounce+shine*scatter*(.54+.46*clear)),hair);
    }
    if (iris>.5) {
        float catchlight=1.-smoothstep(.006,.028+.01*sky_state.x,length(UV-vec2(.458,.465)));
        EMISSION+=vec3(.97,.94,.88)*catchlight*(.24+.65*clear+.14*sky_state.x)*(1.-shutter);
    }
    if (thread_glow.w>0.) {
        vec3 delta=thread_glow.xyz-VERTEX;
        float d2=dot(delta,delta);
        float wrap=clamp(.31+.69*dot(NORMAL,delta)*inversesqrt(d2+.009),0.,1.);
        EMISSION+=ALBEDO*vec3(.313,.155,.048)*thread_glow.w*wrap*(1.-smoothstep(.035,.52,d2));
    }
}
