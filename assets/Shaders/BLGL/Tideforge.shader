shader_type spatial;
render_mode shading_model_pbr, cull_back;

uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface_data : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile_m = 1.0;
uniform vec3 paint = vec3(1.0);
uniform vec3 polished = vec3(.51,.55,.57);
// Lock: centre line, first axis height, pitch and stamp radius (zero on unmarked stock).
uniform vec4 washer = vec4(0.0);
uniform vec3 hub = vec3(0.0);
// In SealArch, the shaft x/z, bottom and distance between collars (m).
uniform vec4 shaft = vec4(0.0);
// On the enamel jamb: first fin centre, vertical pitch and plaque sill (m).
uniform vec4 fins = vec4(0.0);
// Rails: clamp x/y, distance from mid-span, post (1), seat (0) or stud (-1).
uniform vec4 clampSeat = vec4(0.0);
// Assembly datums in model metres. The two index drums face opposite ways.
uniform vec2 pressZ = vec2(0.0);
uniform float dieFace = 0.;
uniform vec3 pumpBank = vec3(0.0);
uniform vec3 conveyor = vec3(0.0);
uniform float stockShade = 1.;
uniform float brightwork = 0.;
uniform vec3 oxide = vec3(.19,.059,.017);
varying vec3 stock;
varying float across;
varying vec2 turn;

void vertex() {
    stock=VERTEX;
    turn=MODEL_MATRIX[0].xz;
    // Kit.milled tags opaque stock in alpha. Only the long bevel islands have
    // a pair of vertices at V=0; interpolate from that rim to the opposite one.
    across=(1.-COLOR.a)*(1.-step(.0001,abs(UV.y)));
}

// Section of a Kit box, including the 45 degree returns at the corners.
float sectionGap(vec2 p,vec2 extent,float bevel) {
    vec2 d=abs(p)-extent;
    return max(max(d.x,d.y),.707107*(d.x+d.y+bevel));
}

#include "MachineWear.shaderinc"

