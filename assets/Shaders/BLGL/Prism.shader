// Local reflection probes. The source is native HDR ReflectionCapture (sky coverage excluded).
shader_type spatial;
render_mode gbuffer_postprocess;
uniform highp samplerCube archive_radiance : filter_linear_mipmap, repeat_disable;
uniform highp samplerCube foundry_radiance : filter_linear_mipmap, repeat_disable;
uniform highp samplerCube causeway_radiance : filter_linear_mipmap, repeat_disable;
uniform vec4 archive_box=vec4(1.0);
uniform vec4 archive_position=vec4(0.0);
uniform vec4 foundry_box=vec4(1.0);
uniform vec4 foundry_position=vec4(0.0);
uniform vec4 causeway_box=vec4(1.0);
uniform vec4 causeway_position=vec4(0.0);
uniform vec3 bridge_tint=vec3(1.0);
uniform vec3 airlight=vec3(.39,.451,.46);

// Short-range loss of sky visibility around the actual articulated soles.
// Integrate two capsule proxies before lighting, including on the wet bridge.
// Both horizon and height matter: a lifted boot falls away continuously.
uniform vec3 left_heel=vec3(0.);
uniform vec3 left_toe=vec3(0.);
uniform vec3 right_heel=vec3(0.);
uniform vec3 right_toe=vec3(0.);
uniform vec4 footfall=vec4(0.);
float occlusion(vec3 position, vec3 n, vec3 heel, vec3 toe) {
    vec3 span=toe-heel;
    vec3 rel=position-heel;
    float t=clamp(dot(rel,span)/max(dot(span,span),.0001),0.,1.);
    vec3 up=span*t-rel;
    float q=dot(up,up);
    float cosine=clamp(dot(up,n)*inversesqrt(max(q,.0001)),0.,1.);
    float radius=.0091+t*.0017;
    return (1.-smoothstep(.039,.24,q))*cosine*radius/(radius+q);
}

float box_weight(vec4 boxsize,vec3 delta) {
    vec3 d=boxsize.xyz-abs(delta);
    return smoothstep(0.0,boxsize.w,min(min(d.x,d.y),d.z));
}
vec3 parallax_direction(vec3 extent, vec3 delta, vec3 ray) {
    vec3 sg=mix(vec3(-1.0),vec3(1.0),step(vec3(0.0),ray));
    vec3 t=(extent-delta*sg)/max(vec3(.00001),abs(ray));
    return delta+ray*min(min(t.x,t.y),t.z);
}
vec3 specular_factor(float rough,vec3 f0,float nv) {
    // Integrated GGX split sum with Schlick's grazing term.
    vec4 r=rough*vec4(-1.0,-.0275,-.572,.022)+vec4(1.0,.0425,1.04,-.04);
    float a004=min(r.x*r.x,exp2(-9.28*nv))*r.x+r.y;
    vec2 ab=vec2(-1.04,1.04)*a004+r.zw;
    return max(vec3(0.0),f0*ab.x+ab.y);
}
void fragment() {
    if (SHADING_MODEL==SHADING_MODEL_PBR || SHADING_MODEL==SHADING_MODEL_CLEAR_COAT ||
        SHADING_MODEL==SHADING_MODEL_WATER) {
        vec3 eye=normalize(CAMERA_POSITION_WORLD-VERTEX);
        vec3 ray=reflect(-eye,NORMAL);
        float rough=clamp(ROUGHNESS,.025,1.0);
        float lod=rough*8.0;
        vec3 radiance=vec3(0.0);
        vec3 a=VERTEX-archive_position.xyz;
        vec3 b=VERTEX-foundry_position.xyz;
        vec3 c=VERTEX-causeway_position.xyz;
        float wa=box_weight(archive_box,a);
        float wb=box_weight(foundry_box,b);
        float wc=box_weight(causeway_box,c);
        if (wa>0.0) {
            vec3 d=parallax_direction(archive_box.xyz,a,ray);
            radiance+=textureLod(archive_radiance,d,lod).rgb*archive_position.w*wa;
        }
        if (wb>0.0) {
            vec3 d=parallax_direction(foundry_box.xyz,b,ray);
            radiance+=textureLod(foundry_radiance,d,lod).rgb*foundry_position.w*wb;
        }
        if (wc>0.0) {
            vec3 d=parallax_direction(causeway_box.xyz,c,ray);
            radiance+=textureLod(causeway_radiance,d,lod).rgb*causeway_position.w*wc*bridge_tint;
        }
        vec3 base=VERTEX-footfall.xyz;
        float feet=dot(base,base);
        if(footfall.w>.001 && feet<1. && SHADING_MODEL==SHADING_MODEL_PBR) {
            float left=occlusion(VERTEX,NORMAL,left_heel,left_toe);
            float right=occlusion(VERTEX,NORMAL,right_heel,right_toe);
            float diffuse=.18*smoothstep(.25,.86,NORMAL.y)*(1.-smoothstep(0.,.46,feet));
            float contact=(1.-.902*max(left,right))*(1.-diffuse*footfall.w);
            ALBEDO*=contact;
            SPECULAR*=.55+.45*contact;
            radiance*=contact;
        }
        vec3 f0=mix(vec3(.08*SPECULAR),ALBEDO,METALLIC);
        float nv=clamp(dot(NORMAL,eye),.001,1.0);
        EMISSION+=radiance*specular_factor(rough,f0,nv)*(.84-.53*rough);
        // Kilometre-scale sea haze starts beyond the actual playable landmass.
        // The optical path to the crest is shorter than the path at mean tide.
        float radius=length(VERTEX.xz*.001);
        if (radius>1.14 && SHADING_MODEL!=SHADING_MODEL_WATER) {
            float air=smoothstep(1.14,5.2,radius)*.446+.147;
            air*=exp(-.0043*max(0.,VERTEX.y));
            air*=smoothstep(1.14,2.09,radius);
            EMISSION+=airlight*air;
        }
    }
}
