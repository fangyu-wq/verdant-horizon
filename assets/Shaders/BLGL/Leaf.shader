// Light leaks through the thin leaves and breaks up on the woody midrib.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
uniform sampler2D leaf_map : source_color,filter_linear_mipmap;
uniform sampler2D folds : filter_linear_mipmap, repeat_disable;
uniform vec3 tint=vec3(.72,.87,.71);
uniform float flex=.026;
uniform float alpha_cut=.4;
uniform float rain=0.;
uniform float wax=.595;
uniform float canopy=1.;
uniform vec3 tissue=vec3(.72,.984,.51);
varying vec2 crown;
varying vec3 sky;
void vertex() {
    vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float gust=dot(pos.xz,vec2(.85,-.53))*.76-TIME*2.84;
    float f=INSTANCE_CUSTOM.x+pos.x*1.13+pos.z*1.71+TIME*3.43;
    vec3 ray=(MODEL_MATRIX*vec4(VERTEX.x,.48,VERTEX.z,0.)).xyz;
    sky=normalize(ray);
    float open=smoothstep(.17,1.05,VERTEX.y+.49*length(VERTEX.xz));
    crown=vec2(open,INSTANCE_CUSTOM.z);
    float bend=flex*UV.y*UV.y*(.45+.55*open)*(1.-.74*step(1.5,UV.x))*(1.+.87*rain);
    vec2 axis=normalize((MODEL_MATRIX*vec4(1.,0.,0.,0.)).xz);
    vec2 wind=vec2(.85,-.53)*(.54+.67*sin(gust));
    VERTEX.xz+=bend*vec2(dot(axis,wind),dot(vec2(-axis.y,axis.x),wind));
    VERTEX.y+=bend*(.35*sin(f)+.19*cos(2.77*f+gust));
}
void fragment() {
    float single=step(1.5,UV.x);
    vec2 uv=UV-vec2(2.*single,0.);
    vec4 leaf=texture(leaf_map,uv);
    vec3 rib=texture(folds,uv).rgb;
    ALPHA=mix(leaf.a,1.,single);
    ALPHA_SCISSOR_THRESHOLD=alpha_cut;
    float edge=abs(uv.x-.5);
    float vein=1.-smoothstep(.012,.061,edge);
    float pleat=cos(uv.y*64.-edge*10.)*(1.-smoothstep(.009,.065,fwidth(uv.y)));
    vec3 fresh=mix(vec3(.043,.11,.089),vec3(.154,.236,.118),smoothstep(.087,.996,crown.x));
    fresh*=.74+.29*uv.y+.19*vein+.022*pleat+.13*rib.b;
    rib=mix(rib,vec3(.5+.346*(uv.x-.5),.5+.06*pleat,.54+.48*edge-.29*vein),single);
    vec3 age=mix(vec3(.743,.941,1.26),vec3(1.23,1.028,.78),crown.y);
    vec3 living=mix(leaf.rgb,fresh,single)*age*tint*COLOR.rgb;
    ALBEDO=living*(1.15+.091*crown.x-.127*rain);
    ROUGHNESS=wax+.159*rib.b-.137*rain;
    SPECULAR=.173+.079*crown.x+.093*rain;
    AO=.653+.212*crown.x+.122*UV.y;
    BACKLIGHT=living*tissue*(.17+1.52*rib.b)*(.82+.33*crown.x);
    vec3 crease=(rib.x-.5)*TANGENT+(rib.y-.5)*BINORMAL;
    vec3 eye=normalize(CAMERA_POSITION_WORLD-VERTEX);
    // A standing banana leaf is a single sheet. Flipping its normals up
    // like a spray of tree leaves would split the blade at every vertical fold.
    vec3 sheet=dot(NORMAL,eye)<0.?-NORMAL:NORMAL;
    vec3 facing=NORMAL.y<0.?-NORMAL:NORMAL;
    vec3 bent=normalize(mix(sheet+.22*sky+crease,facing+1.191*sky+crease*2.04,canopy));
    // Keep the canopy's sky bias, but don't let a bent normal point through
    // the back of the leaf and turn a whole blade into a grazing reflection.
    NORMAL=normalize(bent+eye*max(0.,mix(.48,.32,canopy)-dot(bent,eye)));
}
