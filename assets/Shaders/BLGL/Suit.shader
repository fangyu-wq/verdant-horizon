// Local fibre space throughout. The authored tangents and weft follow every skin-weighted loop.
shader_type spatial;
render_mode shading_model_pbr;
uniform float mode=0.0;
uniform sampler2D speckle : filter_linear_mipmap,repeat_enable;
void fragment(){
    vec3 paint=COLOR.rgb;
    vec3 dye=texture(speckle,UV*vec2(5.41,6.95)).rgb;
    vec2 grain=dye.gb-vec2(.25,.58);
    vec2 nap=texture(speckle,UV*.767).rb-vec2(.39,.58);
    float wrinkle=dye.g;
    vec2 thread=UV*vec2(53.0,67.0)+nap.y*.41;
    vec2 coverage=vec2(1.0)-smoothstep(vec2(.18),vec2(.52),fwidth(thread));
    vec2 twill=sin(thread*6.283185)*coverage;
    float weave=.5+.5*twill.x*twill.y;
    // The broad jacquard persists at medium distances, the individual threads filter to the mean.
    vec2 loom=UV*vec2(11.,8.);
    float stitch=abs(fract(loom.x+abs(fract(loom.y)-.5))-.5);
    float edge=(1.-smoothstep(.019,.13,stitch))*(1.-smoothstep(.048,.38,fwidth(loom.x)));
    ALBEDO=paint*(.876+.175*wrinkle+.102*weave+.121*edge+.12*nap.y);
    ROUGHNESS=.773-.109*wrinkle-.031*weave;
    METALLIC=.012;
    SPECULAR=.39;
    AO=.864+.121*wrinkle+.056*weave;
    vec2 relief=grain*.098+twill*.046+nap*.044;
    if (mode>.5 && mode<1.5) {
        // Warm sienna, pale lashes of kaolin, tiny surface scatter in the dermis.
        float flush=smoothstep(.27,.39,paint.r)*smoothstep(.05,.167,paint.r*.6-paint.g);
        float pearl=smoothstep(.246,.537,paint.g);
        ALBEDO=paint*(.964+.082*wrinkle+.069*nap.y);
        ROUGHNESS=.584+.092*wrinkle-.103*flush-.092*pearl;
        SPECULAR=.353+.081*pearl;
        relief=grain*.035;
    }
    if (mode>1.5 && mode<2.5) {
        float brass=step(paint.b*1.54,paint.r);
        float ceramic=step(.61,paint.b);
        ALBEDO=paint*(.867+.194*wrinkle+.16*nap.y);
        METALLIC=.348+brass*.427-.21*ceramic;
        ROUGHNESS=.291+.159*wrinkle+.067*nap.y;
        SPECULAR=.49;
        relief=grain*.076+nap*.022;
    }
    if (mode>2.5) {
        // Successive ridges run root-to-tip. The lobe follows the tangent around each lock.
        float fibre=UV.x*42.0+.25*sin(UV.y*9.74)+.17*nap.x;
        float visible=1.0-smoothstep(.19,.5,fwidth(fibre));
        float glint=sin(fibre*6.28318)*visible;
        float sheen=sin(fibre*1.123)*(1.0-smoothstep(.57,2.1,fwidth(fibre)));
        ALBEDO=paint*(.83+.28*wrinkle+.17*glint+.103*sheen);
        METALLIC=.047;
        ROUGHNESS=.462+.152*wrinkle+.086*glint+.057*sheen;
        SPECULAR=.418;
        relief=vec2(.157*glint+.06*sheen,nap.y*.044)+grain*.062;
    }
    NORMAL_MAP=.5+.5*normalize(vec3(relief,1.0));
}
