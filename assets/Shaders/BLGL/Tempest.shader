// Westerly. The rising cells and sheared anvil share a periodic RG16F field.
shader_type cloud;
render_mode ms_octaves_2;
uniform sampler2D pattern_map : repeat_enable, filter_linear;
uniform sampler3D shape_map : repeat_enable, filter_linear;
uniform sampler2D profile_map : repeat_enable, filter_linear;
uniform float coverage = -0.14;
uniform float storm = 0.0;
uniform float inversion = 0.0;
uniform float lightning = 0.0;
uniform vec3 arc_origin=vec3(0.);
uniform float calendar = 0.0;
uniform float darkness = 0.0;
uniform float dusk = 1.0;
void cloud() {
    float h=CLOUD_NORMALIZED_ALTITUDE;
    vec2 drift=calendar*vec2(.00032,.00016)*(1.0+1.18*storm);
    vec3 p=WORLD_POSITION.xzy/117000.0;
    p.xy-=drift;
    vec3 climate=texture(pattern_map,p.xy+vec2(.21,.68)).rgb;
    float size=max(max(climate.r,climate.g),climate.b);
    float weather=mix(size,.83,storm*.67);
    weather=mix(weather,max(weather,.87),inversion);
    bool inside=h>.013 && h<.98;
    CONSERVATIVE_DENSITY=inside?weather:0.0;
    PHASE_G=.762;
    PHASE_G2=-.12;
    PHASE_BLEND=.69;
    MS_CONTRIBUTION=.61;
    MS_OCCLUSION=.39;
    MS_ECCENTRICITY=.19;
    float air=smoothstep(.04,.63,h);
    vec3 fair=mix(vec3(.64,.69,.81),vec3(.994,.996,.999),air);
    vec3 sunset=mix(vec3(.53,.435,.45),vec3(1.0,.825,.69),air);
    vec3 squall=mix(vec3(.181,.275,.396),vec3(.638,.775,.914),air);
    ALBEDO=mix(mix(fair,sunset,dusk),squall,storm*.94);
    EXTINCTION=0.0;
    EMISSION=vec3(0.0);
    if (inside) {
        // Sample a shared humidity column, then bias stratus, cumulus and cirrus
        // by their own weights. Avoid three dependent texture reads per step.
        float humidity=clamp(dot(climate,vec3(.49,.34,.17)),.003,.997);
        vec3 deck=texture(profile_map,vec2(h,humidity)).rgb;
        vec3 levels=deck+(climate-vec3(humidity))*vec3(.153,.172,.038);
        float ceiling=max(max(levels.r,levels.g),levels.b)-.501;
        vec3 detail=texture(shape_map,p*vec3(65.0,65.0,83.0)+vec3(drift*21.0,.15)).rgb;
        // Advect the upper deck with vertical wind shear. Sample the two octaves
        // independently, then carve the fine cellular edges out of the larger body.
        float shear=(h-.31)*(.54+.32*storm);
        vec3 uvw=p*vec3(8.2,8.5,14.4)+vec3(.597,.549,.174)+shear*vec3(.091,.072,.048);
        float border=(detail.r-.539)*.82+(detail.g-.5)*.41;
        vec2 cell_noise=texture(shape_map,uvw).rg;
        float n=cell_noise.g;
        float shape=mix(ceiling,.198-abs(h-.36)*1.029,storm*.60);
        float leeward=(cell_noise.x-.53)*.4+(climate.g-.5)*.1;
        shape+=leeward*(.51+.54*storm);
        float den=(shape+(n-.49+coverage)*.969+border*.428)*weather;
        float lace=clamp(1.-(den+.035)*5.,0.,1.);
        ALBEDO=mix(ALBEDO,vec3(1.,.816,.605),lace*dusk*.535*(1.-storm));
        if (inversion>.01) {
            // An orographic roll cloud, disintegrating over the warm water of the bay.
            vec3 at=WORLD_POSITION.xzy;
            vec3 q=at*.00163+vec3(.617,.63,.05)+vec3(drift*.93,0.0);
            vec3 g=texture(shape_map,q*.42).rgb;
            vec3 r=texture(shape_map,q*1.97+g*.14).rgb;
            vec3 puffs=texture(shape_map,q*5.23+r*.12).rgb;
            float erosion=(r.r-.6)*.49+(r.g-.48)*.36+(puffs.r-.61)*.33;
            float top=.44+(g.r-.55)*.67+.082*sin(at.x*.015+at.y*.012)+erosion*.41;
            float cushion=.15+erosion*.165+(g.g-.56)*.21;
            float cell=(cushion-abs(h-top))*8.6;
            float ridge=1.-smoothstep(-838.,-361.,at.y+68.*sin(at.x*.023)+erosion*148.);
            float wisps=smoothstep(35.,245.,length((WORLD_POSITION-CAMERA_POSITION)*.001)*1000.);
            float distance_field=length(at.xy*.001)*1000.;
            float shelf=smoothstep(1330.,2590.,distance_field+293.*(g.g-.33));
            float far_bank=smoothstep(.024,.158,h)*(1.-smoothstep(.57,.874,h+erosion*.87+(g.g-.45)*.39));
            float shelf_top=.46+1.126*max(0.,g.r+r.r*.52+erosion-.61);
            float edge_fog=far_bank*shelf*shelf_top*1.764;
            // Ragged upper veil on the seaward side of the caldera.
            float width=1.-smoothstep(-464.,-65.,at.y);
            float knuckle=.072-abs(h-.627+(g.r-.65)*.238+erosion*.51);
            float tufts=max(knuckle,0.)*width*smoothstep(.42,.69,r.r+g.g*.27);
            float apron=.78*smoothstep(1120.,1980.,distance_field)*far_bank;
            den=mix(den,(max(cell,0.)*ridge*2.63+max(den,0.)*.28+edge_fog+apron+tufts*9.1)*wisps,inversion);
            ALBEDO=mix(ALBEDO,mix(vec3(.62,.63,.76),vec3(1.,.955,.91),smoothstep(.32,.84,h)),inversion);
        }
        den*=smoothstep(.013,.11,h)*(1.0-smoothstep(mix(.6,.81,inversion),.98,h));
        EXTINCTION=clamp(den*mix(.0052,.008,storm),0.0,.05);
        vec2 cell=(WORLD_POSITION.xz-arc_origin.xz)*.00063;
        float d2=dot(cell,cell);
        float arc=(exp(-d2*2.9)+.17*exp(-d2*.23))*lightning*(.29+detail.r);
        arc*=1.-smoothstep(.14,.69,h);
        vec3 edges=vec3(1.0,.41,.118)*(.098+.563*lace)*(dusk+.27*dusk*dusk)*(.97-h)*(1.0-darkness)*(1.-storm);
        EMISSION=(vec3(1.03,1.99,4.61)*arc+max(edges,vec3(0.0))+vec3(.006,.012,.031)*darkness)*EXTINCTION;
    }
}
