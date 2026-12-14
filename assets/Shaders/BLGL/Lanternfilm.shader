shader_type spatial;
render_mode shading_model_unlit,cull_disabled;
uniform sampler2D images : source_color, filter_linear, repeat_disable;
uniform vec2 offset=vec2(0.0);
uniform float single_frame=0.0;
uniform float cycle=0.0;
uniform float iris=1.0;
void fragment(){
    vec2 chart=(offset+clamp(UV,vec2(.0014,.002),vec2(.9986,.998)))/vec2(5.,6.);
    if (single_frame>.5) chart=UV;
    vec3 pigment=texture(images,chart).rgb;
    float line=.943+.057*sin(UV.y*1091.0+cycle*6.28);
    float fringe=smoothstep(.57,.99,cos(UV.y*6.283-cycle*6.283));
    ALBEDO=(pigment*line*1.9+vec3(.002,.024,.051)*(1.0+fringe))*iris;
}
