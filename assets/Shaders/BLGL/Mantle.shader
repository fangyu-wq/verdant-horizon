// The split sun, carried on an ochre ground. A woven echo of the heliostat.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D stain : filter_linear_mipmap,repeat_enable;
float edge(float d,float w) { return 1.0-smoothstep(w,w+.0035,abs(d)); }
void fragment() {
    vec2 st=vec2(UV.x,1.0-UV.y);
    vec2 z=vec2(abs(st.x-.5),st.y-.443);
    float pattern=texture(stain,st*vec2(1.4,.61)).r;
    float wear=texture(stain,st*vec2(3.3,6.8)).g;
    vec3 iris=vec3(.017,.237,.228);
    vec3 lapis=vec3(.009,.057,.066);
    vec3 fire=mix(vec3(.421,.059,.027),vec3(.851,.249,.051),pattern);
    vec3 pearl=vec3(.976,.729,.271);
    float border=max(smoothstep(.372,.38,z.x),smoothstep(.822,.826,st.y));
    vec3 ink=mix(fire,iris,border);
    ink=mix(ink,lapis,step(.438,z.x)+step(.97,st.y)*step(z.x,.431));
    float band=max(edge(z.x-.446,.011),edge(st.y-.926,.015));
    float teeth=step(.44,fract((st.x+st.y*.2)*28.0))*edge(st.y-.87,.017);
    float d=length(z*vec2(1.0,1.184));
    float a=atan(z.x,z.y);
    float orbit=edge(d-.154,.012)+edge(d-.182,.006)+edge(d-.061,.023);
    float fins=step(.58,fract(a*6.366))*edge(d-.219,.021);
    float dive=edge(z.x-(.304-z.y)*.332,.022)*smoothstep(-.01,.07,z.y)*(1.0-smoothstep(.25,.33,z.y));
    float rays=edge(z.x-.02,.013)*edge(z.y+.113,.202);
    float oar=edge(z.y+.29-z.x*.43,.013)*step(.061,z.x)*step(z.x,.343);
    ink=mix(ink,lapis,1.0-smoothstep(.129,.141,d));
    ink=mix(ink,pearl,clamp(orbit+fins+band+dive+teeth+rays+oar,0.0,1.0)*(.812+.188*smoothstep(.084,.467,wear)));
    float yarn=.5+.5*cos(1256.64*st.x)*sin(1050.0*st.y);
    ALBEDO=ink*(.782+.242*wear+.093*yarn)*COLOR.rgb;
    ROUGHNESS=.762;
    SPECULAR=.23;
    AO=.88;
    BACKLIGHT=ALBEDO*vec3(.83,.55,.42);
    NORMAL=normalize(NORMAL+vec3(.039*(yarn-.5),.025*(wear-.5),0.0));
}
