// Liquid steel in the two open returns, in the caster's local metres.
shader_type spatial;
render_mode shading_model_pbr, cull_back;
uniform sampler2D oxide : repeat_enable, filter_linear_mipmap;
varying vec3 stream;

void vertex() {
    stream=VERTEX;
    float drop=max(0.0,14.44-stream.y);
    float free_fall=smoothstep(0.0,.72,drop)*smoothstep(5.6,6.48,stream.y);
    float phase=3.1*sqrt(drop+.27)-TIME*6.283185+stream.z*4.6;
    VERTEX.x+=free_fall*(.053*sin(phase)+.023*sin(phase*2.8+stream.x));
    VERTEX.z+=free_fall*(.037*cos(phase*1.55)+.012*sin(phase*3.85));
}

void fragment() {
    // Sample by travel time, not tube UV: surface streaks stretch as they fall.
    float drop=max(0.0,14.44-stream.y);
    float travel=.452*sqrt(drop+.27);
    float u=stream.x*.48+stream.z*.36;
    vec2 st=vec2(u,(travel-TIME)*.25);
    float skin=texture(oxide,st).r;
    float eddy=texture(oxide,st*vec2(3.0,1.4)+.041*skin).g;
    float shard=texture(oxide,st*vec2(6.7,3.6)+.057*eddy).r;
    float crust=smoothstep(.38,.71,.58*skin+.33*eddy+.26*shard);
    float striation=.5+.5*sin(48.*u+6.*eddy+9.*shard);
    float hot=clamp(.92-.89*crust+.31*(striation-.5),0.,1.);
    float rim=1.0-abs(dot(normalize(NORMAL),normalize(CAMERA_POSITION_WORLD-VERTEX)));
    vec3 heat=mix(vec3(.33,.012,.001),vec3(4.26,.65,.016),smoothstep(.08,.71,hot));
    ALBEDO=mix(vec3(.19,.026,.005),vec3(.074,.027,.031),crust);
    ROUGHNESS=.17+.41*crust;
    METALLIC=.16+.38*crust;
    EMISSION=heat*(1.-.67*rim)+vec3(2.3,1.21,.24)*smoothstep(.66,.99,hot);
}
