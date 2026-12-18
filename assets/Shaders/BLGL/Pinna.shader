// The entire crown shares a coherent gust. Displacement vanishes at the rachis base.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
#include "Crown.shaderinc"
uniform sampler2D leaf_map : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D folds : filter_linear_mipmap,repeat_disable;
uniform vec3 tint=vec3(.72,.87,.71);
uniform float flex=.026;
uniform float alpha_cut=.4;
uniform float rain=0.;
uniform vec3 tissue=vec3(.72,.984,.51);
varying vec2 variation;
void vertex(){
    vec2 offset=VERTEX.xz-vec2(.01,.055);
    float s=clamp((length(offset)-.022)*2.47,0.,1.);
    mat3 frame=shape_crown(VERTEX,NORMAL,TANGENT,1.18*(INSTANCE_CUSTOM.y-.5));
    VERTEX=frame[0];
    NORMAL=frame[1];
    TANGENT=frame[2];
    vec3 root=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
    vec2 axis=normalize((MODEL_MATRIX*vec4(1.,0.,0.,0.)).xz);
    vec2 flow=vec2(.85,-.53);
    float phase=dot(root.xz,flow)*.76-TIME*2.84;
    float gust=sin(phase+VERTEX.x*2.37+VERTEX.z*2.81);
    float wave=sin(phase*2.41+14.7*VERTEX.z+4.7*VERTEX.y+INSTANCE_CUSTOM.x);
    float swing=flex*s*s*(.67+.66*rain);
    VERTEX.xz+=swing*(.39+.63*gust+.097*wave)*vec2(dot(axis,flow),dot(vec2(-axis.y,axis.x),flow));
    VERTEX.y+=swing*(.191*gust+.145*wave-.107*rain);
    variation=vec2(s,INSTANCE_CUSTOM.z);
}
void fragment(){
    float single=step(1.5,UV.x);
    float stem=step(3.5,UV.x);
    vec2 uv=vec2((UV.x-single-3.*stem)*.5,UV.y);
    // Filter along the narrow blade without averaging its entire length
    // into the midrib. Fade the pleat as the two sides merge into one pixel.
    vec2 dx=dFdx(uv)*vec2(.57,.91);
    vec2 dy=dFdy(uv)*vec2(.57,.91);
    float span=4.*(UV.x-2.)-2.*step(2.5,UV.x)-1.;
    float resolved=(single-stem)*(1.-smoothstep(.056,.28,fwidth(UV.x)));
    float fold=smoothstep(-.29,.29,span)*2.-1.;
    float ribLine=(1.-smoothstep(.021,.118,abs(span)))*resolved;
    vec4 leaf=textureGrad(leaf_map,uv,dx,dy);
    vec4 rib=textureGrad(folds,uv,dx,dy);
    ALPHA=mix(leaf.a,1.,stem);
    ALPHA_SCISSOR_THRESHOLD=alpha_cut;
    vec3 hue=mix(vec3(.76,.89,1.21),vec3(1.09,1.02,.79),variation.y);
    vec3 rachis=mix(vec3(.062,.04,.021),vec3(.31,.264,.107),UV.y);
    vec3 blade=mix(leaf.rgb*hue,rachis,stem)*COLOR.rgb*tint;
    blade=mix(blade,vec3(dot(blade,vec3(.23,.68,.09))),.18);
    ALBEDO=blade*(1.05+.16*ribLine-.124*rain);
    BACKLIGHT=blade*tissue*(.18+1.57*rib.b)*(1.-stem-.48*ribLine);
    ROUGHNESS=mix(rib.a+.065*ribLine,.73,stem)-.13*rain;
    SPECULAR=.313+.05*rain;
    AO=.62+.249*variation.x+.116*UV.y;
    // Match n < 0 ? -N : N, including zero, without the vector select
    // that faults at first draw on the beta.79 Vulkan / 610.88 combination.
    vec3 eye=normalize(CAMERA_POSITION_WORLD-VERTEX);
    vec3 face=NORMAL*(1.+2.*min(sign(dot(NORMAL,eye)),0.));
    vec3 ribs=(rib.x-.5)*TANGENT+(rib.y-.5)*BINORMAL;
    vec3 bent=normalize(face+(vec3(0.,.42,0.)+ribs*2.17)*(1.-stem)+.26*resolved*fold*TANGENT);
    NORMAL=normalize(bent+eye*max(0.,.34-dot(bent,eye)));
}
