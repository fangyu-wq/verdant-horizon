// A dark refracted crescent, a reflected sky and the small caustic on the far wall.
shader_type spatial;
render_mode shading_model_particle_unlit, blend_mix, depth_draw_never, cull_disabled;
uniform highp sampler2D depth_tex : hint_depth_texture;
void fragment() {
    float raw=texture(depth_tex,SCREEN_UV).r;
    vec4 scene=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
    float eye=abs((VIEW_MATRIX*vec4(VERTEX,1.)).z);
    float soft=smoothstep(.0,.068,abs(scene.z/scene.w)-eye)*smoothstep(.42,1.53,eye);
    float wobble=dot(VERTEX,vec3(4.7,-2.2,3.8))+TIME*6.283185;
    vec2 p=(UV*2.-1.)*vec2(1.,1.13+.127*cos(wobble));
    p.x+=.059*sin(3.*p.y+wobble);
    float radius=length(p);
    float aa=clamp(fwidth(radius)*.68,.012,.32);
    float outer=1.-smoothstep(.796-aa,.796+aa,radius);
    float rim=smoothstep(.61-aa,.787,radius);
    float band=1.-smoothstep(.053,.16+aa,abs(radius-.623));
    vec2 glint=p-vec2(-.31,-.47);
    float flash=exp(-33.*dot(glint,glint));
    float moon=smoothstep(.18,.68,p.y+.28*p.x)*band;
    float sky=smoothstep(.18,.68,-p.y-.26*p.x);
    vec3 env=vec3(.029,.124,.164)+COLOR.rgb*(rim*.73+sky*sky*.73+moon*.83+3.9*flash);
    ALBEDO=env;
    ALPHA=outer*min(1.,.045+.46*band+.44*rim+.39*sky+flash)*COLOR.a*soft;
}
