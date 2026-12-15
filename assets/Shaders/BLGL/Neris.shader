// H3.5 atlas. All six slots share filtered masks across the primitive edges.
// Dermis / hair / weave are dielectrics. Only the pale shell gets a top coat.
shader_type spatial;
render_mode shading_model_clearcoat, cull_back;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D finish_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float brocade = 0.;
uniform float fibre_response = .32;
uniform float bump_response = .92;
uniform float focus_power = 1.34;
instance uniform float shutter = 0.0;
instance uniform vec2 billow = vec2(0.0);
instance uniform vec2 sky_state = vec2(0.0); // storm, night
instance uniform vec4 thread_glow = vec4(0.0);
varying float pleat;
varying float upper_body;

// The cloth is double skinned. Bend both faces along the same bind-space
// axis so the embroidered edge follows the sheet without splitting.
vec3 drape(vec2 p) {
    float d = 1.25-p.y;
    float u = p.x/(.168+.206*d);
    float wave = sin(11.*d-billow.x+2.4*u);
    float stem = 10.7*u+.98*sin(5.6*d+1.68*u)+(.48+1.08*billow.y)*wave*d;
    float ridge = cos(stem)+.22*sin(1.51*stem+4.5*d);
    float roll = (.006+.038*billow.y)*d*(wave+.31*sin(16.*d-1.23*billow.x-3.*u));
    float loose = smoothstep(.012,.21,d);
    // The double-stitched hem resists tight folds more than the body.
    loose *= mix(.47,.92,smoothstep(.56,.92,p.y));
    float gather = .05-.017*billow.y+.025*d*wave;
    return loose*vec3(-gather*p.x,-.009-(.009+.006*d)*ridge-roll,ridge);
}

void vertex() {
    pleat=0.;
    upper_body=smoothstep(.09,.87,VERTEX.y);
    // Below the collar only the mantle has a nonzero green channel (Transfer.py).
    if (COLOR.g>.1 && VERTEX.y<1.25) {
        vec2 p=VERTEX.xy;
        vec3 shift=drape(p);
        // Keep the depth and material passes on the same submillimetre grid.
        VERTEX.xz+=floor(shift.xy*16384.+.5)/16384.;
        pleat=shift.z;
        vec2 dx=(drape(p+vec2(.001,0.)).xy-shift.xy)*1000.;
        vec2 dy=(drape(p+vec2(0.,.001)).xy-shift.xy)*1000.;
        NORMAL.x=(NORMAL.x-dx.y*NORMAL.z)/(1.+dx.x);
        NORMAL.y-=dot(dy,NORMAL.xz);
        NORMAL=normalize(NORMAL);
        TANGENT.xz+=dx*TANGENT.x+dy*TANGENT.y;
        TANGENT=normalize(TANGENT);
    }
}

// A tiny irregular pigment island, contained in its cell. The coordinates
// are anatomical, so the two cheeks need neither mirrored UVs nor a decal.
float fleck(vec2 p) {
    vec3 h = fract(floor(p).xyx*vec3(.1031,.11369,.13787));
    h += dot(h,h.yzx+19.19);
    h = fract((h.xxy+h.yzz)*h.zyx);
    vec2 delta = (fract(p)-.24-.52*h.xy)*vec2(1.,1.32);
    return smoothstep(.46,.93,h.z)*(1.-smoothstep(.021,.12+.128*h.y,length(delta)));
}

