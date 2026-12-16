// Flexible sugar kelp. The same current reaches neighbouring holdfasts at different times.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
#include "Brush.shaderinc"
uniform sampler2D fibres : filter_linear_mipmap, repeat_disable;
uniform vec4 diver=vec4(0.);
varying vec4 bio;
void vertex() {
    vec3 root=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
    vec2 axis=normalize((MODEL_MATRIX*vec4(1.,0.,0.,0.)).xz);
    float bed=.47+.26*sin(.57*root.x+.33*root.z+sin(.81*root.z))+.27*cos(.88*root.z-root.x*.21);
    float t=clamp(VERTEX.y,0.,1.);
    float shoal=smoothstep(3.4,9.4,abs(root.x+26.)+1.43*sin(root.z*.51+root.x*.17));
    float tall=smoothstep(.46,.97,bed+.31*INSTANCE_CUSTOM.y+.11*shoal);
    float scale=.108+(.48+.41*shoal)*tall;
    float wave=dot(root.xz,vec2(.38,-.15))-.942478*TIME+t*4.2;
    float surge=.109+.113*sin(wave)+.046*cos(wave*2.+INSTANCE_CUSTOM.x);
    vec2 bend=vec2(surge,.047*sin(wave+.67));
    VERTEX.xz*=.32+.67*tall;
    VERTEX.xz+=vec2(dot(axis,bend),dot(vec2(-axis.y,axis.x),bend))*t*t*scale;
    VERTEX.y*=scale;
    // Test the actual frond in the current: its holdfast can be ten metres
    // below a passing hand. The inverse transpose accounts for unequal scales.
    vec3 site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    vec4 wake=brush_field(site,.62,1.+.19*INSTANCE_CUSTOM.y+.24*(1.-t));
    float free=smoothstep(.0,.32,t)*min(1.,INSTANCE_CUSTOM.w*scale*.34);
    vec3 drift=wake.xyz*vec3(1.19,.27,1.19)*free;
    drift.y-=.073*dot(drift.xz,drift.xz);
    vec3 shift=transpose(MODEL_NORMAL_MATRIX)*drift;
    // Keep depth and colour passes on the same grid without stepping the normals.
    VERTEX+=floor(shift*8192.+.5)/8192.;
    NORMAL.y-=dot(NORMAL.xz,shift.xz)*1.54;
    bio=vec4(t,bed*.44+INSTANCE_CUSTOM.z*.56,INSTANCE_CUSTOM.y,free*wake.w);
}
void fragment() {
    vec4 skin=texture(fibres,vec2(UV.x,UV.y*.81+.18*bio.z));
    float rib=1.-smoothstep(.007,.056,abs(UV.x-.5));
    float edge=smoothstep(.39,.5,abs(UV.x-.5));
    float tint=smoothstep(.15,.76,bio.y+.29*(skin.g-.5));
    vec3 leaf=mix(vec3(.017,.168,.132),vec3(.269,.34,.075),tint);
    leaf=mix(leaf,vec3(.376,.158,.036),smoothstep(.69,.91,bio.y));
    vec3 tissue=leaf*COLOR.rgb*(.43+.79*skin.g+.37*skin.r+.43*edge+.49*rib);
    ALBEDO=tissue;
    BACKLIGHT=leaf*(.49+.43*skin.a);
    ROUGHNESS=.54-.22*skin.r+.14*skin.b;
    SPECULAR=.34;
    float glint=smoothstep(.49,.91,skin.g+.25*skin.a)*(.056+.49*edge+.34*rib);
    EMISSION=tissue*(.046+.21*bio.x*bio.x+.16*edge)+vec3(.043,.47,.36)*glint*bio.w;

    // The wake parts the plants physically. Only veil what still crosses
    // the sightline to the swimmer, never the cast shadow or the far bed.
    vec3 line=diver.xyz-CAMERA_POSITION_WORLD;
    vec3 delta=VERTEX-CAMERA_POSITION_WORLD;
    float span=length(line);
    float depth=dot(delta,line)/max(.001,span);
    float radius=length(delta-line*(depth/max(.001,span)));
    float nearLens=1.-smoothstep(.67,1.53,length(delta));
    float across=1.-smoothstep(.45,.9,radius-.037*depth);
    float front=1.-smoothstep(span-.66,span+.02,depth);
    float follow=diver.w*(1.-smoothstep(4.9,6.,span));
    ALPHA=IN_SHADOW_PASS ? 1. : 1.-max(nearLens,across*front)*follow;
    ALPHA_HASH_SCALE=1.;
}
