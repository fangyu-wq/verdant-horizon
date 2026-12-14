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
        // Repoussé bronze. Exposed edges, tidal verdigris, pitting and vertical runoff.
        float oxid=smoothstep(.34,.68,.28*rock+.26*patina+.19*jade+.27*worn);
        float pits=clamp(ash+patina*.24+seam*.29*streak,0.0,1.0);
        tint=mix(L(.65,.298,.115),L(.95,.625,.303),worn);
        tint=mix(tint,L(.175,.218,.186),oxid);
        tint=mix(tint,L(.194,.528,.46),salts*oxid);
        tint=mix(tint,L(.086,.127,.167),pits*.74);
        tint*=.68+.62*fleck+.13*streak+.65*scratches;
        height=.51+.15*oxid+.13*fleck-.023*scratches-.135*pits;
        occlusion=.98-.41*pits;
        rough=.29+.35*oxid+.15*fleck-.16*scratches;
        metal=.88-.68*oxid;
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
        // Powder-coated aragonite ceramic over a cast inner frame.
        float chip=smoothstep(.565,.67,.45*patina+.13*streak+.23*worn+.11*fleck+.08*ash);
        float core=smoothstep(.45,.77,chip*fleck+.3*patina);
        tint=mix(L(.725,.734,.71),L(.95,.899,.797),rock);
        tint=mix(tint,L(.487,.32,.228),streak*.27+patina*.19);
        tint=mix(tint,L(.321,.219,.155),chip);
        tint=mix(tint,L(.361,.381,.364),core);
        tint*=.78+.44*fleck+.14*scratches;
        height=.62+.084*n-.132*chip-.024*scratches-.06*ash;
        occlusion=.957-.12*streak-.41*ash;
        rough=.37+.21*streak+.23*chip+.09*worn;
        metal=.07+.68*core;
    }
    emit(tint,1.0,height,occlusion,rough,metal);
}
void compute() { surf(bake_uv()); }
