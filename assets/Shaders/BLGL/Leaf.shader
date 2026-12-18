// Light leaks through the thin leaves and breaks up on the woody midrib.
shader_type spatial;
render_mode shading_model_pbr, cull_disabled;
#include "Crown.shaderinc"
#include "Brush.shaderinc"
uniform sampler2D leaf_map : source_color,filter_linear_mipmap,repeat_disable;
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
    mat3 frame=shape_crown(VERTEX,NORMAL,TANGENT,canopy*1.18*(INSTANCE_CUSTOM.y-.5));
    VERTEX=frame[0];
    NORMAL=frame[1];
    TANGENT=frame[2];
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
    if(canopy<.5) {
        frame=brush_stem(VERTEX,NORMAL,TANGENT,MODEL_MATRIX,crown.y,.74);
        VERTEX=frame[0];
        NORMAL=frame[1];
        TANGENT=frame[2];
    }
}
void fragment() {
    float single=step(1.5,UV.x);
    // A whole shoot uses [0,1], a young or old blade uses [2,2.5] or
    // [2.5,3]. Rosette is a separate full sheet and has no atlas pages.
    vec2 uv=vec2(mix(UV.x,(UV.x-single)*.5,canopy),UV.y);
    vec2 dx=dFdx(uv)*(1.-.24*canopy);
    vec2 dy=dFdy(uv)*(1.-.24*canopy);
    vec4 leaf=textureGrad(leaf_map,uv,dx,dy);
    vec4 rib=textureGrad(folds,uv,dx,dy);
    ALPHA=leaf.a;
    float distant=smoothstep(.023,.18,fwidth(UV.y));
    ALPHA_SCISSOR_THRESHOLD=alpha_cut+canopy*(.051-.137*distant);
    vec3 age=mix(vec3(.743,.941,1.26),vec3(1.23,1.028,.78),crown.y);
    vec3 living=leaf.rgb*age*tint*COLOR.rgb;
    living=mix(living,vec3(dot(living,vec3(.23,.68,.09))),.19*canopy);
    vec3 eye=normalize(CAMERA_POSITION_WORLD-VERTEX);
    float back=1.-smoothstep(-.09,.09,dot(NORMAL,eye)*NORMAL.y);
    float underside=back*canopy;
    ALBEDO=living*(1.15+.091*crown.x-.127*rain+canopy*.072+.32*underside);
    ROUGHNESS=mix(wax+.159*rib.b,rib.a+.049+.087*back,canopy)-.137*rain;
    SPECULAR=.173+.079*crown.x+.093*rain+canopy*(.069-.053*back);
    AO=mix(.653+.212*crown.x+.122*UV.y,.814+.123*crown.x+.053*UV.y,canopy);
    BACKLIGHT=living*tissue*(.17+(1.52+canopy*(.43+.71*back))*rib.b)*(.82+.33*crown.x);
    vec3 crease=(rib.x-.5)*TANGENT+(rib.y-.5)*BINORMAL;
    // A standing banana leaf is a single sheet. Flipping its normals up
    // like a spray of tree leaves would split the blade at every vertical fold.
    // Match n < 0 ? -N : N, including zero, without the vector select
    // that faults at first draw on the beta.79 Vulkan / 610.88 combination.
    vec3 sheet=NORMAL*(1.+2.*min(sign(dot(NORMAL,eye)),0.));
    vec3 blade=sheet+sky*(.84-.49*single)+crease*(1.57+.62*single);
    vec3 bent=normalize(mix(sheet+.22*sky+crease,blade,canopy));
    // Keep the canopy's sky bias, but don't let a bent normal point through
    // the back of the leaf and turn a whole blade into a grazing reflection.
    NORMAL=normalize(bent+eye*max(0.,mix(.48,.32,canopy)-dot(bent,eye)));
}
