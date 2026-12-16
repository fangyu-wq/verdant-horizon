shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec3 spectrum=vec3(3.18,.217,.019);
uniform float ratio=0.;
uniform float energy=1.;
uniform float impulse=0.;
void fragment(){
    vec2 p=UV*2.0-1.;
    float r=length(p);
    float a=atan(p.y,p.x);
    float fade=0.;
    vec3 tint=spectrum;
    if(impulse>.5) {
        // Leave the telegraph intact; only spent shocks shear into a fading wake.
        float swell=sin(a*7.+ratio*8.)+.45*cos(a*17.-ratio*11.)+.25*sin(a*39.);
        float radius=.88+.032*swell;
        float spread=.013+.052*ratio;
        float front=exp(-abs(r-radius)/spread);
        float wake=exp(-abs(r-radius+.081+.26*ratio)*48.);
        float wisps=smoothstep(-.67,.96,swell+.52*cos(23.*a+r*87.));
        float lace=.5+.5*sin(46.*a+4.*sin(17.*a+9.*r)+38.*r-12.*ratio);
        fade=energy*(.42*front+.14*wake)*(.11+.89*wisps)*(.25+.75*lace)*(1.-smoothstep(.94,.995,r));
    } else {
        // A fixed safety perimeter, with a twin sector gauge counting down inside.
        float aa=clamp(fwidth(r),.001,.028);
        float rim=1.-smoothstep(.004,.006+aa,abs(r-.95));
        float angle=fract(.5+a*.31830989);
        float small=abs(fract(angle*36.+.5)-.5);
        float major=1.-smoothstep(.02,.046,abs(fract(angle*6.+.5)-.5));
        float ticks=(1.-smoothstep(.043,.14,small))*smoothstep(.876-.076*major,.89-.076*major,r)*(1.-smoothstep(.91,.921,r));
        float sweep=exp(-abs(angle-ratio)*91.);
        float dial=exp(-abs(r-.764)*86.)*smoothstep(ratio-.01,ratio+.01,angle);
        float steam=sin(a*11.+r*9.-ratio*12.)*.031+.017*sin(a*18.+r*15.);
        float advancing=exp(-abs(r-.18-.67*ratio-steam)*23.);
        float spill=exp(-abs(r-.95)*59.)*.051;
        tint=mix(vec3(2.72,1.22,.26),vec3(4.2,.23,.031),smoothstep(.37,.96,ratio));
        float sectors=.31+.69*smoothstep(.14,.24,abs(fract(angle*6.)-.5));
        fade=energy*(.43*rim+spill+(.14+.23*major)*ticks+.12*sectors*dial+.031*advancing+.44*sweep*smoothstep(.74,.88,r));
        fade*=1.-smoothstep(.961,1.,r);
    }
    ALBEDO=tint*fade;
    ALPHA=1.;
}
