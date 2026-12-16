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
    vec2 shear=vec2(sin(VERTEX.z*4.+phase*3.1),cos(VERTEX.x*3.41-phase*2.8));
    vec2 t=p*vec2(2.24,1.45)+vec2(.72,phase*2.71)+.14*shear;
    float a=vort(t);
    float b=vort(t*2.36+vec2(-.73*a,a*1.36));
    float c=vort(t*4.16+b);
    vec2 curl=t+vec2(b-.5,a-.5)*.62;
    float fine=vort(curl*8.75+vec2(c,a))*.66+vort(curl*19.1-c)*.34;
    float vortices=.39*a+.31*b+.18*c+.12*fine;
    float h=1.-length(p*vec2(1.18-.18*p.y,1.081))+1.42*vortices-.929;
    float flux=smoothstep(.015,.33,h-dissolution*.68);
    float ragged=1.0-smoothstep(.76,.971,length(p));
    float heat=h+.28*fine-.84*dissolution-.16*c;
    vec3 col=mix(vec3(.52,.018,.002),vec3(2.18,.32,.012),smoothstep(.13,.61,heat));
    col=mix(col,vec3(3.21,1.17,.19),smoothstep(.58,.98,heat));
    float fold=exp(-abs(heat-.34)*14.)*smoothstep(.23,.71,fine);
    float flame=ragged*flux*COLOR.a*zfade;
    ALBEDO=(col*(.21+.68*fine)+vec3(.72,.109,.004)*fold)*COLOR.rgb;
    ALPHA=clamp(flame,0.,1.);
}
