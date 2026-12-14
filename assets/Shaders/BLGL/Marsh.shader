shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D cuticle : filter_linear_mipmap, repeat_disable;
uniform vec4 pathfinder=vec4(0.0);
uniform float rain=0.0;
varying vec3 solar;
void vertex(){
    vec3 center=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
    vec3 away=center-pathfinder.xyz;
    float press=1.-smoothstep(.24,1.06,length(away));
    float neighborhood=.49+.217*sin(center.x*1.31+center.z*.521)+.18*cos(center.z*2.53+center.x*.215);
    float stem=clamp(VERTEX.y,0.,1.);
    solar=vec3(INSTANCE_CUSTOM.z,stem,neighborhood+.318*(INSTANCE_CUSTOM.y-.5));
    vec2 wind=vec2(.85,-.53);
    float g=dot(center.xz,wind)*.76-TIME*2.84;
    vec2 bend=wind*((.077+.143*rain)*(.66+sin(g))+.028*sin(g*2.17-INSTANCE_CUSTOM.x));
    bend+=away.xz*inversesqrt(.024+dot(away.xz,away.xz))*.59*press;
    vec2 side=normalize((MODEL_MATRIX*vec4(1.,0.,0.,0.)).xz);
    VERTEX.xz+=stem*stem*vec2(dot(side,bend),dot(vec2(-side.y,side.x),bend));
    VERTEX.y*=1.-.734*press-.3*dot(bend,bend)*stem;
}
void fragment(){
    // Each band is a whole primitive. Leave an unused integer between bands
    // so a petal's very last column never wraps onto its first one.
    float band=floor((UV.x+.5)*.5);
    float u=UV.x-2.*band;
    float x=abs(u-.5);
    float t=UV.y;
    vec4 leaf=texture(cuticle,vec2(u,t*.85+.15*solar.x));
    float width=fwidth(u);
    float furrow=cos(x*(31.+11.*t)+.84*sin(4.8*t+u)+2.9*(leaf.g-.5))*(1.-smoothstep(.04,.19,width));
    vec3 dye;
    float sheen;
    float slope;
    float through;
    if(band<.5){
        vec3 wax=mix(vec3(.012,.101,.079),vec3(.131,.209,.064),clamp(.38*solar.x+.77*solar.z,0.,1.));
        float fold=1.-smoothstep(.012,.059,x);
        dye=mix(wax,vec3(.37,.205,.052),leaf.b*(.24+.41*solar.x));
        dye*=(.41+1.01*leaf.g+.219*fold)*(.25+.79*smoothstep(.0,.45,solar.y));
        sheen=.211+.16*leaf.g;
        slope=(leaf.r-.5)*1.62+.24*(u-.5);
        through=.27+.88*leaf.a;
    }else if(band<2.5){
        float fringe=smoothstep(.27,.49,x);
        float petal=t+.03*furrow+.18*(leaf.g-.5);
        float coral=smoothstep(.37,.76,solar.z+.047*band);
        vec3 blush=mix(vec3(.733,.462,.329),vec3(.711,.113,.153),coral);
        vec3 edge=mix(vec3(.766,.688,.571),vec3(.847,.492,.446),coral);
        dye=mix(vec3(.283,.044,.024),blush,smoothstep(.047,.53,petal));
        dye=mix(dye,edge,.22*fringe+.71*smoothstep(.48,1.,petal));
        dye*=.62+.25*solar.x+.18*leaf.g+.036*furrow;
        sheen=.225+.062*fringe;
        slope=.036*furrow+.37*(u-.5)+.33*(leaf.r-.5);
        through=.21+.23*t+.26*fringe;
    }else if(band>4.5){
        float pale=smoothstep(.52,.79,solar.z+.23*(solar.x-.5));
        float ray=step(5.5,band);
        float edge=smoothstep(.65,1.,t+.21*x+.036*furrow);
        vec3 apricot=mix(vec3(.627,.056,.026),vec3(.794,.312,.046),solar.x);
        vec3 pearl=mix(vec3(.292,.169,.398),vec3(.682,.597,.522),smoothstep(.14,.69,solar.x));
        vec3 pigment=mix(apricot,pearl,mix(pale,1.,ray*.91));
        float vein=(.023+.014*ray)*furrow+.184*(leaf.g-.5);
        dye=mix(vec3(.159,.026,.009),pigment,smoothstep(.031,.53,t+vein));
        dye=mix(dye,vec3(.821,.578,.371)+ray*vec3(-.15,.046,.216),.36*edge);
        dye*=.82+vein+.23*(solar.x-.5);
        sheen=.214+.047*edge;
        slope=.052*furrow+.49*(u-.5)+.41*(leaf.r-.5);
        through=.19+.29*t+.123*edge;
    }else{
        dye=mix(vec3(.342,.088,.012),vec3(.986,.486,.036),step(3.5,band));
        sheen=.28;
        slope=0.;
        through=.18;
    }
    ALBEDO=dye;
    NORMAL=normalize(NORMAL+TANGENT*slope+vec3(0.,FRONT_FACING?.275:-.275,0.));
    ROUGHNESS=.891-.52*sheen-.108*rain;
    BACKLIGHT=dye*vec3(1.,.89,.69)*through;
    SPECULAR=sheen;
    float cups=step(.5,band)*(1.-step(2.5,band))+step(4.5,band);
    AO=(.246+.73*smoothstep(.02,.61,solar.y))*(1.-cups*.36*(1.-smoothstep(.0,.5,t)));
}
