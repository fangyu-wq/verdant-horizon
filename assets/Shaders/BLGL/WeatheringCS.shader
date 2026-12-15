// All UV periods are integral. Bake once per alloy in GPU memory, including height-derived normals.
shader_type compute;
render_mode flow_control_prefer;
workgroup_size(8,8,1);
#include "res://urhox-libs/Rendering/TextureBaker/Shaders/Bake.shaderinc"

void surf(vec2 uv) {
    float fleck=fbm(uv,vec2(196.0),3,19.0);
    float rock=fbm(uv,vec2(5.0),5,4.0);
    float worn=fbm(uv,vec2(27.0),4,6.0);
    float jade=fbm(uv,vec2(83.0,7.0),4,2.0);
    vec2 warp=(vec2(rock,worn)-.5)*vec2(.12,.094);
    vec4 plates=vor((uv+warp)*vec2(7.0,12.0),vec2(7.0,12.0),15.0);
    float seam=1.0-smoothstep(.003,.043,plates.y-plates.x);
    float ash=1.0-smoothstep(.23,.39,fleck);
    float patina=rustMask(uv+warp*.35,vec2(6.0,4.0),.49,7.0);
    float salts=smoothstep(.50,.67,rock*.47+worn*.28+jade*.25+ash*.18);
    float streak=smoothstep(.475,.68,.47*jade+.36*worn+.17*fleck);
    float scratches=scr(uv,14.0,26.0,.012,.55,1.41,.72);
    float n=rock*.23+worn*.37+fleck*.4;
    vec3 tint;
    float height;
    float rough;
    float metal;
    float occlusion;
    if (bake_params.x<.5) {
        // Columnar basalt. Salt bloom, dark fissures and tide-polished faces.
        float crust=smoothstep(.45,.72,jade*.21+worn*.3+rock*.49);
        float glaze=smoothstep(.35,.71,rock-worn*.13);
        tint=mix(L(.216,.257,.286),L(.471,.417,.331),crust);
        tint=mix(tint,L(.188,.317,.243),patina*.65);
        tint=mix(tint,L(.536,.542,.496),salts*.56);
        tint*= (.47+1.04*n+.20*plates.z)*(1.0-seam*.53)*(1.0-.47*ash);
        height=.23+.41*n+.16*plates.z+.14*crust-.14*seam-.09*ash;
        occlusion=.82+.21*worn-.33*seam-.25*ash;
        rough=.86-.23*glaze+.09*fleck;
        metal=.034;
    } else if (bake_params.x<1.5) {
        // Brown cuprite surrounds the thicker, porous green deposits. Scores
        // through the thin film expose conductive, polished metal again.
        float film=.29*patina+.28*rock+.18*jade+.15*worn+.10*fleck-.21*scratches;
        float oxide=smoothstep(.313,.498,film);
        float scale=smoothstep(.45,.614,film);
        float pits=scale*smoothstep(.43,.69,ash+.22*streak);
        float brush=fbm(uv,vec2(9.,328.),2,32.);
        tint=mix(L(.58,.328,.18),L(.952,.742,.514),worn*.76+brush*.24);
        tint=mix(tint,L(.399,.252,.178),oxide*.89);
        tint=mix(tint,mix(L(.095,.236,.246),L(.38,.622,.567),salts),scale);
        tint*=.81+.38*fleck+.37*scratches-.32*pits;
        height=.46+.008*brush+.048*oxide+.108*scale+(.016+.039*scale)*fleck-.088*pits-.041*scratches;
        occlusion=.986-.27*pits-.07*scale;
        rough=.282+.065*brush+.19*oxide+.23*scale+.09*pits-.098*scratches;
        metal=.94-.54*oxide-.37*scale;
    } else if (bake_params.x<2.5) {
        // Volcanic glass in the melting vault, pale fractures and trapped threads of copper.
        float vein=seam*smoothstep(.48,.56,worn*.38+.62*rock);
        float band=sin(3.14159265*2.0*(uv.y*12.0+rock*2.74+worn*.43))*.5+.5;
        tint=mix(L(.087,.114,.145),L(.255,.293,.349),n*.53+band*.12+plates.z*.28);
        tint=mix(tint,L(.582,.394,.182),vein*.83);
        tint*=.83+fleck*.34+scratches*.6;
        height=.435+.041*band+.065*n+.075*plates.z-.042*seam-.026*scratches;
        occlusion=.954-.21*seam;
        rough=.145+.15*plates.w+.1*worn+.061*band;
        metal=.32+.25*plates.z;
    } else {
        // Salt collects in hairline cracks before the coat breaks through.
        float stress=.38*patina+.26*rock+.19*worn+.1*streak+.07*fleck;
        float split=seam*smoothstep(.43,.66,stress);
        float chip=smoothstep(.678,.767,stress+.088*split+.029*ash);
        float core=smoothstep(.735,.801,stress+.086*split);
        float leak=streak*smoothstep(.24,.58,stress);
        tint=mix(L(.711,.736,.707),L(.957,.899,.781),rock);
        tint=mix(tint,L(.549,.44,.321),.29*leak+.18*patina);
        tint=mix(tint,L(.613,.449,.304),chip);
        tint=mix(tint,L(.394,.408,.403),core);
        tint*=.898+.204*fleck+.128*scratches-.38*split;
        height=.62+.063*n-.12*chip-.085*split-.033*scratches-.018*ash;
        occlusion=.985-.14*split-.12*chip-.08*ash;
        rough=.325+.13*worn+.13*leak+.28*chip-.16*core;
        metal=.034+.72*core;
    }
    emit(tint,1.0,height,occlusion,rough,metal);
}
void compute() { surf(bake_uv()); }
