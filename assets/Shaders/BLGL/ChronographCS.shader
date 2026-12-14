// Exact single-mip copy of a decoded VideoScreen3D texture. The twin gold arcs
// on the instrument are a clock with one unique angle per encoded frame.
shader_type compute;
workgroup_size(8,8,1);
uniform sampler2D transmission : filter_nearest;
uniform writeonly image2D page : format_rgba8;
writeonly buffer float chronograph[];
void compute() {
    ivec2 id=ivec2(GLOBAL_INVOCATION_ID.xy);
    imageStore(page,id,texelFetch(transmission,id,0));
    if (id.y==0 && id.x<360) {
        float a=float(id.x)*.01745329252;
        vec2 v=vec2(cos(a),sin(a));
        float gold=0.0;
        for (int i=0;i<4;i++) {
            ivec2 p=ivec2(vec2(648.5,345.5)+(235.5+float(i))*v);
            vec3 rgb=texelFetch(transmission,p,0).rgb;
            gold=max(gold,rgb.r-rgb.b);
        }
        chronograph[id.x]=clamp((255.0*gold-50.0)*.015,0.0,1.0);
    }
}
