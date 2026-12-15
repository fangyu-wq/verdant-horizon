shader_type spatial;
render_mode gbuffer_postprocess;
uniform vec3 origin=vec3(0.0);
uniform float radius=0.0;
uniform float charge=0.0;
void fragment() {
    // Wind combs the meadow in loose strands, never outlining surfaces or anatomy.
    vec3 p=VERTEX-origin;
    float d=length(p);
    float t=radius*.027;
    float along=dot(p.xz,vec2(.64,.77));
    float side=dot(p.xz,vec2(.77,-.64))+.34*p.y;
    float curl=side+sin(.67*along-2.8*t+side*.37)*.42+.19*sin(1.51*along-4.6*t);
    float lane=curl*1.7+.29*cos(.68*along-side*1.78-t*5.1);
    float sweep=along-t*9.+4.7*sin(lane*1.87);
    float gust=exp(-abs(sweep)*.46)*(.6+.4*sin(lane*7.8+along*2.3));
    float falloff=smoothstep(1.2,2.45,d)*(1.-smoothstep(7.,15.,d))*smoothstep(0.,5.,radius-d);
    // Skim the ground. The wind must not paint stripes across faces or pillars.
    float skim=smoothstep(.32,.81,NORMAL.y)*(1.-smoothstep(-.62,.14,p.y));
    float tuft=smoothstep(-.86,.71,sin(lane*3.13+along*.83)+.43*cos(side+along*2.));
    EMISSION+=charge*falloff*skim*vec3(.31,.277,.19)*gust*tuft;
}
