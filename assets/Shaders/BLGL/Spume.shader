// The rim coasts outwards while thinner sectors of the sheet tear and fall back.
shader_type spatial;
render_mode shading_model_particle_unlit, blend_mix, depth_draw_never, cull_disabled;
uniform sampler3D eddies : repeat_enable, filter_linear;
uniform highp sampler2D opaque : hint_depth_texture;
varying vec4 sheet;
void vertex(){
    float u=INSTANCE_CUSTOM.x;
    float h=VERTEX.y;
    vec2 direction=VERTEX.xz;
    float a=atan(direction.y,direction.x);
    float skew=.87*sin(a*4.+.2)+.51*cos(a*11.);
    float scallop=.5+.5*cos(a*15.+skew*2.+.17*h);
    float spur=.5+.5*sin(a*29.+skew+u*2.);
    float crest=.69+.29*skew+.43*scallop+.34*spur+.21*sin(a*3.);
    float lift=4.*u*max(0.,1.-u);
    float arc=h*(.32+.13*skew+.13*scallop)+.43*h*h*h;
    float radius=.36+u*1.29+lift*arc+.092*sin(17.*a+h*4.+u*1.7)*h;
    VERTEX.xz=direction*radius+vec2(.47,-.14)*u*h;
    VERTEX.y=mix(-.59,.19+lift*crest-1.28*u*u,h)+.094*sin(h*12.+a*8.)*h*lift;
    sheet=vec4(direction,h,u);
}
void fragment(){
    float age=sheet.w;
    float h=sheet.z;
    vec3 field=vec3(sheet.xy*.33,h*.24-age*.19);
    vec2 n=texture(eddies,field).rg;
    vec2 film=texture(eddies,field*4.8+.14*n.x).gr;
    vec2 fizz=texture(eddies,field*17.6+.19*film.g).gr;
    float lace=.68*n.x+.28*n.y+.48*film.x+.29*film.y;
    float thin=lace-.55*h-.63*age+.61*(fizz.x-.47);
    float holes=smoothstep(.12,.23,thin);
    float rim=.46*smoothstep(.926,.987,h)+exp(-abs(thin-.19)*19.);
    vec3 normal=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    vec3 eye=normalize(CAMERA_POSITION_WORLD-VERTEX);
    float glint=pow(1.-min(1.,abs(dot(normal,eye))),3.);
    float raw=texture(opaque,SCREEN_UV).r;
    vec4 at=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
    float z=abs((VIEW_MATRIX*vec4(VERTEX,1.)).z);
    float clip=smoothstep(.0,.11,abs(at.z/at.w)-z)*smoothstep(.21,1.38,z);
    // A colour grab would put the crest behind the ocean pass on beta.79.
    float sky=clamp(.56+.55*reflect(-eye,normal).y,.0,1.);
    vec3 env=mix(vec3(.012,.081,.092),vec3(.34,.62,.72),sky);
    float froth=.09+.48*glint+.51*rim+.21*smoothstep(.64,.98,lace);
    ALBEDO=env*.37+vec3(.57,.82,.93)*froth*(.25+fizz.y+.32*film.y);
    ALPHA=clip*holes*COLOR.a*smoothstep(.07,.47,h)*clamp(.26+rim*.39+glint,.0,.71);
}
