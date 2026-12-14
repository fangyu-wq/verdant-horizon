shader_type spatial;
render_mode gbuffer_postprocess;
uniform vec3 origin=vec3(0.0);
uniform float radius=0.0;
uniform float charge=0.0;
void fragment() {
    // Five scallops for the five flowers. Only trail the true interaction front.
    vec3 p=VERTEX-origin;
    float d=length(p);
    vec2 dir=p.xz/max(.001,length(p.xz));
    float x=dir.x;
    float bloom=.5+.5*x*(5.+x*x*(16.*x*x-20.));
    float wake=radius-d;
    float width=.22+.009*d;
    float petal=wake-min(d*.13,2.9)*bloom;
    float edge=exp(-abs(petal)/width);
    float echo=exp(-abs(petal-.81-1.32*bloom)*2.7);
    float rim=1.-clamp(abs(dot(normalize(VIEW),NORMAL)),0.,1.);
    float light=exp(-abs(petal)*.34)*rim*rim;
    vec3 sea=mix(vec3(.028,.484,.423),vec3(.426,.937,.772),bloom);
    EMISSION+=charge*smoothstep(0.,.28,wake)*(sea*(edge*1.35+.53*light)+vec3(.79,.62,.28)*echo*.64);
}
