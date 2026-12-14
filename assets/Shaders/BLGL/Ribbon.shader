// Sun-facing blades fold and bend in a tidal current. Blue-green meristems glow at their seams.
shader_type spatial;
// beta.79 desktop compiles its PBR backlight variant on writing BACKLIGHT.
render_mode shading_model_pbr, cull_disabled;
varying vec3 bio;
void vertex() {
    float root=clamp(VERTEX.y,0.0,1.0);
    float phase=INSTANCE_CUSTOM.x+TIME*(.92+INSTANCE_CUSTOM.z*.55);
    float sway=sin(phase+VERTEX.y*4.2)+.51*sin(.72*phase+VERTEX.y*9.0);
    VERTEX.x+=.142*sway*root*root+.042*sin(phase*.7+root*6.2)*root;
    VERTEX.z+=.068*sin(phase*.59+VERTEX.y*3.2)*root;
    bio=vec3(root,INSTANCE_CUSTOM.y,INSTANCE_CUSTOM.x);
}
void fragment() {
    float edge=pow(abs(2.0*UV.x-1.0),3.0);
    float vein=abs(UV.x-.5+.031*sin(bio.x*47.0));
    float strand=pow(1.0-clamp(vein*2.0,0.0,1.0),13.0);
    float stripe=cos(vein*31.0+bio.x*197.0+bio.z)*.5+.5;
    float buds=smoothstep(.91,.98,sin(bio.x*44.0+bio.z)*sin(22.0*UV.x+bio.x*7.0));
    // Parallel thylakoid bands. Blooms and seams stay glassy against the fibrous blade.
    float fibers=vein+stripe*.004;
    float filaments=.5+.5*sin(fibers*216.0+sin(bio.x*31.0)*.71)*(1.0-smoothstep(.002,.019,fwidth(fibers)));
    float mucilage=max(max(strand,edge*.74),max(buds,smoothstep(.93,1.0,bio.x)));
    float hot=pow(bio.x,1.36);
    vec3 stem=mix(vec3(.006,.044,.029),vec3(.064,.282,.116),bio.x);
    vec3 chlor=mix(vec3(.29,.917,.123),vec3(.068,.64,1.51),bio.y);
    chlor=mix(chlor,vec3(1.9,.18,.62),smoothstep(.80,.98,bio.y));
    ALBEDO=stem*COLOR.rgb*(.61+stripe*.23+strand*.5+filaments*.17);
    BACKLIGHT=vec3(.23,.86,.61)*(.33+bio.x*.54);
    METALLIC=.034;
    ROUGHNESS=mix(.68+.103*filaments+.058*(1.0-bio.x),.252,mucilage);
    SPECULAR=.29+.32*mucilage;
    EMISSION=chlor*(.039+edge*.16+strand*.23+buds*1.41+1.19*pow(bio.x,9.0))*hot*(.68+.30*sin(TIME+bio.z));
}
