// Liquid steel in the two open returns, in the caster's local metres.
shader_type spatial;
render_mode shading_model_pbr, cull_back;
uniform sampler2D oxide : repeat_enable, filter_linear_mipmap;
varying vec3 stream;

void vertex() {
    stream=VERTEX;
    float drop=max(0.0,14.44-stream.y);
    float free_fall=smoothstep(0.0,.72,drop)*smoothstep(5.6,6.48,stream.y);
    float phase=3.1*sqrt(drop+.27)-TIME*6.2+stream.z*4.6;
    VERTEX.x+=free_fall*(.033*sin(phase)+.019*sin(phase*2.79+stream.x));
}

void fragment() {
    // Sample by travel time, not tube UV: surface streaks stretch as they fall.
    float drop=max(0.0,14.44-stream.y);
    float travel=.452*sqrt(drop+.27);
    float u=stream.x*.48+stream.z*.36;
    vec2 st=vec2(u,(travel-TIME)*.24);
    float skin=texture(oxide,st).r;
    float eddy=texture(oxide,st*vec2(3.0,1.36)+.041*skin).g;
    float hot=smoothstep(.14,.79,.63*skin+.57*eddy);
    float rim=1.0-abs(dot(normalize(NORMAL),normalize(CAMERA_POSITION_WORLD-VERTEX)));
    vec3 heat=mix(vec3(1.31,.057,.006),vec3(6.2,1.72,.143),hot);
    ALBEDO=vec3(.19,.026,.005);
    ROUGHNESS=.22;
    METALLIC=.19;
    EMISSION=heat*(1.-.47*rim)+vec3(1.75,.88,.24)*smoothstep(.84,1.,hot);
}
