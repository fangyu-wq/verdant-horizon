// 蜜栗豚. Match the linkage / finish tiles in _proc/Puffer.lua.
shader_type spatial;
render_mode shading_model_clearcoat, cull_disabled;
uniform sampler2D enamel : filter_linear_mipmap, repeat_enable;
varying vec3 rest;
varying vec4 mood;
varying float visibility;

vec2 pivot(vec2 p,float a) {
    return p*cos(a)+vec2(-p.y,p.x)*sin(a);
}

void vertex() {
    float rig=floor(UV.x*.5);
    mood=INSTANCE_CUSTOM;
    // The lens can pass through the shoal. Fade at the lens, never displace the fish.
    float range=length(MODEL_MATRIX[3].xyz-CAMERA_POSITION_WORLD);
    visibility=smoothstep(.72,1.65,range/length(MODEL_MATRIX[0].xyz));
    float t=mood.x;
    // Fold the fins first. The valves snap open midway through the breath.
    float air=mood.y;
    float hot=mood.z;
    float swell=smoothstep(.22,.7,air);
    float preload=hot*(1.-swell);
    float happy=step(1.,mood.w)*(1.-swell);
    vec3 p=VERTEX;
    rest=p;
    float side=sign(p.x);
    vec3 axis=COLOR.rgb*2.-1.;
    vec3 hull=vec3(.242,.22,.281);
    vec3 lift=(vec3(.43)-hull)*swell+.004*sin(t*1.07)*(1.-swell);
    vec3 carriage=lift+.019*smoothstep(.07,.49,air);
    if (rig<.5) {
        vec3 radial=p/hull;
        VERTEX+=lift*radial;
        NORMAL=normalize(mix(NORMAL,radial,swell));
    } else if (rig<3.5) {
        VERTEX+=axis*carriage;
        if (rig>2.5) {
            // Leave the shank in the socket while the tapered outer stage extends.
            float delay=.075*(1.-axis.y);
            float extend=smoothstep(.41+delay,.74+delay,air);
            vec3 stem=p-hull*1.058*axis;
            float h=dot(stem,axis);
            float flare=smoothstep(-.069,-.06,h)*extend;
            VERTEX+=axis*(.102*extend-.012+.132*flare*smoothstep(-.063,.021,h));
            VERTEX+=(stem-axis*h)*.73*flare;
        }
    } else if (rig<4.5 || rig>10.5) {
        // The little sunshade follows the same socket as the glass underneath.
        vec3 center=vec3(side*.122,.034,.238);
        if (rig>10.5) {
            vec3 across=vec3(.848,0.,-side*.53);
            float angle=side*(-.13+.91*hot+.08*sin(t*1.51));
            vec2 xy=vec2(dot(p-center,across),p.y-center.y);
            vec2 n=vec2(dot(NORMAL,across),NORMAL.y);
            vec2 shift=pivot(xy,angle)-xy;
            VERTEX+=across*shift.x+vec3(0.,shift.y,0.);
            vec2 tilt=pivot(n,angle)-n;
            NORMAL+=across*tilt.x+vec3(0.,tilt.y,0.);
        }
        VERTEX+=(VERTEX-center)*(.27*swell);
        VERTEX+=vec3(side*.51,.16,.855)*lift;
    } else if (rig<5.5) {
        VERTEX+=axis*lift;
    } else if (rig<7.5) {
        float beat=sin(t*3.26+side*.32);
        if (rig>6.5) {
            float reach=abs(p.x)-.245;
            float angle=side*mix(.7*beat-.19,1.22-.66*swell+.08*beat,hot);
            VERTEX.xy=pivot(vec2(side*reach,p.y+.18*reach*axis.y*beat),angle)+vec2(side*.245,0.);
            VERTEX.z+=reach*(.27*cos(t*3.26)-.43*hot);
            NORMAL.xy=pivot(NORMAL.xy,angle);
        }
        VERTEX+=vec3(side,0.,.19)*carriage;
    } else if (rig<8.5) {
        VERTEX+=(p-vec3(0.,-.032,.275))*(.29*swell);
        VERTEX+=vec3(0.,-.145,.989)*lift;
        VERTEX.x*=1.+.23*happy;
        VERTEX.y+=(p.y+.032)*(.13*sin(t*1.77)+.28*hot-.39*happy)+happy*(p.x*p.x*10.-.008);
        VERTEX.z+=.014*hot;
    } else if (rig<9.5) {
        float bend=(.32*sin(t*1.42)+.11*sin(t*3.1))*(1.-.79*hot+.42*happy);
        bend*=smoothstep(.242,.266,p.y);
        VERTEX.xy=pivot(p.xy-vec2(0.,.244),bend)+vec2(0.,.244);
        NORMAL.xy=pivot(NORMAL.xy,bend);
        VERTEX.y-=.054*preload*smoothstep(.249,.317,p.y);
        VERTEX+=vec3(0.,.982,.19)*carriage;
    } else {
        float wag=sin(t*2.1)*(.59+.26*hot)*smoothstep(.31,.36,-p.z);
        VERTEX.xz=pivot(p.xz+vec2(0.,.33),wag)-vec2(0.,.33+lift.z);
        NORMAL.xz=pivot(NORMAL.xz,wag);
    }
    // Settle before the pulse. Releasing pressure doesn't kick the shell back out.
    float kick=.058*smoothstep(.48,.68,air)*(1.-smoothstep(.68,.91,air))*smoothstep(.78,1.,hot);
    vec3 compact=mix(vec3(.85,.79,.95),vec3(1.+kick),swell)-vec3(.12,.14,0.)*preload;
    VERTEX*=compact;
    NORMAL=normalize(NORMAL/compact);
}

