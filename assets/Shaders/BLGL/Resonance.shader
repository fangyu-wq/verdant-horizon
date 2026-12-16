shader_type spatial;
render_mode gbuffer_postprocess;
uniform vec3 origin=vec3(0.0);
uniform float radius=0.0;
uniform float charge=0.0;
uniform float rain=0.;
void fragment() {
    vec3 p=VERTEX-origin;
    float d=length(p);
    float t=radius/37.;
    float reach=smoothstep(.98,2.2,d)*(1.-smoothstep(8.,17.,d));
    float skim=smoothstep(.26,.79,NORMAL.y)*(1.-smoothstep(-.77,-.21,p.y));
    if(origin.y<-.18){
        // Bioluminescence gathers in branching channels in the lee of the reef.
        vec2 q=p.xz+vec2(.43,-.16)*p.y;
        float arm=q.x+.58*sin(1.42*q.y-3.7*t)+.24*sin(3.34*q.y+2.1*q.x+5.3*t);
        float filament=pow(.5+.5*sin(arm*6.3+.72*cos(q.y*1.4)),8.);
        float bloom=exp(-abs(d-10.4*t+sin(arm*3.)*1.4)*.93);
        EMISSION+=vec3(.067,.86,1.08)*reach*skim*charge*bloom*(.11+.71*filament);
    }else{
        // Match GrassField's wind axis. Tufts catch two gusts, then settle in shadow.
        float along=dot(p.xz,vec2(.85,-.53));
        float side=dot(p.xz,vec2(.53,.85))+.23*p.y;
        float curl=side+sin(.67*along-2.8*t+side*.37)*.42+.19*sin(1.51*along-4.6*t);
        float lane=curl*1.7+.29*cos(.68*along-side*1.78-t*5.1);
        float sweep=along-t*(6.9+4.52*rain)+2.7*sin(lane*1.87);
        float gust=exp(-abs(sweep)*.68)+.44*exp(-abs(sweep+3.8)*1.46);
        float tuft=pow(.5+.5*sin(lane*4.71+along*.83+.43*cos(side+along*2.)),3.);
        float f=charge*reach*skim*gust*smoothstep(0.,5.,radius-d);
        vec3 tint=mix(vec3(.63,.46,.22),vec3(.19,.41,.54),rain);
        EMISSION+=tint*f*(.19+.81*tuft);
        ROUGHNESS*=1.-.26*f*rain;
    }
}
