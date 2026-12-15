shader_type spatial;
render_mode gbuffer_postprocess;
uniform sampler2D cracks : filter_linear_mipmap,repeat_enable;
uniform sampler2D refraction : filter_linear,repeat_enable;
uniform sampler2D understory : filter_linear_mipmap, repeat_disable;
uniform float wetness=0.0;
uniform float rainfall=0.0;
uniform vec2 slope=vec2(.0,.64);
uniform float transmission=0.;
void fragment() {
    // Fine contact and colour coverage outlive the last individually resolvable
    // blades. The height channel prevents colour from staining the deck or animals.
    vec2 site=vec2(.5)+VERTEX.xz*vec2(.0009765625,-.0009765625);
    vec2 dx=dFdx(VERTEX.xz),dy=dFdy(VERTEX.xz);
    float far2=dot(CAMERA_POSITION_WORLD-VERTEX,CAMERA_POSITION_WORLD-VERTEX);
    if(transmission>.001 && VERTEX.y<0. && VERTEX.z<103.) {
        // Integrate only to the visible receiver. The vault roof cuts off skylight.
        vec3 ray=VERTEX-CAMERA_POSITION_WORLD;
        float distance_m=sqrt(far2);
        float reach=min(38.,distance_m);
        ray/=max(.01,distance_m);
        float shaft=0.;
        for(int i=0;i<32;i++) {
            float step_m=(float(i)+.5)*reach/32.;
            vec3 p=CAMERA_POSITION_WORLD+ray*step_m;
            vec2 sun=p.xz-p.y*slope;
            float caustic=textureLod(refraction,sun*.042,0.).a;
            float bars=textureLod(refraction,sun.yx*vec2(.116,.083),0.).a;
            float open=1.-smoothstep(31.,40.,p.z)*(1.-smoothstep(9.,15.,abs(p.x+26.)));
            shaft+=open*caustic*(.36+1.42*bars)*exp(.122*p.y-.039*step_m);
        }
        float fwd=pow(max(0.,dot(ray,normalize(vec3(slope.x,1.,slope.y)))),3.);
        vec2 q=(VERTEX.xz-VERTEX.y*slope)*.078;
        vec4 wave=textureLod(refraction,q,0.);
        float light=wave.r+.31*textureLod(refraction,q.yx*1.72,0.).r;
        float sunlit=smoothstep(-.15,.64,dot(NORMAL,normalize(vec3(slope.x,1.,slope.y))));
        float vent=1.-smoothstep(31.,40.,VERTEX.z)*(1.-smoothstep(9.,15.,abs(VERTEX.x+26.)));
        vec3 bounce=ALBEDO*vec3(.52,1.04,1.19)*sunlit*vent*(.08+1.31*light+.24*wave.a);
        EMISSION+=transmission*(bounce+vec3(.043,.34,.59)*shaft*reach/32.*(.26+1.68*fwd));
    }
    bool meadow=abs(VERTEX.x+26.)<18. && abs(VERTEX.z+218.)<93.;
    if(SHADING_MODEL==SHADING_MODEL_PBR && (far2>1681. || meadow) && METALLIC<.19 &&
       VERTEX.y>.13 && VERTEX.y<166. && max(abs(site.x-.5),abs(site.y-.5))<.5) {
        float metres=sqrt(far2);
        vec4 area=textureLod(understory,site,clamp(log2(metres*.00246),0.,1.7));
        float xy=max(abs(site.x-.5),abs(site.y-.5));
        float floor_error=abs(VERTEX.y-area.a*166.);
        float blend=(1.-smoothstep(.423,.49,xy))*smoothstep(41.,92.,metres);
        if(meadow && metres<92.) {
            float low=(1.-smoothstep(.28,.48,floor_error))*smoothstep(.58,.94,NORMAL.y);
            low*=1.-smoothstep(13.,18.,abs(VERTEX.x+26.));
            low*=1.-smoothstep(84.,93.,abs(VERTEX.z+218.));
            float litter=low*smoothstep(.032,.76,area.r)*(1.-blend);
            ALBEDO*=mix(vec3(1.),vec3(.156,.395,.215),litter);
            SPECULAR*=1.-.43*litter;
        }
        blend*=1.-smoothstep(.49+metres*.0023,1.51+metres*.0074,floor_error);
        float turf=area.g*smoothstep(.08,.63,NORMAL.y)*blend;
        float sedge=smoothstep(.028,.911,area.b)*blend;
        float ao=1.-.558*area.r*blend;
        ALBEDO*=mix(vec3(1.),vec3(.596,.956,.608),turf);
        float crown=clamp(.239+.48*area.b+2.95*ALBEDO.r-.21*area.g,.09,1.23);
        vec3 bank=mix(vec3(.067,.139,.056),vec3(.36,.388,.262),smoothstep(.28,.94,area.b));
        ALBEDO=mix(ALBEDO,bank*crown,sedge*.91);
        ALBEDO*=ao;
        SPECULAR*=.65+.35*ao;
    }
    float wet=wetness*RAIN_EXPOSURE*smoothstep(-.14,.65,VERTEX.y);
    // Below the mountain rain cannot reach the vault.
    wet*=1.0-(1.0-smoothstep(31.0,37.0,length(VERTEX.xz-vec2(-26.0,204.0))))*(1.0-smoothstep(26.0,48.0,VERTEX.y));
    if(wet>0.0) {
        float up=smoothstep(.25,.85,NORMAL.y);
        vec2 p=VERTEX.xz;
        float pool=textureGrad(cracks,p*.0231,dx*.0231,dy*.0231).r*.77+textureGrad(cracks,p.yx*.136,dx.yx*.136,dy.yx*.136).r*.23;
        float mask=smoothstep(.35,.54,pool+wet*.21)*smoothstep(.86,.994,NORMAL.y)*wet;
        // Waxy leaves hold droplets. They cannot sustain a planar puddle.
        float skin=SHADING_MODEL==SHADING_MODEL_PBR_BACKLIGHT?1.0:0.0;
        // NerisWeave has a low dielectric F0 (0.08 * 0.266) and a
        // rough warp. Uncoated texels arrive as regular PBR. Exclude
        // backlit leaves, glazed plates and stone from this response.
        float weave=1.0-smoothstep(.009,.022,abs(SPECULAR-.266));
        float fabric=SHADING_MODEL==SHADING_MODEL_PBR?
            weave*smoothstep(.543,.641,ROUGHNESS):0.0;
        mask*=(1.0-skin)*(1.0-fabric);
        float damp=wet*(.18+.82*up)*(1.0-.72*skin);
        float gloss=damp*(1.0-.93*fabric);
        ALBEDO*=1.0-damp*(.34-.08*fabric);
        ROUGHNESS=mix(ROUGHNESS,min(.29,ROUGHNESS*.68),gloss);
        ROUGHNESS=mix(ROUGHNESS,.051,mask);
        SPECULAR=mix(SPECULAR,.62,gloss);
        vec2 wave=textureLod(refraction,p*.16,0.0).gb*2.0-1.0;
        vec3 water_normal=normalize(vec3(wave.x*.22*rainfall,1.0,wave.y*.22*rainfall));
        NORMAL=normalize(mix(NORMAL,water_normal,mask*.93));
    }
}
