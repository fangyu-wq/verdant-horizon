shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D cuticle : filter_linear_mipmap, repeat_disable;
uniform sampler2D floss : filter_linear_mipmap, repeat_disable;
uniform vec3 silk=vec3(.757,.531,.263);
uniform vec3 ember=vec3(.596,.117,.056);
uniform vec4 pathfinder=vec4(0.);
uniform float rain=0.;
varying vec4 plant;

void vertex() {
    vec3 root=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
    float bank=smoothstep(.68,1.04,INSTANCE_CUSTOM.w);
    float drift=.51+.28*sin(root.x*.84+root.z*.66)+.24*cos(root.z*1.81-root.x*.33);
    // Wind-sheltered groups retain their milk-stage heads within the leaf fan.
    float flower=smoothstep(.32,.93,INSTANCE_CUSTOM.y*.52+drift*.64+bank*.27);
    VERTEX.y*=mix(.36,1.,max(flower,step(.36,COLOR.b)));
    float t=clamp(VERTEX.y,0.,1.);
    plant=vec4(t,bank,INSTANCE_CUSTOM.z,drift);
    // Express the coast wind in the rotated plant's two horizontal axes.
    vec2 wind=vec2(.85,-.53);
    float gust=dot(root.xz,wind)*.76-TIME*2.84;
    float shake=sin(gust*2.17-INSTANCE_CUSTOM.x+t*1.7);
    vec3 away=root-pathfinder.xyz;
    float push=1.-smoothstep(.21,pathfinder.w+.31,length(away));
    vec2 bend=wind*(.127*bank+(.098+.153*rain)*(.66+sin(gust))+.027*shake);
    bend+=away.xz*inversesqrt(.024+dot(away.xz,away.xz))*.59*push;
    vec2 side=normalize((MODEL_MATRIX*vec4(1.,0.,0.,0.)).xz);
    VERTEX.xz+=t*t*vec2(dot(side,bend),dot(vec2(-side.y,side.x),bend));
    VERTEX.y*=1.-.72*push-.31*dot(bend,bend)*t;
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
    vec3 rush=mix(vec3(.017,.112,.092),vec3(.151,.226,.062),age*plant.w);
    vec3 claret=mix(vec3(.062,.031,.04),vec3(.241,.041,.076),smoothstep(.13,.83,plant.x));
    rush=mix(rush,claret,plant.y);
    float shoots=smoothstep(.282,.368,COLOR.g)*(1.-seeds);
    rush=mix(rush,vec3(.041,.149,.096),shoots*(1.-.67*plant.y));
    rush=mix(rush,vec3(.289,.194,.068),max(dry,1.-smoothstep(.08,.143,COLOR.g)));
    rush*=.287+plant.x*.68+.32*UV.y+.11*shoots;
    vec3 seed=mix(silk,ember,plant.y*.79+.19*plant.z);
    seed=mix(seed,vec3(.713,.554,.319),.31*smoothstep(.49,.965,plant.z)+.26*awn);
    seed*=.19+.56*COLOR.g+.22*UV.y;
    vec3 dye=mix(rush,seed,seeds)*(.63+.5*plant.z);
    float sunbleach=smoothstep(.57,1.06,.56*plant.w+.29*plant.z+.27*COLOR.r);
    vec3 husk=mix(ember,vec3(.531,.277,.147),sunbleach);
    husk=mix(mix(vec3(.072,.124,.059),silk,plant.w*.68+.32*plant.z),husk,plant.y);
    float edge=abs(u-.5)*2.;
    vec3 fibre=mix(husk,vec3(.833,.673,.493),(.17*edge+.28*UV.y*UV.y)*down.g);
    fibre*=(.074+.88*down.r+.26*UV.y)*(.17+.81*smoothstep(.21,1.,plant.x));
    ALBEDO=mix(dye*(.27+1.51*tissue.g),fibre,plume);
    float ridge=mix((tissue.r-.5)*.86+(u-.5)*(.32+.5*seeds),(u-.5)*1.83+.42*(down.b-.5),plume);
    vec3 up=NORMAL.y<0.?-NORMAL:NORMAL;
    NORMAL=normalize(up+TANGENT*ridge+vec3(0.,.53,0.));
    vec3 thin=dye*vec3(1.,.93,.68)*(.28+.96*tissue.a+.21*seeds+.26*awn);
    BACKLIGHT=mix(thin,fibre*vec3(1.,.93,.86)*(.24+down.g*.67+edge*.64),plume);
    SPECULAR=.21+.11*tissue.g-.11*plume;
    ROUGHNESS=mix(.778-.142*tissue.g-.052*seeds+.074*dry,.828,plume)-rain*.103;
    AO=.34+.63*smoothstep(.015,.74,plant.x+.27*shoots*UV.y);
}
