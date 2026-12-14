// Compact 16-bit growth sites. Expand to native transform rows, pigment, lightmap, animation parameters.
shader_type compute;
workgroup_size(64,1,1);
uniform sampler2D growth_sites : filter_nearest;
uniform vec4 species = vec4(0.0);
readwrite typed buffer vec4 plants[];

void compute() {
    uint id=GLOBAL_INVOCATION_ID.x;
    uint offset=id*6u;
    if (offset+5u<bufferLength(plants)) {
        ivec2 tc=ivec2(int(id%256u)*2,int(id/256u));
        vec4 high=floor(texelFetch(growth_sites,tc,0)*255.0+.5);
        vec4 low=floor(texelFetch(growth_sites,tc+ivec2(1,0),0)*255.0+.5);
        vec4 values=high*256.0+low;
        vec3 pos=values.xyz/vec3(32.0,128.0,32.0)-vec3(1024.0,128.0,1024.0);
        float sy=values.w/1024.0;
        vec4 dice=fract(low*vec4(.13574,.17837,.11721,.12423)+high.wzyx*.007384);
        dice+=dot(dice,dice.wzxy+31.429);
        dice=fract((dice.xxyz+dice.yzxx)*dice.zwyx);
        // The dry rock convex hulls use the same exactly representable byte arithmetic in Traverse.
        if (species.w>0.5) {
            dice=mod(low*vec4(37.,83.,151.,193.)+low.zwxy*vec4(179.,37.,91.,133.)+
                high.yzxw*vec4(113.,169.,71.,99.),vec4(256.))/256.;
        }
        float angle=dice.x*6.2831853;
        float sn=sin(angle);
        float cs=cos(angle);
        float sx=sy*species.x*(.74+.56*dice.y);
        float sz=sy*species.y*(.78+.53*dice.w);
        float lean=species.z*(dice.z-.5);
        float ca=cos(lean);
        float sa=sin(lean);
        plants[offset+0u]=vec4(cs*sx,-sn*sa*sy,sn*ca*sz,pos.x);
        plants[offset+1u]=vec4(0.0,ca*sy,sa*sz,pos.y);
        plants[offset+2u]=vec4(-sn*sx,-cs*sa*sy,cs*ca*sz,pos.z);
        plants[offset+3u]=vec4(mix(vec3(.66,.74,.57),vec3(1.12,1.04,.98),dice.w)*(.83+dice.z*.29),1.0);
        plants[offset+4u]=vec4(1.0,1.0,.0,.0);
        plants[offset+5u]=vec4(dice.z*6.2831853,dice.y,dice.w,sy);
    }
}
