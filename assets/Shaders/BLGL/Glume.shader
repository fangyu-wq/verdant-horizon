// A kernel and its silky awns roll together. The bend and reach are fixed at birth.
shader_type spatial;
render_mode shading_model_particle_unlit, blend_mix, depth_draw_never, cull_disabled;
uniform highp sampler2D depth_tex : hint_depth_texture;
uniform float soil=0.;
varying vec3 husk;
void vertex(){
    vec2 sprig=INSTANCE_CUSTOM.xy;
    husk=vec3(sprig,sin(9.3*sprig.x+TIME*(3.6+2.1*sprig.y)));
}
void fragment(){
    float raw=texture(depth_tex,SCREEN_UV).r;
    vec4 scene=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
    float eye=abs((VIEW_MATRIX*vec4(VERTEX,1.)).z);
    float soft=smoothstep(0.,.038,abs(scene.z/scene.w)-eye)*smoothstep(.24,1.34,eye);
    vec2 p=UV*2.-1.;
    float aa=clamp(fwidth(p.x)*.54,.018,.39);
    vec3 direct=min(MAIN_LIGHT_COLOR,vec3(8.));
    vec3 sky=vec3(.112,.134,.175);
    float cover;
    if(soil>.5){
        float tumble=sin(dot(VERTEX,vec3(1.43,4.61,3.01))+TIME*3.14159265);
        float x=p.x-.23*p.y*p.y-.07*p.y;
        float shaft=1.-smoothstep(.046,.062+aa,abs(x)*(.84+.36*tumble));
        float grit=length(vec2(p.x+.32*p.y,p.y*1.21))+.083*sin(11.*p.x+3.*p.y);
        cover=1.-smoothstep(.58,.67+aa,grit);
        ALBEDO=COLOR.rgb*(sky+direct*(.038+.073*abs(tumble)))*(.58+.41*smoothstep(-.11,.16,x)+.24*shaft);
    } else {
        float roll=.36+.64*abs(husk.z);
        float y=p.y+.39;
        float x=p.x-(.32*husk.x*y+.08*husk.z)*y;
        float radius=(.12+.13*(1.-husk.y))*(.7+.3*roll);
        float grain=length(vec2(x,y*radius*2.7));
        float kernel=1.-smoothstep(radius*.53,radius+aa,grain);
        float barb=1.-smoothstep(.019,.055+aa,abs(x));
        float silk=0.;
        for(int i=0;i<9;i++){
            float index=float(i);
            float rand=fract(13.71*husk.x+index*.618);
            float t=clamp((y+.21-rand*.23)/(.69+rand*.61),0.,1.);
            float offset=(index-4.)*.18*husk.y*roll*t*(1.61-.84*t);
            float d=abs(x-offset-.064*sin(t*3.14)*(rand-.5));
            silk+=exp(-d*d/(aa*aa+.002))*(1.-t*t)*smoothstep(.0,.24,t);
        }
        silk*=.047/(.034+aa);
        cover=max(kernel,barb*.54)+silk;
        float sun=max(0.,dot(normalize(VERTEX-CAMERA_POSITION_WORLD),MAIN_LIGHT_DIRECTION));
        float glow=pow(sun,5.)*(.092+.194*min(1.,silk));
        vec3 tint=mix(vec3(1.,.92,.76),vec3(1.,1.04,1.12),smoothstep(-.21,.25,y));
        ALBEDO=COLOR.rgb*tint*(sky+direct*(.034+.069*roll+glow))*(.74+.22*husk.x+.12*husk.z);
        soft*=smoothstep(.81,2.24,eye);
    }
    ALPHA=clamp(cover,0.,1.)*soft*COLOR.a*(1.-smoothstep(.78,.98,abs(p.y)));
}
