shader_type spatial;
render_mode shading_model_particle_unlit, blend_add, depth_draw_never, cull_disabled;
uniform highp sampler2D depth_tex : hint_depth_texture;
uniform float softness=.27;

float hash(vec2 cell) {
    vec3 q=fract(vec3(cell.xyx)*vec3(.1087,.1073,.0959));
    q+=dot(q,q.yzx+32.16);
    return fract((q.x+q.y)*q.z);
}
float vort(vec2 p) {
    vec2 i=floor(p),a=fract(p);
    a=a*a*(3.0-2.0*a);
    return mix(mix(hash(i),hash(i+vec2(1,0)),a.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),a.x),a.y);
}

varying float dissolution;
void vertex(){ dissolution=INSTANCE_CUSTOM.x; }
void fragment(){
    float raw_depth=texture(depth_tex,SCREEN_UV).r;
    vec4 scene_view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,raw_depth,1.0);
    float near_view=abs((VIEW_MATRIX*vec4(VERTEX,1.0)).z);
    float zfade=smoothstep(0.,softness,abs(scene_view.z/scene_view.w)-near_view)*smoothstep(.16,1.62,near_view);
    vec2 chart=UV*4.0;
    vec2 cell=floor(chart);
    float phase=(cell.x+cell.y*4.0);
    vec2 p=fract(chart)*2.0-1.0;
    float a=vort(vec2(p.y*4.93,phase*.67));
    float b=vort(vec2(p.y*17.72,phase));
    float c=vort(vec2(p.y*51.17,phase*.24));
    float h=.413*(a-.5)+.211*(b-.5)+.139*(c-.5)+.082*p.y;
    float fork=h+(p.y+.32)*(.495+c*.343);
    float d=min(abs(p.x-h),abs(p.x-fork)+smoothstep(.0,.1,-p.y-.32));
    float line=exp(-d*113.0)+.21*exp(-d*13.6);
    float alpha=(1.0-smoothstep(.41,.952,abs(p.y)))*(1.0-smoothstep(.57,.95,abs(p.x)));
    ALBEDO=COLOR.rgb*(.79+.42*c);
    ALPHA=COLOR.a*alpha*line*(1.0-smoothstep(.31,.82,dissolution))*zfade;
}
