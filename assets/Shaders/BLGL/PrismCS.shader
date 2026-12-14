// GPU readback for the project's HDR reflection baking tool.
shader_type compute;
workgroup_size(8,8,1);
uniform sampler2D radiance : filter_nearest;
writeonly buffer vec4 snapshot[];
void compute() {
    uvec2 p=GLOBAL_INVOCATION_ID.xy;
    snapshot[p.y*256u+p.x]=texelFetch(radiance,ivec2(p),0);
}
