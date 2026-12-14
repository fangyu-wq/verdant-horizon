shader_type spatial;
render_mode shading_model_pbr, cull_back;

uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface_data : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile_m = 1.0;
uniform vec3 paint = vec3(1.0);
uniform vec3 polished = vec3(.51,.55,.57);
// In the Lock mesh, centre line, first axis height, pitch and washer radius (m).
uniform vec4 washer = vec4(0.0);
uniform vec3 hub = vec3(0.0);
// In SealArch, the shaft x/z, bottom and distance between collars (m).
uniform vec4 shaft = vec4(0.0);
varying vec3 stock;

void vertex() {
    stock=VERTEX;
}

void fragment() {
    // The extrusions and their bevels have separate UV islands. Project in metres
    // across them, bending the grid slowly to break up repeats on long girders.
    vec3 n=NORMAL;
    vec3 w=n*n;
    w=w*w;
    w/=w.x+w.y+w.z;
    vec3 wave=sin(VERTEX.yzx*1.43+VERTEX.zxy*.71);
    vec3 p=VERTEX/tile_m+.07*wave+.026*sin(VERTEX.zxy*3.39);
    vec2 x=p.zy*vec2(1.,-1.);
    vec2 y=p.xz*vec2(1.,-1.);
    vec2 z=p.xy*vec2(1.,-1.);
    vec3 base=w.x*texture(pigment,x).rgb+w.y*texture(pigment,y).rgb+w.z*texture(pigment,z).rgb;
    vec4 orm=w.x*texture(surface_data,x)+w.y*texture(surface_data,y)+w.z*texture(surface_data,z);
    vec4 nx=texture(relief,x);
    vec4 ny=texture(relief,y);
    vec4 nz=texture(relief,z);
    // Map OpenGL +u,+v back onto each projection plane, then remove the component
    // along the geometric normal. Flat texels leave even diagonal faces unchanged.
    vec3 slope=w.x*vec3(0.,nx.g-.5,nx.r-.5)+w.y*vec3(ny.r-.5,0.,ny.g-.5)+w.z*vec3(nz.r-.5,nz.g-.5,0.);
    float height=dot(w,vec3(nx.a,ny.a,nz.a));
    float grime=.5+.23*wave.x+.17*wave.z+.1*sin(VERTEX.y*.81);
    float edge=smoothstep(.06,.28,1.-max(abs(n.x),max(abs(n.y),abs(n.z))));
    float rub=edge*smoothstep(.3,.8,height+.18*grime)*.36;
    // Only intact enamel takes the amber tint. Recover its wear from the two
    // metallic endpoints so the stamp can occupy the spare channel.
    float exposed=clamp((orm.b-.045)/.345,0.,1.);
    base=mix(base*mix(paint,vec3(1.),exposed),polished,rub);
    float rough=mix(orm.g,.26,rub);
    float metal=mix(orm.b,.91,rub);

    float mark=0.;
    if (washer.w>0.) {
        // Both sizes of recessed bearing use one face. Never stamp the back or sides.
        vec2 q=vec2(abs(stock.x)-washer.x,mod(stock.y-washer.y+.5*washer.z,washer.z)-.5*washer.z)/washer.w;
        if (abs(stock.x)<hub.z) q=(stock.xy-hub.xy)/hub.z;
        mark=texture(surface_data,.5+q*vec2(.5,-.5)).a;
        mark*=(1.-smoothstep(.96,1.,length(q)))*smoothstep(.91,.99,-n.z);
    } else if (shaft.w>0.) {
        vec2 axis=vec2(abs(stock.x),stock.z)-shaft.xy;
        vec2 band=vec2(atan(axis.x,-axis.y)*.318309886,(shaft.z-stock.y)/shaft.w);
        vec2 du=dFdx(band);
        vec2 dv=dFdy(band);
        // Only the angular coordinate jumps at the back seam, by two repeats.
        du.x-=2.*round(.5*du.x);
        dv.x-=2.*round(.5*dv.x);
        mark=textureGrad(surface_data,band,du,dv).a;
        mark*=1.-smoothstep(.23,.29,length(axis));
    }
    vec3 detail=2.*(slope-n*dot(n,slope));
    if (washer.w>0. || shaft.w>0.) {
        float wear=smoothstep(.08,.9,orm.r);
        float recess=smoothstep(.02,.31,mark)*wear;
        float inlay=clamp((mark-.34)*1.57,0.,1.)*wear;
        vec3 brass=mix(vec3(.68,.36,.12),vec3(1.,.71,.3),smoothstep(.3,.68,height));
        base=mix(base,vec3(.021,.065,.084),recess*.96);
        base=mix(base,brass,inlay);
        rough=mix(mix(rough,.39,recess),.24+.12*grime,inlay);
        metal=mix(mix(metal,.34,recess),.65,inlay);
        // Differentiate the stamp in metres, independently of the weather projections.
        float h=.0021*inlay-.0012*recess;
        vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
        vec3 u=cross(dy,n),v=cross(n,dx);
        float det=dot(dx,u);
        detail-=(u*dFdx(h)+v*dFdy(h))*sign(det)/max(abs(det),1.e-8);
    }
    float low=(1.-smoothstep(11.96,12.8,VERTEX.y))*(1.-abs(n.y));
    ALBEDO=base*COLOR.rgb*(1.13-.29*grime-.13*low);
    ROUGHNESS=clamp(rough+.14*(grime-.5)+.08*low,.16,.97);
    METALLIC=metal;
    AO=orm.r;
    NORMAL=normalize(n+detail);
}
