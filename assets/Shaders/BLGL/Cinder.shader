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
    float phase=(cell.x+cell.y*4.0)/15.0;
    vec2 p=fract(chart)*2.0-1.0;
    vec2 t=p*vec2(2.24,1.45)+vec2(.72,phase*2.71);
    float a=vort(t);
    float b=vort(t*2.36+vec2(-.73*a,a*1.36));
    float c=vort(t*4.16+b);
    float vortices=.53*a+.34*b+.13*c;
    float h=(1.0-length(p*vec2(1.18-.18*p.y,1.081)))+vortices-.62;
    float flux=smoothstep(-.25,.559,h-dissolution*.81);
    float ragged=1.0-smoothstep(.76,.971,length(p));
    float edge=1.0-smoothstep(.016,.24,abs(h-dissolution*.782));
    vec3 col=mix(vec3(.37,.014,.001),vec3(1.26,.277,.015),smoothstep(.019,.376,h));
    col=mix(col,vec3(1.8,1.044,.296),smoothstep(.445,.791,h));
    ALBEDO=col*COLOR.rgb*(.41+.932*flux+edge*.42);
    ALPHA=ragged*flux*COLOR.a*zfade;
}