float spot(vec2 v,float r) {
    return 1.-smoothstep(r-.026,r+.026,length(v));
}

void fragment() {
    float rig=floor(UV.x*.5);
    float finish=floor(UV.y*.5);
    vec3 p=rest;
    float t=mood.x;
    float hot=mood.z;
    float seed=fract(mood.w);
    float happy=step(1.,mood.w)*(1.-hot);
    vec3 brass=vec3(1.,.514,.17);
    vec3 milk=vec3(.99,.892,.67);
    vec3 shell=mix(vec3(1.,.21,.019),vec3(1.,.535,.041),seed);
    vec3 rubber=vec3(.012,.043,.059);
    vec3 led=vec3(.036,1.,.89);
    vec3 orm=texture(enamel,UV*vec2(1.43,1.07)+seed).rgb;
    float rim=pow(1.-clamp(abs(dot(VIEW,NORMAL)),0.,1.),3.);
    vec3 col=rubber;
    vec3 glow=vec3(0.);
    float metal=.09;
    float rough=.24+.24*orm.g;
    float coat=.7;
    if (finish<.5) {
        coat=.15;
        if (rig<.5) {
            // Corrugated pressure bladder, visible only between the tiles.
            float rib=.5+.5*cos(p.z*258.);
            col=rubber*(.65+.78*rib);
            float face=smoothstep(.13,.143,p.z);
            float belly=1.-smoothstep(-.07,-.066,p.y+.023*cos(p.x*17.));
            col=mix(col,mix(shell,milk,belly),face);
            // The three ivory petals echo the seed mark on the ark.
            vec2 mark=vec2(abs(p.x),p.y);
            float leaf=spot((mark-vec2(0.,.144))*vec2(91.,53.),1.);
            leaf+=spot(pivot(mark-vec2(.028,.132),-.66)*vec2(50.,119.),1.);
            col=mix(col,milk,face*leaf);
            float socket=length((mark-vec2(.122,.034))*vec2(1.2,1.))*(1.+.48*smoothstep(.22,.7,mood.y));
            col*=1.-.59*face*(1.-smoothstep(.084,.113,socket));
            col*=mix(vec3(.46,.6,.75),vec3(1.),smoothstep(-.22,.064,p.y));
            float seam=1.-smoothstep(.002,.005,abs(p.z-.153));
            col=mix(col,rubber,seam);
            glow=led*(.2+1.09*hot)*smoothstep(.77,.99,rib)*(1.-face);
            coat=face*.83;
        }
    } else if (finish<2.5) {
        col=finish<1.5?shell:milk;
        vec2 uv=abs(fract(UV)-.5);
        float edge=max(uv.x,uv.y);
        col=mix(col,brass,smoothstep(.361,.38,edge));
        col*=1.-.49*smoothstep(.378,.391,edge);
        float chip=smoothstep(.08,.42,orm.b);
        col=mix(col,vec3(.23,.16,.093),chip*.69);
        metal+=chip*.56;
    } else if (finish<4.5) {
        col=finish<3.5?brass:vec3(.053,.097,.132);
        metal=.7;
        rough=.12+.25*orm.g;
        glow=col*(.11+.28*rim);
    } else if (finish<5.5) {
        vec2 eye=vec2(((abs(p.x)-.122)*.848-(p.z-.238)*.53)*sign(p.x),p.y-.034)/.071;
        vec2 iris=eye+vec2(.085*sign(p.x)+.066*sin(t*.77),-.053*cos(t*.94));
        float wink=smoothstep(.994,.999,cos(t*.48+seed*8.+.4))*(1.-hot);
        float lid=1.-smoothstep(.023,.093,eye.y-.61*sign(p.x)*eye.x);
        float ring=spot(iris,.641)-spot(iris,.482);
        float arc=1.-smoothstep(.08,.157,length(vec2(max(abs(eye.x)-.43,0.),eye.y-.17+1.16*eye.x*eye.x)));
        float glare=lid*spot(eye,.65)*(1.-.86*spot(eye+vec2(0.,.14),.25));
        float blink=1.-smoothstep(.057,.12,length(vec2(max(abs(eye.x)-.39,0.),eye.y)));
        float glyph=mix(mix(mix(ring,glare,hot),blink,wink),arc,happy);
        float glint=spot(iris-vec2(.159,.235),.142)+.52*spot(iris+vec2(.193,.244),.061);
        col=vec3(.004,.017,.031);
        glow=led*(1.61*glyph+.057*spot(iris,.66)*(1.-max(wink,happy)));
        glow+=vec3(1.57,2.,2.)*glint*(1.-max(wink,happy))*(1.-.87*hot);
        glow+=vec3(.059,.146,.209)*smoothstep(.29,.94,eye.y+.29*eye.x*eye.x);
        rough=.107;
        coat=.98;
    } else if (finish<6.5) {
        col=led*.37;
        float bulb=pow(clamp(abs(dot(VIEW,NORMAL)),0.,1.),2.);
        glow=led*(.39+bulb*(1.35+.48*sin(t*2.73)+hot*.97))+vec3(.44)*bulb*bulb;
    } else if (finish<7.5) {
        col=vec3(1.,.136,.084);
        glow=col*(.75+happy*.74);
    } else if (finish<8.5) {
        float u=rig<8.?(abs(p.x)-.245)/.158:(-p.z-.317)/.186;
        col=mix(shell,rubber,smoothstep(.35,.4,u));
        col=mix(col,brass,smoothstep(.47,.52,u));
        col=mix(col,milk,smoothstep(.53,.58,u));
        col*=.91+.09*cos(atan(p.y,p.z-.052)*62.);
        glow=led*(.37+rim)*smoothstep(.69,.92,u);
    } else if (finish<9.5) {
        col=vec3(.023,.002,.006);
        glow=vec3(.81,.094,.061)*(1.-smoothstep(.017,.02,length(vec2(p.x,p.y+.063))));
    } else {
        vec3 axis=COLOR.rgb*2.-1.;
        float tip=dot(p-vec3(.242,.22,.281)*1.058*axis,axis);
        col=mix(rubber,brass,smoothstep(-.069,-.064,tip));
        col=mix(col,milk,smoothstep(-.056,-.051,tip));
        glow=led*smoothstep(-.045,.012,tip)*(.31+hot*1.68);
        metal=.52;
    }
    ALBEDO=col*(.78+.25*orm.r-.16*(orm.g-.5));
    EMISSION=glow+col*(.17+.26*rim);
    ALPHA=visibility;
    ALPHA_HASH_SCALE=1.;
    ROUGHNESS=rough;
    METALLIC=metal;
    SPECULAR=.46;
    CLEARCOAT=coat;
    CLEARCOAT_ROUGHNESS=.12+.16*orm.g;
}
