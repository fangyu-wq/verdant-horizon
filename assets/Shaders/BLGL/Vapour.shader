shader_type spatial;
render_mode shading_model_particle_unlit, blend_mix, depth_draw_never, cull_disabled;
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

varying float threshold;
void vertex(){ threshold=INSTANCE_CUSTOM.x; }
void fragment(){
    float raw_depth=texture(depth_tex,SCREEN_UV).r;
    vec4 scene_view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,raw_depth,1.0);
    float near_view=abs((VIEW_MATRIX*vec4(VERTEX,1.0)).z);
    float zfade=smoothstep(0.,softness,abs(scene_view.z/scene_view.w)-near_view)*smoothstep(.16,1.62,near_view);
    vec2 chart=UV*4.0;
    vec2 p=fract(chart)*2.0-1.0;
    float s=(floor(chart.x)+floor(chart.y)*4.0)*.082;
    vec2 w=p*2.0+vec2(s*.47,s*1.41);
    vec2 shear=vec2(vort(w+3.61),vort(w.yx-2.38))-.5;
    w+=shear*.73;
    float n=vort(w)*.42+.29*vort(w*2.46)+.17*vort(w*6.31)+.085*vort(w*13.7)+.035*vort(w*28.9);
    float density=1.49*n+.76*(1.-length(p))-threshold*.51;
    float f=smoothstep(.64,1.23,density);
    float rim=(1.-smoothstep(.72,1.33,density))*1.96;
    float scatter=clamp(.57+.41*p.x-.56*p.y+1.7*shear.y,.13,1.6);
    ALBEDO=COLOR.rgb*(.17+scatter*(.56+rim));
    ALPHA=COLOR.a*f*(1.-smoothstep(.56,.956,length(p)))*zfade;
}
