// The chart, the revolving optic and its three short replies share one six-second loop.
shader_type spatial;
render_mode shading_model_clearcoat, cull_back;
uniform float cycle=0.;
varying vec3 local_lens;
void vertex() {
    local_lens=VERTEX;
}
void fragment() {
    float y=local_lens.y;
    float a=atan(local_lens.x,local_lens.z);
    float aperture=cos(2.*a-6.2831853*cycle);
    float front=clamp(dot(NORMAL,VIEW),0.,1.);
    float rim=pow(1.-front,3.);
    float tooth=abs(fract(y/.078+.5)-.5);
    float glint=exp(-tooth*24.)*(.35+.65*front);
    float shutter=.34+.66*pow(.5+.5*aperture,6.);
    float reply=0.;
    for(int i=0;i<3;i++) {
        float t=fract(cycle-float(i)*.09);
        reply+=smoothstep(0.,.009,t)*(1.-smoothstep(.038,.07,t));
    }
    float core=exp(-9.*y*y)*(.39+1.2*front*front+glint);
    vec3 fire=mix(vec3(1.,.209,.025),vec3(1.,.79,.38),front*front);
    ALBEDO=vec3(.126,.056,.018);
    EMISSION=fire*core*(.54+shutter+3.42*reply)+vec3(.18,.59,.71)*rim+glint*vec3(.53,.27,.076);
    METALLIC=.11;
    ROUGHNESS=.112;
    CLEARCOAT=1.;
    CLEARCOAT_ROUGHNESS=.073;
}
