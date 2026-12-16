// Creased metal scale with a cooling fracture edge. The mesh tumbles in 3D.
shader_type spatial;
render_mode shading_model_particle_unlit, cull_back;
void vertex(){
    VERTEX.x*=.75+.47*VERTEX.z;
    VERTEX.z+=.38*VERTEX.x;
    VERTEX.y+=.27*VERTEX.x;
}
void fragment(){
    vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    vec3 view=normalize(CAMERA_POSITION_WORLD-VERTEX);
    float glint=pow(abs(dot(n,normalize(view+vec3(.51,.83,.17)))),17.);
    float rim=pow(1.-clamp(abs(dot(n,view)),0.,1.),3.);
    vec2 edge=min(UV,1.-UV);
    float torn=1.-smoothstep(.013,.095,min(edge.x,edge.y));
    vec3 alloy=vec3(.037,.053,.081)+vec3(.62,.74,.93)*(glint+.36*rim);
    ALBEDO=alloy+COLOR.rgb*COLOR.a*(.072+.83*torn);
}
