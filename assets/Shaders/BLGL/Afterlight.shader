// Return stroke runs from the ground up the channel cut by the leader.
shader_type spatial;
render_mode shading_model_unlit, blend_add, depth_draw_never, fog_disabled, cull_disabled;
uniform float intensity=0.0;
uniform float stroke=0.;
varying vec3 channel;
void vertex(){
    float edge=UV.x*2.-1.;
    vec3 right=(INV_VIEW_MATRIX*vec4(1.,0.,0.,0.)).xyz;
    channel=vec3(edge,VERTEX.y/445.,COLOR.r);
    VERTEX+=right*(edge*11.6)-vec3(edge*.01,0.,0.);
}
void fragment() {
    float h=channel.y;
    float leader=smoothstep(-.048,.0,stroke+.136*h-.043*COLOR.b);
    float flash=exp(-abs(stroke-.026*h-.017*COLOR.b)*18.);
    float veil=1.-smoothstep(.48,.978,h);
    float taper=1.-step(.1,COLOR.b)*smoothstep(.54,1.,UV.y);
    float energy=channel.z*(.37+.63*channel.z)*taper*(.76+.27*COLOR.g)*intensity*leader*veil;
    float dx=abs(channel.x);
    float width=.022*channel.z+.009*flash;
    float aa=max(width,.52*fwidth(channel.x));
    float filament=exp(-dx*dx/(aa*aa))*width/aa;
    float halo=(.27*exp(-dx*15.)+.061*exp(-dx*3.2))*(1.-smoothstep(.64,.96,dx));
    vec3 white=mix(vec3(.94,1.93,4.87),vec3(18.4,23.2,28.7),flash);
    ALBEDO=(white*filament+vec3(.67,1.43,4.82)*halo*(.33+1.84*flash))*energy;
    ALPHA=1.;
}
