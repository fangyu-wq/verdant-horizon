// Near-field occlusion that the cascade bias cannot resolve. Clip a short
// swept capsule to the visible surface in the same depth buffer as the boots.
shader_type spatial;
render_mode shading_model_unlit, blend_mix, cull_back, depth_draw_never, fog_disabled;
uniform highp sampler2D depth_tex : hint_depth_texture;
instance uniform vec3 heel = vec3(0.0);
instance uniform vec3 ball = vec3(0.0);
void fragment() {
    float raw=texture(depth_tex,SCREEN_UV).r;
    vec4 v=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,raw,1.0);
    float z=abs(v.z/v.w);
    float entry=abs((VIEW_MATRIX*vec4(VERTEX,1.)).z);
    vec3 p=CAMERA_POSITION_WORLD+(VERTEX-CAMERA_POSITION_WORLD)*(z/max(.0001,entry));
    vec3 span=ball-heel;
    float t=clamp(dot(p-heel,span)/max(.0001,dot(span,span)),0.,1.);
    vec3 d=mix(heel,ball,t)-p;
    float h=d.y;
    float dist=length(d.xz);
    float width=.041+.013*t;
    float horizon=smoothstep(.002,.021,h)*(1.-smoothstep(.044,.191,h));
    float contact=1.-smoothstep(width*.74,width+.041+max(h-.032,0.)*.27,dist);
    float spread=1.-smoothstep(.012,.178,dist);
    float shade=horizon*(contact*.751+spread*spread*.201);
    ALBEDO=vec3(.003,.002,.003);
    ALPHA=shade;
}
