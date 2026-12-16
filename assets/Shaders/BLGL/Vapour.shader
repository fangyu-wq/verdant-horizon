shader_type spatial;
render_mode shading_model_particle_unlit, blend_mix, depth_draw_never, cull_disabled;
uniform highp sampler2D depth_tex : hint_depth_texture;
uniform float softness=.27;
uniform sampler3D eddies : repeat_enable, filter_linear;

varying float threshold;
void vertex(){ threshold=INSTANCE_CUSTOM.x; }
void fragment(){
    float raw_depth=texture(depth_tex,SCREEN_UV).r;
    vec4 scene_view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,raw_depth,1.0);
    float near_view=abs((VIEW_MATRIX*vec4(VERTEX,1.0)).z);
    float zfade=smoothstep(0.,softness,abs(scene_view.z/scene_view.w)-near_view)*smoothstep(.16,1.62,near_view);
    vec2 chart=UV*4.0;
    vec2 p=fract(chart)*2.0-1.0;
    // Integrate a short column through each rotating puff, deform it in world
    // space and probe towards the light for occlusion inside the denser rolls.
    float rr=dot(p,p);
    float halfDepth=sqrt(max(0.,1.-rr));
    vec3 pos=VERTEX*.107+vec3(-.05,-.10,0.)*TIME;
    vec2 warp=texture(eddies,pos).rg-.5;
    vec3 base=vec3(p*.159+.066*warp,.136*threshold)+VERTEX*.044-vec3(0.,.05,0.)*TIME;
    vec3 sun=normalize(MAIN_LIGHT_DIRECTION+vec3(.06,.16,.05));
    vec3 beam=vec3(dot(sun,INV_VIEW_MATRIX[0].xyz),-dot(sun,INV_VIEW_MATRIX[1].xyz),.61);
    float tau=0.,lit=0.;
    for(int i=0;i<5;i++) {
        float z=(float(i)*.4-.8)*halfDepth;
        vec3 uvw=base+vec3(0.,0.,z*.12);
        vec2 roll=texture(eddies,uvw).rg;
        vec2 fine=texture(eddies,uvw*4.+roll.y*.071).rg;
        float envelope=.32*(1.-rr-z*z)-.18*threshold;
        float field=.62*roll.x+.26*roll.y+.21*fine.x-.17*fine.y+envelope;
        float sample_mass=smoothstep(.56,.84,field)*halfDepth*.61;
        float occlusion=texture(eddies,uvw+beam*.047).r;
        float silver=exp(-max(.0,occlusion+envelope-.415)*4.6);
        lit+=exp(-tau)*(1.-exp(-sample_mass))*silver;
        tau+=sample_mass;
    }
    float opacity=1.-exp(-tau);
    vec3 edge=vec3(1.27,1.06,.87)+.17*min(MAIN_LIGHT_COLOR,vec3(2.));
    ALBEDO=COLOR.rgb*(vec3(.124,.208,.354)+edge*lit/max(.001,opacity));
    ALPHA=COLOR.a*opacity*(1.-smoothstep(.47,.98,rr))*zfade;
}
