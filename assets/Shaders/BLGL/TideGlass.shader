// A sealed pool under the brass bezel. West stores a tide; east passes three waves.
shader_type spatial;
render_mode shading_model_clearcoat;
uniform sampler2D salt : filter_linear_mipmap, repeat_enable;
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
instance uniform vec4 tide = vec4(0.); // clock, step (west = 0), stored water, release
varying vec2 dial;

void vertex() {
    dial=VERTEX.xz/.872;
}

void fragment() {
    float t=tide.x;
    float east=step(.5,tide.y);
    float fill=tide.z;
    float fire=1.-smoothstep(.02,.65,tide.w);
    float r=length(dial);
    vec2 d=dial/max(.001,r);
    float a=atan(d.y,d.x);
    float bevel=smoothstep(.94,1.,r);
    float aa=clamp(fwidth(r),.001,.032);

    // Two depths of moving water. The brass scale stays still on top of the lens.
    vec2 drift=texture(ripples,dial*.61+vec2(.051,-.081)*t).rg-.5;
    vec2 p=dial+.045*drift-.079*VIEW.xz*(1.-bevel);
    float turn=3.87*length(p)+t*.66;
    vec2 spiral=vec2(p.x*cos(turn)-p.y*sin(turn),p.x*sin(turn)+p.y*cos(turn));
    vec3 flecks=texture(salt,spiral*.68+.07*drift).rgb;
    vec3 foam=texture(salt,p*2.71+flecks.gb*.25+vec2(0.,t*.063)).rgb;
    float water=length(p)+.13*(flecks.g-.5)+.03*(foam.g-.5);
    float crest=sin(water*24.+t*4.16+1.43*sin(3.*a+water*8.+t*1.71));
    float surf=pow(.5+.5*crest,5.)*(.21+.89*foam.r);
    float wake=exp(-abs(water-.46-.18*fill)*5.4);
    float pool=(.09+flecks.r*.26+foam.g*.17+surf*.53)*wake+.079*water;
    float fillLine=water-.16-.69*fill;
    pool+=fill*(.31*exp(-16.*abs(fillLine))+.22*(1.-smoothstep(-.04,.04,fillLine)));

    // Read the charge from either side of a standing character, even in glare.
    float sweep=abs(a)*.31830989;
    float loaded=1.-smoothstep(fill-.008,fill+.008,sweep);
    float arc=1.-smoothstep(.026,.029+aa,abs(r-.89));
    float major=pow(.5+.5*cos(a*12.),13.);
    float ticks=pow(.5+.5*cos(a*72.),4.)*smoothstep(.795-.061*major,.808-.061*major,r)*(1.-smoothstep(.844,.85,r));
    float ring=exp(-abs(r-.978)*78.)+.51*exp(-abs(r-.708)*86.);
    float relay=.5+.5*cos(t*4.1-2.0944*tide.y);
    float x=dial.x;
    float y=dial.y-.082*sin(x*8.+tide.y);
    float waves=pow(.5+.5*cos(y*46.),3.)*(1.-smoothstep(.134,.174+aa,abs(y)))*(1.-smoothstep(.26,.45,abs(x)));
    float glint=exp(-abs(sweep-fill)*33.)*smoothstep(.66,.87,r);
    vec3 sea=vec3(.053,1.38,1.71);
    vec3 sun=vec3(2.43,1.11,.27);
    vec3 scale=mix(sea*.31,sun,loaded);
    scale=mix(scale,sea*(.63+.59*relay),east);
    vec3 marks=scale*(arc+.64*ticks)+sun*(.33*ring+.44*glint*(1.-east)+.51*east*waves);
    vec3 well=mix(vec3(.01,.63,.83),vec3(.31,1.24,1.16),smoothstep(.17,.72,surf))*pool;
    // A spent lamp leaves a low gold pilot line. The valve can recall a single step.
    vec3 afterglow=sun*fill*(.085*arc+.033*ticks);
    vec3 surge=sea*fill*4.*fire*(1.-fire)*exp(-abs(r-.21-.73*fire)*11.);
    ALBEDO=vec3(.008,.036,.053)+vec3(.043,.13,.16)*pool*fire;
    EMISSION=mix(afterglow,marks+well*(1.-smoothstep(.65,.87,r)),fire)+surge;
    NORMAL=normalize(NORMAL+vec3(drift.x,0.,drift.y)*.084+vec3(d.x,0.,d.y)*bevel*.21);
    METALLIC=.14;
    ROUGHNESS=.16+foam.g*.071;
    CLEARCOAT=.78;
    CLEARCOAT_ROUGHNESS=.091;
}
