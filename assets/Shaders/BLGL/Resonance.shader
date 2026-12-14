shader_type spatial;
render_mode gbuffer_postprocess;
uniform vec3 origin=vec3(0.0);
uniform float radius=0.0;
uniform float charge=0.0;
void fragment() {
    float d=distance(VERTEX,origin);
    float delta=d-radius;
    float edge=max(.18,.003*d);
    float wave=exp(-abs(delta)*1.72/edge);
    float line=exp(-abs(delta+1.35)*6.0);
    float tail=(1.0-smoothstep(-1.0,0.0,delta))*exp(-abs(delta)*.12);
    float contour=pow(1.0-abs(dot(normalize(VIEW),NORMAL)),2.0);
    float lattice=smoothstep(.82,1.0,cos(VERTEX.y*19.0));
    vec3 light=vec3(1.0,.48,.06)*(3.15*wave+.83*line+(.11+.84*contour+.12*lattice)*tail);
    ALBEDO*=1.0-.22*charge*tail;
    EMISSION+=light*charge;
}
