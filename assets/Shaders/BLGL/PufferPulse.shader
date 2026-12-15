// The two latitudes close on the equator before the pressure front leaves the shell.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
varying vec3 pulse;
varying vec3 radial;

void vertex() {
    pulse=INSTANCE_CUSTOM.xyz;
    radial=VERTEX;
}

void fragment() {
    vec3 n=normalize(radial);
    float t=pulse.x;
    float a=atan(n.z,n.x);
    float edge=abs(dot(n,VIEW));
    float rim=exp(-edge*edge*62.);
    float swell=sin(7.*a+6.*t)+.53*cos(13.*a-9.*t)+.19*sin(35.*a-18.*t);
    float latitude=abs(n.y-.009*swell);
    float foam=.56+.44*sin(a*19.+n.y*53.+11.*t);
    float shimmer=.1+.9*smoothstep(-.65,1.,swell+foam*.33);
    float light=0.;
    float pearls=0.;
    if (pulse.y<.5) {
        float inward=abs(latitude-.74*(1.-t*t));
        float braid=exp(-inward*127.)+.06*exp(-inward*24.);
        float dial=exp(-latitude*138.)+.1*exp(-latitude*35.);
        float teeth=smoothstep(.72,.94,cos(36.*a))*exp(-abs(latitude-.045)*89.);
        float gather=smoothstep(0.,.13,t)*(.63+.56*t);
        light=(.16*rim*shimmer+.48*braid*shimmer+.43*dial+.34*teeth)*gather;
        // Pairs of bright rivets meet when the two valves close.
        pearls=exp(-inward*inward*2400.-15.*(1.-cos(12.*a+3.6*t)))*gather;
    } else {
        float fold=edge-.27-.061*swell;
        float wake=exp(-abs(fold)*53.)+.49*exp(-abs(fold-.1)*64.);
        float comb=exp(-latitude*54.)*foam;
        light=(.89*rim+.74*wake+.43*comb)*(.22+.73*shimmer);
        pearls=pow(foam,11.)*rim*shimmer;
    }
    // Leave the sentry's eyes and the swimmer visible through the near hemisphere.
    float strength=pulse.z*smoothstep(.61,1.94,length(VERTEX-CAMERA_POSITION_WORLD));
    strength*=1.-.96*smoothstep(.7,.955,edge);
    ALBEDO=(vec3(.42,1.95,2.26)*light+vec3(2.3,2.21,1.18)*pearls)*strength;
    ALPHA=1.;
}
