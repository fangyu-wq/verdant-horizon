shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D cuticle : filter_linear_mipmap, repeat_disable;
uniform sampler2D floss : filter_linear_mipmap, repeat_disable;
uniform vec3 silk=vec3(.803,.834,.766);
uniform vec3 straw=vec3(.483,.345,.154);
uniform vec4 pathfinder=vec4(0.);
uniform float rain=0.;
varying vec4 plant;

void vertex() {
    vec3 root=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
    float bank=smoothstep(.68,1.04,INSTANCE_CUSTOM.w);
    float drift=.51+.28*sin(root.x*.84+root.z*.66)+.24*cos(root.z*1.81-root.x*.33);
    // Wind-sheltered groups retain their milk-stage heads within the leaf fan.
    float flower=smoothstep(.28,.92,INSTANCE_CUSTOM.y*.52+drift*.64+bank*.37);
    float crown=1.-step(.36,COLOR.b);
    VERTEX.y*=mix(1.,mix(.36,1.045+.083*INSTANCE_CUSTOM.z,flower),crown);
    VERTEX.xz*=1.+bank*(.18+.17*crown);
    float t=clamp(VERTEX.y,0.,1.32);
    plant=vec4(t,bank,INSTANCE_CUSTOM.z,drift);
    // Express the coast wind in the rotated plant's two horizontal axes.
    vec2 wind=vec2(.85,-.53);
    float gust=dot(root.xz,wind)*.76-TIME*2.84+.56*sin(.53*root.z+.34*root.x);
    float shake=sin(gust*2.17-INSTANCE_CUSTOM.x+t*1.7);
    vec3 away=root-pathfinder.xyz;
    float push=1.-smoothstep(.21,pathfinder.w+.31,length(away));
    vec2 bend=wind*(.228*bank+(.115+.112*rain)*(.73+sin(gust))+.023*shake);
    bend+=vec2(-wind.y,wind.x)*.048*cos(gust*.56+plant.z);
    bend+=away.xz*inversesqrt(.024+dot(away.xz,away.xz))*.59*push;
    vec2 side=normalize((MODEL_MATRIX*vec4(1.,0.,0.,0.)).xz);
    float arch=smoothstep(.52,1.27,t);
    VERTEX.xz+=t*t*(1.+.44*arch)*vec2(dot(side,bend),dot(vec2(-side.y,side.x),bend));
    VERTEX.y*=max(.095,1.-.72*push-(.36+.29*arch)*dot(bend,bend)*t);
}

void fragment() {
    float plume=step(1.5,UV.x);
    float u=UV.x-2.*plume;
    vec4 down=texture(floss,vec2(u,UV.y));
    ALPHA=mix(1.,down.a,plume);
    ALPHA_SCISSOR_THRESHOLD=.417;
    float seeds=smoothstep(.22,.49,COLOR.r);
    float awn=seeds*smoothstep(.787,.871,COLOR.g);
    vec4 tissue=texture(cuticle,vec2(u,UV.y*.82+plant.z*.18));
    float dry=tissue.b*(1.-plant.y)*(.18+.64*plant.z);
    float age=clamp(COLOR.r*5.9-.11,0.,1.);
    vec3 rush=mix(vec3(.015,.098,.069),vec3(.135,.242,.065),age*plant.w);
    float shoots=smoothstep(.282,.368,COLOR.g)*(1.-seeds);
    rush=mix(rush,vec3(.054,.19,.089),shoots);
    rush=mix(rush,vec3(.289,.194,.068),max(dry,1.-smoothstep(.08,.143,COLOR.g)));
    rush*=.31+plant.x*.74+.32*UV.y+.11*shoots;
    float silver=smoothstep(.11,1.04,plant.y*.72+plant.w*.41+plant.z*.31);
    vec3 seed=mix(straw,silk,.16+.48*silver+.28*awn);
    seed*=.18+.6*COLOR.g+.21*UV.y;
    vec3 dye=mix(rush,seed,seeds)*(.63+.5*plant.z);
    float edge=abs(u-.5)*2.;
    vec3 husk=mix(straw,silk,.15+.77*silver);
    vec3 fibre=mix(husk,vec3(.921,.942,.956),(.39*edge+.42*UV.y)*down.g);
    fibre*=(.145+.69*down.r+.18*UV.y)*(.21+.76*smoothstep(.17,.96,plant.x));
    fibre*=mix(vec3(.62,.73,.91),vec3(1.),smoothstep(.15,.78,down.r+.19*edge));
    ALBEDO=mix(dye*(.27+1.51*tissue.g),fibre,plume);
    float ridge=mix((tissue.r-.5)*.86+(u-.5)*(.32+.5*seeds),(u-.5)*1.83+.42*(down.b-.5),plume);
    // Match n < 0 ? -N : N, including zero, without the vector select
    // that faults at first draw on the beta.79 Vulkan / 610.88 combination.
    vec3 up=NORMAL*(1.+2.*min(sign(NORMAL.y),0.));
    NORMAL=normalize(up+TANGENT*ridge+vec3(0.,.53,0.));
    vec3 thin=dye*vec3(1.,.93,.68)*(.28+.96*tissue.a+.21*seeds+.26*awn);
    BACKLIGHT=mix(thin,fibre*vec3(.94,.97,1.)*(.21+down.g*.42+edge*.38),plume);
    SPECULAR=.21+.11*tissue.g-.11*plume;
    ROUGHNESS=mix(.778-.142*tissue.g-.052*seeds+.074*dry,.828,plume)-rain*.103;
    AO=.34+.63*smoothstep(.015,.74,plant.x+.27*shoots*UV.y);
}
