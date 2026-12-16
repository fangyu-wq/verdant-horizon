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
    float a=vort(vec2(p.y*3.17+1.36,phase*.39));
    float b=vort(vec2(p.y*11.72,phase*.78));
    float c=vort(vec2(p.y*35.17,phase*.21));
    float h=.46*(a-.5)+.133*(b-.5)+.039*(c-.5)+.093*p.y;
    float fork=h+max(0.,p.y+.29)*(.51+.38*vort(vec2(p.y*8.22,phase+6.4)));
    float spur=h-max(0.,.27-p.y)*(.35+.61*vort(vec2(p.y*5.8+3.2,phase)));
    float d=abs(p.x-h);
    float filaments=min(abs(p.x-fork)+.058*(1.-smoothstep(-.29,-.18,p.y)),
                        abs(p.x-spur)+.058*smoothstep(.16,.27,p.y));
    float width=clamp(.46*fwidth(p.x),.004,.086);
    float line=exp(-d/width)*(.007/width)+.16*exp(-d*21.);
    float branches=exp(-filaments/width)*(.004/width);
    float ion=exp(-abs(p.y+.84-3.7*dissolution)*14.);
    float alpha=(1.-smoothstep(.35,.951,abs(p.y)))*(1.-smoothstep(.59,.92,abs(p.x)));
    ALBEDO=mix(COLOR.rgb,vec3(4.8,6.8,8.1),.49*ion)*(.45+.47*c);
    ALPHA=COLOR.a*alpha*(line+branches+ion*line)*(1.-smoothstep(.25,.78,dissolution))*zfade;
}
