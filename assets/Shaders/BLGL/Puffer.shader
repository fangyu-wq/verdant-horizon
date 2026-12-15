// A honey-coloured back, milk belly and wet, inset eyes. UV strips are the rig.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D pores : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 rest;
varying vec3 mood;

void vertex() {
    float part=floor(UV.x*.5);
    float t=INSTANCE_CUSTOM.x;
    float swell=INSTANCE_CUSTOM.y;
    float angry=INSTANCE_CUSTOM.z;
    float seed=INSTANCE_CUSTOM.w;
    vec3 p=VERTEX;
    rest=p;
    mood=vec3(swell,angry,seed);
    float side=sign(p.x);
    float flutter=sin(t*3.47+side*.23);
    float breath=.006*sin(1.07*t)*(1.-swell);
    if (part<.5) {
        float aft=min(0.,p.z/.285);
        vec3 radial=vec3(p.x,p.y-.025*aft*aft,p.z);
        radial.xy/=1.-.39*aft*aft;
        radial/=vec3(.234,.213,.285);
        VERTEX=mix(p+breath*radial,radial*.385,swell);
        NORMAL=normalize(mix(NORMAL,radial,swell));
    } else if (part<2.5) {
        vec3 socket=vec3(.134*side,.036,.223);
        vec3 d=p-socket;
        if (part<1.5) {
            float blink=smoothstep(.996,.9998,cos(t*.412+seed*8.));
            VERTEX.y+=angry*(side*d.x*.43-.25*d.y);
            VERTEX.y=mix(VERTEX.y,socket.y+.04*d.y,blink);
        } else {
            VERTEX.y+=angry*(side*d.x*.79-.032);
            VERTEX.z+=angry*.056;
        }
        VERTEX+=vec3(.063*side,.02,.109)*swell+normalize(socket)*breath;
    } else if (part<3.5) {
        float u=abs(p.x)-.208;
        VERTEX.x+=side*(.144*swell-.28*u*flutter*flutter+breath);
        VERTEX.y+=u*(.73*flutter+.35*angry);
        VERTEX.z+=.031*swell+u*.31*cos(t*3.47);
        NORMAL.x-=side*.71*flutter*NORMAL.y;
        NORMAL=normalize(NORMAL);
    } else if (part<4.5) {
        float wag=sin(t*2.25+p.z*8.1);
        VERTEX.x+=wag*(.31+.19*angry)*max(0.,-p.z-.225);
        VERTEX.z-=.118*swell;
        VERTEX.y+=.013*flutter;
    } else if (part<5.5) {
        VERTEX.x+=.026*flutter;
        VERTEX.y+=.179*swell+breath;
    } else if (part<7.5) {
        VERTEX.z+=.101*swell+breath+.008*angry;
        VERTEX.y+=(p.y+.027)*(.17*sin(t*1.83)+.36*swell)+p.x*p.x*(6.-12.*angry);
        VERTEX.x*=1.-.25*angry;
    } else {
        VERTEX*=.39+.61*smoothstep(.33,.94,swell);
    }
}

float spot(vec2 xy,float radius) {
    return 1.-smoothstep(radius-.028,radius+.028,length(xy));
}

