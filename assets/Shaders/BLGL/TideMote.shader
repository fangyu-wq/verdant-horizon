// A travelling pilot light, seen at arm's length and across the gallery.
shader_type spatial;
render_mode shading_model_unlit, cull_disabled;
uniform sampler2D nacre : filter_linear_mipmap,repeat_enable;
varying vec3 shell;
varying float stroke;
varying vec2 fold;
void vertex() {
    shell=VERTEX;
    float phase=TIME*7.6+dot(MODEL_MATRIX[3].xyz,vec3(.27,.32,.14));
    stroke=sin(phase);
    fold=vec2(0.);
    if (COLOR.g>.2) {
        // Each foil is hinged under the cap. The tip follows the leading edge.
        float u=(abs(shell.x)-.19)/.71;
        float v=shell.y+.5;
        float beat=sin(phase-1.47*u+.72*(1.-u)*v);
        fold=vec2(u,v);
        float fan=sin(3.14159*u);
        VERTEX.y=.01+.18*u+(.025+.42*fan)*(v-.42)+.37*beat*u;
        VERTEX.z=-.06+(.023+.26*fan)*(v-.5)+.18*u+.19*fan+.019*cos(18.85*v)*fan;
        VERTEX.x*=1.-.081*u*beat*beat-.087*(1.-v)*fan;
    } else if (COLOR.b>.2) {
        float u=(-shell.y-.3)/.72;
        fold=vec2(u,shell.z+.5);
        VERTEX.x=sign(shell.x)*(.091+.31*u*u+.088*sin(u*4.6)+.14*shell.z*(1.-.97*u));
        VERTEX.z=.24*u+.17*u*sin(phase-u*3.4)+.081*shell.z;
        VERTEX.y+=u*(.1*stroke+.36*shell.z*(1.-u));
    }
}
void fragment() {
    vec3 amber=vec3(1.56,.57,.088);
    vec3 glint=vec3(2.52,1.91,.88);
    vec3 sea=vec3(.016,.87,1.14);
    vec3 dark=vec3(.002,.012,.053);
    // Collapse the brass filigree to a single light instead of shimmering far away.
    float close=1.-smoothstep(.019,.089,length(fwidth(shell)));
    vec3 grain=texture(nacre,shell.xy+.36*shell.z+vec2(.045*TIME,0.)).rgb;
    vec3 light;
    if (COLOR.r>.2) {
        float facing=clamp(abs(dot(NORMAL,VIEW)),0.,1.);
        float a=atan(shell.z,shell.x+.0001);
        float span=abs(sin(a*2.));
        float y=shell.y;
        float lamp=exp(-abs(y-.081*stroke+.019)*5.)*(.19+.81*facing*facing);
        float edge=pow(1.-facing,3.);
        float waist=abs(y+.306-.103*span*span);
        float rib=1.-smoothstep(.966,.997,span);
        float hood=smoothstep(.25,.38,y-.053*cos(8.*a));
        float inner=(.21+.79*lamp)*(.19+.78*rib)*(1.-.87*hood);
        light=dark+sea*(inner*(.38+.89*grain.r)+.76*edge)+vec3(.57,1.,.88)*lamp*lamp;
        float seam=1.-smoothstep(.012,.025,waist);
        float wire=1.-smoothstep(.002,.011,abs(waist-.048));
        float brass=max(1.-rib,max(seam,.47*wire))*smoothstep(-.5,-.28,y);
        float polish=.5+.5*cos(7.*a+1.6*stroke+7.*y);
        vec3 gold=amber*(.18+.86*polish*polish)+glint*edge;
        light=mix(light,gold,brass*close);
        light+=glint*(smoothstep(.43,.53,y)+.43*exp(-abs(y-.36-.038*cos(8.*a))*103.));
        // Four compass windows, each with a bright point suspended in the glass.
        vec2 point=vec2(span*1.84,abs(y-.034)*6.);
        float star=1.-smoothstep(.24,.37,point.x*point.y*7.+.32*point.x+.21*point.y);
        float rim=exp(-abs(length(point)-.772)*24.);
        light+=glint*(star*(1.+.37*stroke)+.39*rim)*close;
        light+=sea*(1.-close)*.51;
    } else {
        float u=fold.x;
        float v=fold.y;
        float spine=.5+.5*cos(v*18.85+.48*sin(4.*u));
        float tip=smoothstep(.63,1.,u);
        float vane=pow(spine,8.);
        float border=1.-smoothstep(.037,.074,min(v,1.-v));
        vec3 foil=mix(dark,sea,(.11+.53*spine)*(.37+.71*grain.g));
        if (COLOR.g>.2) {
            float band=abs(u-.74+.16*v+.043*spine);
            float seam=1.-smoothstep(.014,.038,band);
            light=mix(foil,amber*(.1+.58*spine),smoothstep(.62,.83,u));
            light+=glint*(.26*tip+.58*border+.36*seam)+amber*(.41*vane+.31*(1.-close));
        } else {
            light=mix(sea*.41,amber+.48*glint,tip)*(.66+.37*spine)+glint*.31*border;
        }
    }
    ALBEDO=light*(.89+.11*stroke);
}