void fragment() {
    vec3 tone = texture(pigment,UV).rgb;
    vec4 orm = texture(finish_map,UV);
    // Unit 3 holds the matrix palette on AnimatedModel. Keep texture reads on 0–2.
    vec4 detail_map = texture(relief,UV);
    float hair = 1.-smoothstep(.15,.85,detail_map.b);
    float skin = COLOR.b*(1.-hair);
    float shell = smoothstep(.025,.52,detail_map.a);
    float coat = mix(orm.a,.68,shell);
    vec3 inlay = mix(vec3(.009,.052,.057),vec3(.713,.368,.112),smoothstep(.23,.82,orm.b));
    tone = mix(tone,inlay,shell);

    // Work inside the original lid and lip contours, in bind-space millimetres.
    vec2 bind_mm = (COLOR.rg - vec2(.5))*vec2(205.,148.);
    float across = abs(bind_mm.x)-33.15;
    float high = bind_mm.y-across*.149;
    float detail = 1.-smoothstep(.42,1.94,length(fwidth(bind_mm)));
    vec2 cheek = vec2(across/26.,(high+19.)/17.);
    float flush = skin*exp(-dot(cheek,cheek));
    vec2 bridge = bind_mm*vec2(.043,.092)+vec2(0.,1.21);
    float dust = (.72*flush+.43*skin*exp(-dot(bridge,bridge)))*detail;
    float spots = fleck(bind_mm*.354)+.64*fleck(bind_mm*.52+vec2(.14,.38));
    tone *= vec3(1.,1.,1.)+vec3(.089,-.079,-.037)*flush-vec3(.338,.426,.394)*dust*spots;
    vec2 mouth = vec2(bind_mm.x/24.,(bind_mm.y+61.7)/8.3);
    float lips = skin*(1.-smoothstep(.46,1.22,dot(mouth,mouth)));
    float waterline = (1.-smoothstep(.045,.218,abs(mouth.y-.078*mouth.x*mouth.x+.05)))*lips;
    tone *= vec3(1.)+vec3(.047,-.09,.027)*lips-vec3(.39,.36,.34)*waterline;
    float rim = 1.-smoothstep(14.0,18.7,abs(across));
    float lid = 6.9-10.94*shutter-.017*across*across*(1.-shutter);
    float facing = skin*rim;
    float eye = facing*(1.-smoothstep(.56,1.45,across*across*.0038579+high*high*.031326));
    float cover = facing*smoothstep(.012,.21,shutter)*(1.-smoothstep(6.6,10.7,abs(high)));
    cover *= smoothstep(lid-1.62,lid+.67,high);
    float edge = 1.-smoothstep(.49,1.78,abs(high-lid));
    vec3 lid_color = vec3(.495,.245,.144)*(.817+.0163*high);
    tone = mix(tone,lid_color*(1.-.94*edge),cover);
    eye *= 1.-cover;
    vec2 iris = vec2((across+.64)*sign(bind_mm.x),bind_mm.y-1.25);
    float radius = length(iris);
    float disc = eye*(1.-smoothstep(5.82,6.78,radius));
    float amber = smoothstep(2.21,3.31,radius)*(1.-smoothstep(4.74,5.99,radius));
    float radial = atan(iris.y,iris.x+.00001);
    float rays = sin(33.*radial+.78*sin(17.*radial))*.2+.23*cos(56.*radial+radius*.63);
    vec3 honey = vec3(.106,.049,.013)*(.71+rays*detail)*(.69-.09*iris.y);
    tone = mix(tone,vec3(.009,.005,.006)+honey*amber,disc*.784);
    float line = 5.44-.0222*across*across;
    float lash = facing*(1.-smoothstep(.25,1.41,abs(high-line)))*(1.-shutter);
    tone *= 1.-.62*lash;
    vec2 glint_uv = iris+vec2(2.13,-1.14);
    float glint = eye*(1.-smoothstep(.27,1.33,length(glint_uv*vec2(.92,1.22))));
    float point = eye*(1.-smoothstep(.06,.76,length(glint_uv-vec2(4.82,-2.57))));
    float tear = eye*(1.-smoothstep(.03,.48,abs(high+4.03-.016*across*across)));
    // The two eye channels carry unbroken cloth coordinates on the mantle.
    // Recover the existing gilt at the hem and a soft sheen across the fall.
    float panel=brocade*smoothstep(.025,.134,COLOR.g)*(1.-smoothstep(.89,.99,COLOR.g));
    panel*=smoothstep(.024,.111,COLOR.r)*(1.-smoothstep(.91,.984,COLOR.r));
    panel*=smoothstep(.0,.031,tone.r-tone.g*1.53);
    float down=COLOR.g;
    float fold=.33*pleat;
    // On the mantle the glaze channel is marine silk; metal is the raised
    // gold couching. Keep the edge of the weave filtered across the folds.
    float gold=panel*smoothstep(.028,.448,orm.b);
    float silk=panel*orm.a;
    coat*=1.-panel;
    tone*=1.+panel*(.39+fold-.39*smoothstep(.51,.84,down));
    tone=mix(tone,vec3(.011,.127,.113)*(.87+fold),silk);
    float lustre=.57+1.52*tone.r+1.1*fold+.69*(detail_map.r-.5);
    tone=mix(tone,vec3(.631,.319,.091)*lustre,gold*.941);
    float nap = max(0.,1.-skin-hair-coat);
    // Decouple the baked studio highlight from the live sun. Pigment,
    // roughness and micro-normal share the same combed, mip-filtered field.
    float strand = orm.r*orm.r;
    vec3 chestnut = vec3(.0051,.0034,.0033)+vec3(.117,.071,.052)*strand;
    ALBEDO = mix(tone*(vec3(1.)+skin*vec3(-.208,-.169,.059)),chestnut,hair);
    ROUGHNESS = mix(orm.g,.521,cover)-.083*lips-.033*flush;
    // Preserve the packed groom contrast. Map the combed fibres, including
    // the short locks that share a face slot, to softer dielectric gloss.
    ROUGHNESS = mix(ROUGHNESS, .153 + .52*orm.g, hair);
    METALLIC = orm.b*(1.-hair);
    SPECULAR = clamp(fibre_response*nap+.321*skin+(.236+.223*orm.r)*hair+.405*coat+.234*eye,.236,.565);
    AO = mix(orm.r,.76+.24*orm.r,hair);
    vec2 xy = detail_map.rg*2.-1.;
    NORMAL_MAP = vec3(detail_map.rg,.5+.5*sqrt(max(0.,1.-dot(xy,xy))));
    NORMAL_MAP_DEPTH = bump_response*(1.-.35*skin);
    CLEARCOAT = coat*.47+eye*.18+disc*.16+.084*lips;
    CLEARCOAT_ROUGHNESS = .257-.083*eye;
    EMISSION = shell*orm.a*vec3(.028,.758,.831)*focus_power;
    EMISSION += vec3(.93,.927,.914)*(glint*.84+point*.371+tear*.078);

    // Deferred has no per-surface IRRADIANCE override. Resolve the diffuse
    // return here so the surveyor never casts a pool of light onto the reeds.
    float sea = smoothstep(.1,2.6,-VERTEX.y)*(1.-smoothstep(81.,103.,VERTEX.z));
    float clear = (1.-sky_state.x)*(1.-sky_state.y)*(1.-sea);
    float sun = dot(NORMAL,MAIN_LIGHT_DIRECTION);
    float sky = clamp(.65+.47*NORMAL.y-.21*sun*clear,.12,1.);
    sky *= 1.-clear*smoothstep(-.3,.61,sun);
    vec3 bounce = mix(vec3(.31,.319,.344),vec3(.28,.291,.325),sky_state.x);
    bounce = mix(bounce,vec3(.227,.287,.341),sea);
    bounce = mix(bounce,vec3(.145,.133,.154),sky_state.y);
    bounce *= mix(vec3(1.),vec3(1.08,1.09,.79),skin);
    float scatter = (1.-.82*METALLIC)*(1.+.41*skin+.26*panel);
    // The broad sky reflection breaks across the comb lines and gilt thread.
    vec3 reflected = reflect(normalize(VERTEX-CAMERA_POSITION_WORLD),NORMAL);
    float sheen = smoothstep(-.21,.65,reflected.y);
    vec3 fibres = hair*(.021+.135*strand)*sheen + ALBEDO*gold*(.31+.65*sheen);
    EMISSION += (ALBEDO*scatter+fibres)*bounce*(sky*AO*AO*mix(.18,1.,upper_body));

    // The luminous thread returns amber light only to nearby facing surfaces.
    if (thread_glow.w>0.) {
        vec3 to_thread = thread_glow.xyz-VERTEX;
        float d2 = dot(to_thread,to_thread);
        float wrap = clamp(.31+.69*dot(NORMAL,to_thread)*inversesqrt(d2+.009),0.,1.);
        float warmth = thread_glow.w*wrap*(1.-smoothstep(.035,.52,d2));
        EMISSION += ALBEDO*vec3(.313,.155,.048)*(warmth*AO);
    }
}