void fragment() {
    float part=floor(UV.x*.5);
    float hot=mood.y;
    vec3 p=rest;
    vec3 honey=mix(vec3(1.,.362,.034),vec3(1.,.685,.081),mood.z);
    honey=mix(honey,vec3(1.,.105,.039),hot);
    vec3 milk=vec3(1.,.906,.648);
    vec3 ink=vec3(.035,.013,.019);
    float edge=pow(1.-clamp(abs(dot(VIEW,NORMAL)),0.,1.),3.);
    float rough=.469;
    vec3 light=vec3(0.);
    vec3 col=ink;
    if (part<.5) {
        vec2 st=vec2(UV.x*1.25,UV.y);
        vec3 noise=texture(pores,st*vec2(3.,1.5)+mood.z).rgb;
        vec3 skin=texture(grain,st*vec2(6.,3.)).rgb;
        float stripe=p.y+.058+.022*sin(17.*p.z)+.012*(noise.r-.5);
        col=mix(milk,honey,smoothstep(-.009,.011,stripe));
        vec3 coat=mix(vec3(.082,.263,.242),vec3(.393,.123,.037),mood.z);
        coat=mix(coat,vec3(.377,.038,.051),hot);
        float cape=smoothstep(.052,.072,p.y-p.z*.34+.012*sin(36.*p.z)+.017*noise.g);
        col=mix(col,coat,cape);
        // Dot chains follow the shoulder, never crossing the eyes or the muzzle.
        vec2 tiles=vec2(atan(p.x,p.z)*3.82,asin(clamp(p.y/.219,-1.,1.))*3.79);
        tiles.x+=.5*mod(floor(tiles.y),2.);
        float r=.19+.071*sin(dot(floor(tiles),vec2(1.78,2.3))+mood.z*5.);
        float aa=clamp(fwidth(tiles.y)*.5,.026,.15);
        float d=length(fract(tiles)-.5);
        float dotMask=(1.-smoothstep(r-aa,r+aa,d))*smoothstep(.024,.081,stripe)*(1.-smoothstep(.096,.17,p.z));
        col=mix(col,mix(ink,milk,cape),dotMask*.93);
        float cheek=length((vec2(abs(p.x),p.y)-vec2(.158,-.055))*vec2(16.,26.));
        col=mix(col,vec3(1.,.128,.099),(1.-smoothstep(.12,1.23,cheek))*smoothstep(.1,.16,p.z));
        vec2 face=vec2(abs(p.x),p.y);
        float freckles=spot((face-vec2(.134,-.041))*23.,.103)+spot((face-vec2(.154,-.054))*23.,.076);
        freckles+=spot((face-vec2(.163,-.036))*23.,.092);
        col=mix(col,milk,freckles*.93*smoothstep(.1,.16,p.z));
        float socket=length((face-vec2(.134,.036))*vec2(15.,11.9));
        col*=1.-.43*(1.-smoothstep(.65,1.31,socket))*smoothstep(.1,.19,p.z);
        col*=.89+.23*noise.r+.182*(skin.g-.5);
        col*=mix(vec3(.43,.58,.71),vec3(1.),smoothstep(-.219,.008,p.y));
        rough=.394+.21*skin.g;
        light=col*(.169+.267*edge+.078*hot);
    } else if (part<1.5) {
        vec2 eye=vec2(((abs(p.x)-.134)*.829-(p.z-.223)*.559)*sign(p.x)/.068,(p.y-.036)/.077);
        float radius=length(eye);
        float rays=sin(atan(eye.y,eye.x)*32.)*.5+.5;
        vec3 iris=mix(vec3(.038,.27,.232),vec3(.83,.429,.064),hot);
        col=mix(ink,iris*(.52-.55*eye.y+.47*rays),spot(eye,.92));
        col=mix(col,vec3(.006,.003,.012),spot(eye+vec2(.071*sign(p.x),-.086),.743-.104*hot));
        col+=vec3(.054,.093,.098)*smoothstep(.16,.89,eye.y)*spot(eye,.94);
        float spark=spot(eye-vec2(.218,.396),.192)+.73*spot(eye+vec2(.292,.463),.087);
        float glass=smoothstep(.31,.87,eye.y+.29*eye.x*eye.x)*spot(eye,.935);
        light=vec3(1.82,2.,1.96)*spark+iris*smoothstep(.6,.84,radius)*spot(eye,.918)*.32+vec3(.036,.117,.164)*glass;
        rough=.118;
    } else if (part>2.5 && part<5.5) {
        float u=part<3.5?(abs(p.x)-.208)/.167:part<4.5?(-p.z-.177)/.321:(p.y-.151)/.118;
        float rib=.5+.5*cos(atan(p.y+.014,p.z-.07)*61.);
        col=mix(honey,milk,.22*rib+.68*smoothstep(.79,.92,u));
        col*=1.-.73*smoothstep(.53,.6,u)*(1.-smoothstep(.66,.73,u));
        light=col*(.36+.49*edge);
    } else if (part>5.5 && part<6.5) {
        col=vec3(.96,.262,.129);
        rough=.291;
        light=col*.26;
    } else if (part>6.5 && part<7.5) {
        float tongue=1.-smoothstep(.017,.021,length(vec2(p.x*.82,p.y+.052)));
        col=mix(ink,vec3(.843,.095,.091),tongue);
        light=col*.26;
    } else if (part>7.5) {
        col=mix(honey,milk,smoothstep(.39,.434,length(p)));
        light=col*.47;
    }
    ALBEDO=col;
    EMISSION=light;
    ROUGHNESS=rough;
    METALLIC=0.;
    SPECULAR=.39;
}