void fragment() {
    // The extrusions and their bevels have separate UV islands. Project in metres
    // across them, bending the grid slowly to break up repeats on long girders.
    vec3 n=NORMAL;
    vec3 pos=VERTEX;
    if (dieFace!=0.) {
        // Indexing about Y: rotate the projection weights with the pattern.
        pos=stock;
        n.xz=vec2(dot(turn,n.xz),dot(vec2(-turn.y,turn.x),n.xz));
    }
    vec3 w=n*n;
    w=w*w;
    w/=w.x+w.y+w.z;
    vec3 wave=sin(pos.yzx*1.43+pos.zxy*.71);
    vec3 p=pos/tile_m+.07*wave+.026*sin(pos.zxy*3.39);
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
    float grime=.5+.23*wave.x+.17*wave.z+.1*sin(pos.y*.81);
    float edge=smoothstep(.06,.28,1.-max(abs(n.x),max(abs(n.y),abs(n.z))));
    // Leave the broad tool face satin. Only the narrow shoulders burnish;
    // fade the pair together before they become subpixel at riding distance.
    float facet=step(.0001,across);
    float lip=min(across,1.-across);
    float grit=smoothstep(.31,.53,orm.g+.45*(1.-orm.r));
    // Use each projection's flaking height before blending. A single oblique
    // projection stretches dirt into stripes along the leaning posts.
    float closeUp=1.-smoothstep(.009,.041,length(fwidth(stock)));
    bool machine=pressZ.x>0. || dieFace!=0. || pumpBank.z>0. || conveyor.z>0.;
    if (machine || washer.z>0. || clampSeat.z>0.) {
        vec3 grain=vec3(nx.a,ny.a,nz.a);
        vec3 flake=smoothstep(.363,.403,grain)*(1.-smoothstep(.595,.621,grain));
        grit=mix(grit,dot(w,flake),.76*closeUp);
    }
    float high=smoothstep(.61,.99,orm.r);
    float shoulder=facet*(1.-smoothstep(.09,.43,fwidth(across)));
    float hone=shoulder*(1.-smoothstep(.0,.106+.098*grit,lip));
    float satin=max(facet,(1.-COLOR.a)*edge);
    float rub=mix(.36*edge,.09+.52*hone,satin)*smoothstep(.3,.8,height+.18*grime);
    float nick=shoulder*(1.-smoothstep(.009,.09+.25*grit,lip))*high;

    float seat=0.;
    float rust=0.;
    float verdigris=0.;
    float toolDepth=0.;
    vec2 pin=vec2(0.);
    if (machine) {
        vec2 gap;
        if (pressZ.x>0.) gap=pressWear(stock,pressZ);
        else if (dieFace!=0.) gap=dieWear(stock,dieFace);
        else if (pumpBank.z>0.) gap=guardWear(stock,pumpBank);
        else gap=winchWear(stock,conveyor);
        base*=stockShade;
        slope*=1.-.61*brightwork;
        rub=max(rub,brightwork*(.69+.31*high));
        float pits=smoothstep(.09,.72,grit+.21*grime);
        seat=(1.-smoothstep(.06,.44+.78*grit,gap.x))*(.67+.33*pits);
        rust=(1.-smoothstep(.12,1.74,gap.x))*(.13+.69*pits);
        float scuff=1.-smoothstep(.02,.46+.83*grit,gap.y);
        float burnish=scuff*(.23+.77*high)*(.52+.48*smoothstep(.29,.66,height+.23*grime))*closeUp;
        nick=max(nick,burnish);
        rub=max(rub,burnish*(.53+.44*pits));
        toolDepth=-.0028*scuff*(1.-seat)*(.48+.52*grit);
    } else if (washer.z>0.) {
        pin=vec2(abs(stock.x),stock.y)-washer.xy;
        pin.y-=washer.z*round(pin.y/washer.z);
        // The rod rises 520 mm in 3984 mm. Both sides of its joint share the
        // same intersection, so dirt on the copper continues onto the paint.
        float crossRod=dot(pin,vec2(-.12943,.99159))+.00358;
        float rod=sectionGap(vec2(crossRod,stock.z+.18),vec2(.123,.105),.044);
        float block=sectionGap(vec2(pin.x,stock.z+.297),vec2(.1995,.165),.055);
        float throat=max(rod,block);
        float rim=length(pin)-.149;
        float boss=length(vec2(rim,stock.z+.462));
        float hex=max(abs(pin.x),dot(abs(pin),vec2(.5,.866)))-.07534;
        float nut=length(vec2(hex,stock.z+.528));
        float gap=min(throat,boss);
        seat=1.-smoothstep(.004,.019+.035*grit,min(gap,2.*nut));
        float scale=smoothstep(.26,.83,grit+.21*grime);
        verdigris=(1.-smoothstep(.006,.039+.052*scale,gap))*(.15+.66*scale);
        rust=(1.-smoothstep(.006,.13,throat))*(.18+.7*scale);
        // Travel scuffs stop just short of the dirty seat. The marked face
        // stays legible; only the exposed barrel lip catches the tool.
        float slide=1.-smoothstep(.04,.36,abs(block-.13));
        float railEdge=1.-smoothstep(.001,.004+.021*grit,abs(abs(crossRod)-.081));
        float band=slide*railEdge*smoothstep(.029,.083,block)*(1.-smoothstep(.002,.023,abs(stock.z+.285)));
        float barrel=1.-smoothstep(.002,.013,length(vec2(rim,stock.z+.528)));
        nick=max(nick,max(band*scale,barrel)*high*closeUp);
    } else if (fins.z>0.) {
        // The five steel fins slope down and out by 18 degrees. Dust collects
        // at the joint; runoff leaves the low tip vertically, not along the fin.
        vec2 q=vec2(abs(stock.x),stock.y)-fins.xy;
        float row=clamp(round((q.y+.32492*q.x)/fins.z),0.,4.);
        vec2 localFin=q-vec2(0.,row*fins.z);
        vec2 along=vec2(.95106,-.30902);
        vec2 d=abs(vec2(dot(localFin,along),dot(localFin,vec2(-along.y,along.x))))-vec2(.475,.06);
        float sill=fins.w-stock.y;
        float plate=abs(q.x-.13);
        float gap=min(length(max(d,vec2(0.))),length(vec2(max(plate-.52,0.),sill)));
        float front=smoothstep(.81,.99,-n.z)*(1.-smoothstep(.04,.17,abs(stock.z+1.41)));
        seat=(1.-smoothstep(.005,.054+.051*grime,gap))*front;
        float streak=texture(pigment,stock.xy*vec2(2.67,.156)).g;
        float wash=smoothstep(.21,.72,1.-streak+.23*grime)*front;
        verdigris=wash*(1.-smoothstep(.012,.11,abs(plate-.329)))*step(0.,sill)*(1.-smoothstep(.09,.97,sill));
        rust=wash*(1.-smoothstep(.015,.096,abs(q.x-.422)))*smoothstep(-.89,-.15,q.y)*(1.-smoothstep(1.22,1.32,q.y));
    } else if (clampSeat.z>0.) {
        vec2 q=vec2(abs(stock.x),stock.y)-clampSeat.xy;
        float toPost=abs(mod(stock.z,10.)-5.)-clampSeat.z;
        vec2 offset=vec2(abs(toPost)-.27,q.y+.06);
        float bolt=max(abs(offset.y),dot(abs(offset),vec2(.866,.5)))-.06928;
        // Viaduct.road's two leaning posts pivot inside level steel sockets.
        vec2 side=vec2(1.,0.);
        if (stock.x<0. && stock.z<5.) side=vec2(.80879,-.58810);
        if (stock.x>0. && abs(stock.z-17.45)<1.) side=vec2(.60614,-.79536);
        float post=sectionGap(vec2(dot(q,side),toPost),vec2(.125,.195),.07);
        float socket=sectionGap(q,vec2(.34,.29),.115);
        float joint=max(max(socket,post),.12-q.y);
        seat=1.-smoothstep(.005,.024+.064*grit,joint);
        rust=(1.-smoothstep(.014,.125,joint))*(.14+.85*grit);
        if (clampSeat.w>.5) {
            float lamp=abs(dot(q,vec2(-side.y,side.x))-1.098);
            float pits=1.-smoothstep(.575,.633,height);
            seat=max(seat,(1.-smoothstep(.004,.046+.098*pits,lamp))*(.58+.38*pits));
            float pipe=length(q-vec2(.02,.7));
            verdigris=(1.-smoothstep(.049,.105,pipe))*(1.-step(0.,toPost))*(.48+.38*pits);
        } else if (clampSeat.w<-.5) {
            float head=length(vec2(bolt,q.x+.36));
            nick=(1.-smoothstep(.001,.005+.012*grit,head))*high*closeUp;
            toolDepth=.0028*smoothstep(.0,.007,-bolt);
            seat=smoothstep(-.357,-.34,q.x);
            rust=seat*grit;
        } else {
            // The broken spans have an exposed tread with no wall to trap grit.
            float wall=step(.5,abs(mod(floor(stock.z/10.),5.)-2.));
            float foot=length(vec2(q.x+.27,stock.y-.0635));
            float recess=length(vec2(bolt,q.x+.34));
            float ring=1.-smoothstep(.003,.024+.028*grit,recess);
            float run=texture(relief,stock.zy*vec2(1.61,.17)).a;
            float drip=(1.-smoothstep(.012,.071,abs(offset.x)))*(1.-smoothstep(.593,.632,run));
            drip*=smoothstep(.052,.08,-offset.y)*(1.-smoothstep(.15,.223,-offset.y));
            float baseJoint=wall*(1.-smoothstep(.014,.113+.15*grime,foot));
            // The saddle presses onto both the top and the side of the copper cover.
            float coping=sectionGap(vec2(q.x+.01,stock.y-.33),vec2(.26,.39),.07);
            float clampGap=wall*(1.-COLOR.a)*(1.-smoothstep(.003,.025+.038*grit,abs(coping)));
            seat=max(seat,max(ring,max(baseJoint,clampGap)));
            verdigris=max(baseJoint*(.28+.46*grime),clampGap*(.45+.52*grit));
            float bloom=(1.-smoothstep(.009,.072,recess))*(.12+.79*grit);
            rust=max(rust,max(bloom,drip*(1.-smoothstep(.04,.087,abs(q.x+.34)))));
        }
    }
    // Only intact enamel takes the amber tint. Recover its wear from the two
    // metallic endpoints so the stamp can occupy the spare channel.
    float exposed=clamp((orm.b-.045)/.345,0.,1.);
    rub=max(rub,nick*(.43+.57*smoothstep(.15,.56,grit)))*(1.-seat);
    base=mix(base*mix(paint,vec3(1.),exposed),polished,rub);
    float rough=mix(orm.g+.102*(satin-hone),.26-.042*nick,rub);
    float metal=mix(orm.b,.91,rub);
    if (machine || washer.z>0. || fins.z>0. || clampSeat.z>0.) {
        float deposit=max(seat,max(verdigris,rust));
        base=mix(base,oxide,rust);
        base=mix(base,vec3(.027,.12,.088),verdigris);
        base=mix(base,vec3(.022,.015,.01),seat*(.68+.26*grit));
        rough=mix(rough,.83,deposit);
        metal*=1.-.93*deposit;
        orm.r*=1.-.63*seat;
    }

    float mark=0.;
    if (washer.w>0.) {
        // Both sizes of recessed bearing use one face. Never stamp the back or sides.
        vec2 q=pin/washer.w;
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
    if (dieFace!=0.) detail.xz=turn*detail.x+vec2(-turn.y,turn.x)*detail.z;
    float h=toolDepth;
    if (washer.w>0. || shaft.w>0.) {
        float wear=smoothstep(.08,.9,orm.r);
        float recess=smoothstep(.02,.31,mark)*wear;
        float inlay=clamp((mark-.34)*1.57,0.,1.)*wear;
        vec3 brass=mix(vec3(.68,.36,.12),vec3(1.,.71,.3),smoothstep(.3,.68,height));
        base=mix(base,vec3(.021,.065,.084),recess*.96);
        base=mix(base,brass,inlay);
        rough=mix(mix(rough,.39,recess),.24+.12*grime,inlay);
        metal=mix(mix(metal,.34,recess),.65,inlay);
        h=.0021*inlay-.0012*recess;
    }
    if (machine || washer.w>0. || shaft.w>0. || clampSeat.w<-.5) {
        // Stamp recesses and rubbed edges are cut at a physical depth.
        vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
        vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
        float det=dot(dx,u);
        float fade=(machine || clampSeat.w<-.5) ? closeUp : 1.;
        detail-=(u*dFdx(h)+v*dFdy(h))*sign(det)*fade/max(abs(det),1.e-8);
    }
    float low=(1.-smoothstep(11.96,12.8,VERTEX.y))*(1.-abs(n.y));
    ALBEDO=base*COLOR.rgb*(1.13-.29*grime-.13*low);
    ROUGHNESS=clamp(rough+.14*(grime-.5)+.08*low,.16,.97);
    METALLIC=metal;
    AO=orm.r;
    NORMAL=normalize(NORMAL+detail+BINORMAL*(.44*hone*(2.*across-1.)));
}
