"""Strata-aware growing sites. No mesh replication: the GPU scatters true models from these density fields."""
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates
from PIL import Image
import Coast

ROOT=Path(__file__).resolve().parents[2]
target=ROOT/"assets"/"Textures"/"Habitat"
target.mkdir(exist_ok=True,parents=True)
raw=Coast.TMP/"headland.raw"
if not raw.exists():
    raw.parent.mkdir(parents=True,exist_ok=True)
    Coast.terrain(False)
elev=np.fromfile(raw,'<f4').reshape(2049,2049)
slope=np.hypot(*np.gradient(elev))
rng=np.random.default_rng(51819)
u=rng.uniform
smooth=Coast.smooth

def sample(x,z,field=elev):
    return map_coordinates(field,[1024-z,x+1024],order=1)
def spine(z):
    return -26-7*np.sin((z+124)*.046)*smooth(-128,-160,z)
def store(name,pixels):
    Image.fromarray(np.asarray(pixels,np.uint8)).save(target/(name+'.png'),compress_level=6)
    (target/(name+'.xml')).write_text('<texture>\n<srgb enable="false"/>\n<mipmap enable="false"/>\n'
        '<filter mode="'+('bilinear' if name.startswith(('Meadow','Sward','Carmine')) else 'nearest')+'"/>\n'
        '<address coord="u" mode="clamp"/>\n<address coord="v" mode="clamp"/>\n</texture>\n',encoding='utf8')

def flowers(i,j):
    a=(np.arange(1024,dtype=np.float32)+.5)/4
    x,z=np.meshgrid(a+(i-4)*256,(j-3)*256-a)
    y=sample(x,z)
    b=sample(x,z,slope)
    fine=np.cos(.47*x+np.cos(z*.87))*.5+np.sin(z*.75+np.sin(x*.33))*1.14
    lush=smooth(1,3,y)*smooth(1.2,.39,b)*smooth(-338,-305,z)
    d=np.abs(x-spine(z)+fine*.23)
    path=smooth(1.06,3.1,d+fine*.27)
    dist=np.minimum.reduce([((x-ax)/rx)**2+((z-az)/rz)**2 for ax,az,rx,rz in [
        (-31,-239,5.7,10),(-36,-230,6.5,11),(-24,-225,4.5,7.2),(-40,-249,11.2,6.5),
        (-14,-211,6.1,9.7),(-52,-223,7.4,13),(-27,-195,5,7),(-35,-168,7,15),
        (-48,-181,8,5),(-19,-258,4,7),(-11,-151,3.,8.)]])
    tuft=.15*np.sin(3.52*z+np.cos(x*3.24))+.27*np.cos(2.83*x+np.sin(z*.86))+.08*np.sin(x*17.21+z*8.46)
    reds=smooth(1.52,.46,dist+fine*.29+tuft)*lush
    reds*=np.clip(.82+tuft*.52,.5,1)
    tendrils=dist+.127*fine+.44*tuft+.129*np.sin(3.75*x-2.11*z)
    reds=np.maximum(reds,lush*smooth(1.83,.87,tendrils)*np.clip(.59+tuft*.89,.15,.92))
    reds=np.maximum(reds,lush*smooth(1.08,.75,dist)*.806)
    base=(.84+.13*fine)*lush*(.025+.975*path)*(1-.77*reds)
    bloom=(.42+.30*np.cos(.26*x+z*.05+np.sin(.12*z))+.16*fine+.19*np.sin(.16*z+x*.17))
    buds=smooth(.09,.88,bloom)*lush*(1-reds*.95)*path
    white=smooth(.32,.75,.56+.34*np.sin(x*.47+z*.025+np.sin(.23*z))+.24*fine)*base
    # The traffic-worn part of the trail grows short blades first, then rosettes, then long grass.
    # Keep the old wide perennials and add a fine fringe. Both banks use world coordinates, so no
    # visible seam follows a region edge. All field data is authored in linear space.
    scatter=.31*np.sin(6.9*z+2.7*x+fine)+.18*np.cos(x*8.2-3.7*z)+.14*tuft
    border=d+.38*fine+.36*scatter+.078*np.cos(2.*z-3*x)
    rim=smooth(.59,1.68,border)*smooth(4.8,2.7,d)
    # Bare earth between clumps rather than single blades growing through rock.
    seam=smooth(.58,1.34,border+tuft*.48)*smooth(2.72,1.79,d)
    base=np.maximum(base,lush*np.maximum(rim*(.78+.51*scatter+.41*tuft),.96*seam)*(1.-.71*reds))
    base*=smooth(.19,.43,base+path*.46)
    white=np.maximum(white,lush*rim*(1.-reds)*smooth(.31,1.49,.58+tuft+scatter+fine)*.58)
    drift=np.sin(z*.234+x*.14+np.cos(x*.13))+np.sin(.46*x-.82*z+fine)
    ripple=np.sin(1.82*z+.68*x+fine)+.54*np.cos(3.7*x-1.12*z+drift)
    blanket=np.clip(.799+.094*fine+.094*tuft+.095*drift+.122*ripple,.49,1.)
    shell=smooth(1.13,3.01,border+.094*tuft)
    # Individual blades at the sand line used to be as tall as the whole
    # tussock. Let the sward follow the shoulders of the actual root clumps.
    clump=smooth(.07,.68,base+path+reds)
    height=np.maximum(.073,blanket*(.365+.635*shell)+.212*scatter)*(.07+.93*clump)
    dry=np.maximum(0.,.063+.125*drift+.11*ripple+.064*b)*(.17+.83*shell)
    dry+=.39*(1.-clump)
    empty=np.zeros_like(y)
    # Short trifoliate plants beneath the first row of blades. Use the same
    # support as Meadow.r so the baked cell bounds include every occupied site.
    mat=smooth(.53,1.13,border+.13*scatter)*smooth(3.26,1.48,d)
    mat*=smooth(-.91,.62,ripple+.68*drift+scatter)+.27
    mat*=smooth(.012,.213,base)*smooth(-312,-296,z)*smooth(-124,-144,z)
    # Let the narrow turf reach the toe of the bank, not the wide blades.
    # These layers use different density falloffs against the same soil mask.
    mat=np.maximum(mat,smooth(.052,.47,base)*smooth(3.45,1.37,d)*smooth(-312,-296,z)*smooth(-124,-144,z))
    # Meadow.readBounds uses whole 16 m cells from the baked meadow map.
    if i==3:
        trail=(reds>0)|(mat>0)
        assert not np.any(trail & ((x< -80)|(z< -320)|(z> -112))), 'Trail outside grass culling bounds'
        assert not np.any((mat>.067)&(base<.5/255)), 'Turf outside baked meadow coverage'
    def ctrl(label,h,s,cover=empty):
        values=np.dstack([h,s,cover,empty])
        store(f'{label}{i}{j}',np.clip(values,0,1)*255+.5)
    ctrl('Sward',height,dry,mat)
    sites=None
    if i==3:
        # The full stealth footprint is still tall enough to cover a crouching figure.
        protected=smooth(1.37,.89,dist)
        edge=smooth(.067,.721,reds)
        hummock=smooth(-1.54,1.21,ripple+.8*drift+tuft)
        crown=.112+(.39+.416*hummock)*edge*smooth(1.92,.52,dist)+.24*tuft+.114*scatter
        crown=np.maximum(.116,np.maximum(crown,(.752+.24*hummock)*protected))
        straw=smooth(.32,1.96,.74*drift-.51*ripple+.28*scatter)*.61+.12*(1.-protected)
        ctrl('Carmine',crown,straw)
        # Exchange the two flat corollas for paired, folded ones along the
        # entire footpath. Fade by habitat, never by distance to a camera.
        bank=smooth(10.7,5.92,np.abs(x-spine(z)))*smooth(-302,-289,z)*smooth(-133,-153,z)
        weight=(13*buds+18*white)*bank
        take=(weight>.25)&(y>2.7)&(b<.7)&(d>.81)
        sites=np.stack([x[take],z[take],height[take],weight[take]])
        buds*=1.-bank
        white*=1.-bank
    store(f'Meadow{i}{j}',np.clip(np.dstack([base,reds,buds,white]),0,1)*255+.5)
    return sites

def encode(name,x,y,z,h,count,mask,source=rng,clusters=None):
    candidates=np.flatnonzero(mask)
    if len(candidates)<count: raise RuntimeError(f'{name} has {len(candidates)} sites, need {count}')
    picks=source.choice(candidates,count,replace=False)
    x,y,z,h=x[picks],y[picks],z[picks],h[picks]
    if clusters is not None:
        x,y,z,h=np.hstack(((x,y,z,h),clusters))
    vec=np.stack([x*32+32768,y*128+16384,z*32+32768,h*1024],axis=-1)
    assert vec.min()>=0 and vec.max()<65535
    vec=np.rint(vec).astype(np.uint16)
    blob=np.empty((len(vec),2,4),np.uint8)
    blob[:,0,:]=(vec>>8)
    blob[:,1,:]=(vec&255)
    store(name,blob.reshape((-1,512,4)))
    print(name,len(vec),'height',np.round([np.min(h),np.median(h),np.max(h)],2))

def cuticle():
    """One linear lookup per leaf: longitudinal relief, pigment, dry edges and thin tissue."""
    detail=np.random.default_rng(73204)
    v,u=np.mgrid[0:1024,0:256].astype('f4')
    u=(u+.5)/256.-.5
    v=(v+.5)/1024.
    def field(rows,cols):
        return map_coordinates(detail.standard_normal((rows,cols),dtype='f4'),
                               [v*rows,(u+.5)*cols],order=3,mode='reflect')
    edge=np.abs(u)
    ridge=np.exp(-((u+.006*np.sin(v*12.))/.023)**2)
    salt=field(28,12)
    speck=field(191,53)
    # Parallel ribs converge towards the point. Wider veins interrupt the fine fibres.
    warp=u*(1.+.102*v*v)+.009*field(7,4)
    fibres=field(13,91)+.69*field(6,42)
    ribs=np.cos(58.*warp+.57*field(5,6))
    veins=ridge+.159*ribs+.072*fibres
    relief=.5-1.42*np.gradient(veins,axis=1)
    pigment=.466+.247*veins+.052*fibres+.053*salt+.039*speck+.078*field(6,4)
    dry=smooth(.73,1.18,.52*v+.93*edge+.112*salt+.054*speck)*smooth(.34,.89,v)
    thin=.48+.46*smooth(.37,.495,edge)-.315*ridge+.059*speck-.077*ribs
    data=np.dstack((relief,pigment,dry,thin))
    Image.fromarray(np.rint(255*np.clip(data,0.,1.)).astype('u1')).save(target/'Cuticle.png')

def panicle():
    """Bent branchlets with individual silky awns. R = seed coat, G = exposed fibres,
    B = lateral curl. Dilate all three under the coverage channel for the distant mips.
    """
    from PIL import ImageDraw
    from scipy.ndimage import distance_transform_edt
    u=np.random.default_rng(57191).uniform
    image=Image.new('RGBA',(1024,4096))
    draw=ImageDraw.Draw(image)
    def strand(x,y,dx,dy,bow,thick,shade,fuzz):
        path=[]
        for k in range(8):
            t=k/7.
            path.append((int(512+1024*(x+t*(dx+bow*(1.-t)))),int(4096*(y+t*dy))))
        ink=(int(255*shade),int(255*fuzz),int(128+u(-95,95)),255)
        for k in range(7):
            draw.line(path[k:k+2],ink,width=max(1,round(thick*(1-k*.15))))
    strand(0,.014,.002,.914,0.,26,.37,.056)
    for j in range(57):
        y=u(.026,.786)
        side=(-1)**j
        dx=side*(1.-y)**.96*u(.104,.416)
        dy=min(.926-y,u(.103,.274))
        arc=dx*u(-.47,.36)
        tone=u(.32,.76)
        strand(0,y,dx,dy,arc,9,tone,.16)
        for _ in range(23):
            t=u(.07,.96)
            a=t*(dx+arc*(1.-t))
            b=y+t*dy
            rise=min(u(.044,.139),(.986-b)*.91)
            tip=rise*(dx/dy+u(-1.17,1.34))
            tip=np.clip(tip,-.486-a,.486-a)
            strand(a,b,tip*.51,rise*.47,0.,u(5.,15.),tone*u(.81,1.26),u(.245,.64))
            strand(a,b,tip,rise,u(-.012,.012),u(1.5,5.),u(.64,.98),u(.62,1.))
    r=np.array(image.resize((512,2048),Image.Resampling.LANCZOS))
    idx=distance_transform_edt(r[:,:,3]<103,return_distances=False,return_indices=True)
    r[:,:,:3]=r[idx[0],idx[1],:3]
    Image.fromarray(r).save(target/'Panicle.png')
    (target/'Panicle.xml').write_bytes((target/'Cuticle.xml').read_bytes())

def tidegrass():
    # Feathered seed heads follow the same short grass and red cover controls.
    # Their own stream leaves the plants, trees and physics rocks deterministic.
    rng_grass=np.random.default_rng(27227)
    u=rng_grass.uniform
    z=u(-303,-139,90000)
    d=rng_grass.choice([-1.,1.],len(z))*(.71+u(0.,1.,len(z))**1.85*23.)
    x=spine(z)+d
    y=sample(x,z)
    rows=np.clip(((-z-256*np.floor(-z/256))*4).astype(int),0,1023)
    cols=np.clip(((x+256)*4).astype(int),0,1023)
    def field(name,c):
        values=np.zeros_like(x)
        for j in (2,3):
            use=(np.floor(-z/256)==3-j)&(x<0.)
            with Image.open(target/f'{name}3{j}.png') as im:
                values[use]=np.asarray(im)[rows[use],cols[use],c]/255.
        return values
    red=field('Meadow',1)
    green=field('Meadow',0)
    salt=field('Sward',0)
    bank=field('Carmine',0)*smooth(.08,.67,red)
    windrow=np.cos(.83*z+1.4*x+np.sin(2.4*z))+.74*np.sin(3.51*x-z*.737)
    patch=.17+.83*smooth(-.52,1.4,windrow)
    verge=smooth(3.05,1.11,np.abs(d))
    keep=(y>2.7)&(sample(x,z,slope)<.66)&(np.abs(d)>.72)
    keep&=u(0.,1.,len(z))<patch*np.clip(1.32*green+1.85*red,0,1)*(.73+.91*verge)
    h=(.188+.418*salt+.983*bank+.024*verge*(1.-bank))*u(.69,1.2,len(z))
    encode('Tidegrass',x,y-.023,z,h,8448,keep,rng_grass)

def littoral():
    # Two independent finite populations restricted to land, separate from every pre-existing
    # random stream. The much smaller tide-pool flowers grow in shelves of related colours.
    rng_edge=np.random.default_rng(992301)
    u=rng_edge.uniform
    n=16384
    az=u(0.,np.pi*2,n)
    z=u(-288,-133,n)
    side=np.where(np.sin(az)<0.,1.,-1.)
    bank=.37*np.sin(2.73*z)+.24*np.sin(.615*z+2.3*np.cos(z*.51))
    radius=1.26+u(0.,2.83,n)**1.25+bank
    x=spine(z)+radius*side
    y=sample(x,z)
    vel=(1.+np.cos(x*2.17+z*.273)+np.sin(2.13*z)+np.sin(.87*z+x*3.11))
    keep=(y>2.81)&(sample(x,z,slope)<.81)&(vel+u(0.,.7,n)>.72)&(radius>.954)
    # Mature flowers rise above the blades in the middle of a patch; shorter
    # rosettes grow out across the sand. Keep the pollinators' stream intact.
    h=u(.158,.386,n)*(.71+.43*smooth(1.12,2.54,radius))*(.9+.112*vel)
    encode('Eveningstar',x,y-.007,z,h,2304,keep,rng_edge)
    # Higher banks have richer flowers and more butterfly traffic. Stay clear of the head-on path.
    z=u(-302,-143,n)
    x=spine(z)+side*(2.05+u(0.,4.,n)**2)
    y=sample(x,z)
    h=u(.105,.178,n)
    clear=(sample(x,z,slope)<.61)&(y>4.)&(np.sin(z*.29+x*.12)+np.cos(x*.172)>.23)
    encode('Skipper',x,y+u(.37,1.36,n),z,h,256,clear,rng_edge)

def silversides():
    # Open water above the holdfasts, the two bells and the gap beneath the ray.
    # Seed separately so the schools cannot change any of the land populations.
    stream=np.random.default_rng(7969)
    banks=[]
    for x,y,z,angle,count in [(-25,-7.1,11,.41,88),(-30,-5.3,23,-.31,99),
                              (-22,-10.1,29.5,.14,76),(-26,-12.8,18.85,-.47,45),
                              (-36.4,-6.2,15.5,-.52,56),(-14,-5.15,32,.58,55),
                              (-42,-9.53,27,-.75,44),(-26,-6.1,34,.03,49)]:
        # Taper each ribbon at the ends and keep a body length between neighbours.
        p=stream.uniform(-1,1,(count*12,3))
        a,b,c=p[np.sum(p*p,axis=1)<1].T
        along=a*(2.27+.023*count)
        rise=b*.64+.51*np.sin(a*3.1+angle*4)
        across=c*.82+.46*np.sin(a*4.2)
        school=np.empty((count,3))
        i=0
        for point in np.stack([along,rise,across],axis=1):
            if np.any(np.sum((school[:i]-point)**2,axis=1)<.32**2): continue
            school[i]=point
            i+=1
            if i==count: break
        assert i==count
        a,b,c=school.T
        banks.append((x+a*np.cos(angle)-c*np.sin(angle),y+b,z+a*np.sin(angle)+c*np.cos(angle),
                      stream.uniform(.147,.172,count)))
    return np.hstack(banks)

def aquatic():
    n=155000
    z=u(-68,114,n)
    x=u(-113,85,n)
    y=sample(x,z)
    phase=np.sin(.34*x+np.sin(.18*z))+.68*np.sin(.21*z-x*.17)+.23*np.sin(x*.71+z*.42)
    passage=(np.abs(x+26)<4.68+1.1*np.cos(z*.21))&(z>-12)
    interior=(np.abs(x+26)<13.01)&(z>38)&(z<78)
    blocked=interior|((np.abs(x+26)<12)&(z>99))|((np.abs(x+26)<6)&(z<3))
    safe=(y< -4)&(y> -27)&(~blocked)&(sample(x,z,slope)<1.02)
    dense=(phase+u(-.98,.84,n)>.13)|((np.abs(x+26)<22)&(z>-5)&(z<44))
    h=np.minimum(-y-u(1.43,4.28,n),u(3.67,11.17,n)+phase*1.46)
    suitable=safe&(~passage)&dense&(h>1.83)
    # Currents scour the two bell clearings, leaving short fans instead of a bald patch.
    # Preserve positions, the instance count and the RNG stream used by every other species.
    sweep=np.maximum(smooth(9.4,4.9,np.hypot(x+46,z-14)),
                     smooth(9.6,5.1,np.hypot(x+7,z-31.5)))
    # Keep the side approaches to both bells legible from the main swim lane.
    for ax,az,bx,bz in ((-26,1,-46,14),(-26,14,-46,14),(-46,14,-7,31.5),
                       (-26,31.5,-7,31.5),(-7,31.5,-26,49)):
        dx,dz=bx-ax,bz-az
        u0=np.clip(((x-ax)*dx+(z-az)*dz)/(dx*dx+dz*dz),0,1)
        d=np.hypot(x-ax-dx*u0,z-az-dz*u0)+.394*phase
        sweep=np.maximum(sweep,smooth(5.2,2.17,d))
    h=h+(np.minimum(h,np.maximum(1.94,-y-11.9)+.637*np.sin(x*5.8+z*.43))-h)*sweep
    encode('Kelp',x,y-.22,z,h,15360,suitable)
    encode('Fans',x,y-.14,z,u(.36,2.76,n),4096,safe&(phase>.15)&(z<101))
    encode('Fry',x,y+u(1.38,9.52,n),z,u(.18,.46,n),2048,(y< -12)&(~blocked)&(z> -13),clusters=silversides())
    encode('Drift',x,u(-13.5,-2,n),z,u(.009,.051,n),7680,(y< -13)&(np.abs(x+26)<38)&(z> -9))

def coast():
    banks=np.hstack([flowers(3,j) for j in (2,3)])
    for j in (2,3): flowers(4,j)
    # The two offsets share the native flower density, not the same position.
    # Scatter independently of the stones, trees, pollinators and cover zones.
    seeds=np.random.default_rng(53109)
    px,pz,scale,weight=np.tile(banks,(1,2))
    px=px+seeds.uniform(-.109,.109,len(px))
    pz=pz+seeds.uniform(-.109,.109,len(pz))
    # Sheltered pockets carry the flower heads above the blades. Adjacent plants
    # are still in bud, allowing banks of leaf colour between drifts of flowers.
    tide=np.sin(px*1.21+.5*np.sin(2.41*pz))+.72*np.cos(pz*1.87-.412*px)+.47*np.cos(px*3.9+pz*2.1)
    height=(.124+.604*np.minimum(scale,1.))*seeds.uniform(.714,1.19,len(px))
    height*=.37+.73*smooth(-1.1,.94,tide)
    pick=seeds.uniform(0.,31.,len(px))<weight
    encode('Saltbloom',px,sample(px,pz)-.012,pz,height,13824,pick,seeds)
    n=460000
    x=u(-531,516,n)
    z=u(-475,503,n)
    x[:n//6]=u(-111,61,n//6)
    z[:n//6]=u(-298,-119,n//6)
    y=sample(x,z)
    rise=sample(x,z,slope)
    meadow=(np.abs(x+26)<95)&(z< -116)&(z> -349)
    openland=((np.abs(x+26)<27)&(z>90)&(z<158))|(np.hypot(x+26,z-204)<23)
    openland|=(((x-165)/11)**2+((z-9)/15)**2<1)
    margin=np.abs(x-spine(z))
    road=((margin<11)&meadow)|((np.abs(x+26)<10)&(z> -158)&(z<120))
    outcrops=(np.sin(x*.044+np.sin(z*.18))+np.cos(z*.081-x*.055)+np.sin(z*.042-x*.029))
    dry=(y>1.2)&(y<133)&(~road)&(~openland)
    woods=dry&(rise<1.72)&(outcrops>-.28)&((~meadow)|(margin>34))&(np.arange(n)>n//6)
    encode('Banyan',x,y-.63,z,np.minimum(18.6,u(4.84,13.55,n)+outcrops*2.3),5120,woods)
    palms=dry&(y<46)&(rise<1.2)&(outcrops>-.54)&(np.hypot(x+26,z+135)<307)&(margin>12)
    palms=palms&((~meadow)|(np.arange(n)>n//6-900))
    encode('Sago',x,y-.22,z,u(5.89,14.3,n),768,palms)
    gravel=(~openland)&(y> -18.4)&(rise<2.4)&(np.hypot(x+13,z+50)<274)
    gravel&=(~meadow)|((margin>3.9)&(np.arange(n)>n//6-5400))
    gravel&=~((z> -120)&(z<111)&(np.abs(x+26)<15.6))
    h=u(.31,2.93,n)*np.where(meadow,.65,1.32)
    encode('Scree',x,y-.11*h,z,h,4096,gravel)
    bluffs=(~meadow)&(~openland)&(~road)&(y> -5.1)&(rise>.46)&(np.hypot(x-24,z-76)<415)
    h=np.minimum(27.,u(5.1,17.05,n)+rise*2.34)
    encode('Ridge',x,y-1.22,z,h,1792,bluffs)
    vivid=(np.abs(x+27)<66)&(z< -123)&(z> -307)&(margin>3.35)&(rise<.95)
    leafy=vivid&(outcrops+u(-1.18,1.18,n)>.08)
    encode('Ginger',x,y-.065,z,u(.4,1.63,n),2048,leafy)
    encode('Stones',x,y-.017,z,u(.08,.38,n),4096,vivid|(meadow&(margin<3.6)&(z> -268)))

def understory():
    """Integrate subpixel vegetation over half-metre patches on the actual headland.
    R canopy and concavity occlusion, G alpine moss/loam, B red sedge, A elevation.
    Coordinates match the growth sites and the WorldTerrain rows, north to south.
    """
    from scipy.ndimage import gaussian_filter
    a=(np.arange(2048,dtype=np.float32)+.5)*.5-512.
    x,z=np.meshgrid(a,-a)
    height=sample(x,z)
    grade=sample(x,z,slope)
    # Every canopy samples its real base and footprint. The low sun remains fully
    # dynamic: only a short range loss of hemispherical light is baked into red.
    contacts=np.zeros_like(height)
    for kind,diam,shade in [('Banyan',.953,1.),('Sago',.535,.71),('Ridge',.963,.87),('Scree',1.41,.56)]:
        with Image.open(target/(kind+'.png')) as image:
            blob=np.asarray(image,dtype=np.float32).reshape(-1,2,4)
        sites=blob[:,0,:]*256.+blob[:,1,:]
        for sx,_,sz,h in sites:
            cx,cy=(sx/32.-512.)*2.-.5,(1536.-sz/32.)*2.-.5
            size=diam*h/1024.
            x0,x1=max(0,int(cx-size)),min(2048,int(cx+size)+2)
            y0,y1=max(0,int(cy-size)),min(2048,int(cy+size)+2)
            if x0>=x1 or y0>=y1: continue
            dy,dx=np.ogrid[y0:y1,x0:x1]
            d=((dx-cx)**2+(dy-cy)**2)/(size*size)
            contacts[y0:y1,x0:x1]+=shade*(np.maximum(0.,1.-d)**2)
    occlusion=1.-np.exp(-contacts*1.418)
    hollow=gaussian_filter(height,11)-height
    occlusion=np.maximum(occlusion*.85,smooth(.0,3.34,hollow)*.624)
    # A separate seed keeps edits to the aerial palette independent of placements.
    detail=np.random.default_rng(721615)
    def surface(s):
        return map_coordinates(detail.standard_normal((s+1,s+1),dtype=np.float32),
                               [(512.-z)*s/1024.,(x+512.)*s/1024.],order=3,mode='reflect')
    lace=surface(337)*.21+surface(71)*.37+surface(21)*.19
    moss=smooth(1.6,8.,height)*smooth(158.,83.,height)*smooth(2.69,.216,grade+lace*.71)
    moss*=np.clip(.64+.46*lace+occlusion*.73,0.,1.)
    carmine=np.zeros_like(height)
    for i in (3,4):
        for j in (2,3):
            with Image.open(target/f'Meadow{i}{j}.png') as image:
                field=np.asarray(image,dtype=np.float32).reshape(512,2,512,2,4).mean((1,3))/255.
            r,c=(5-j)*512,(i-2)*512
            carmine[r:r+512,c:c+512]=field[:,:,1]
            moss[r:r+512,c:c+512]+=field[:,:,0]*.366+field[:,:,2]*.212
            # Dark, humus-rich seams beneath the actual clumps. Leave the bare
            # trail unpainted, including gaps along its irregular shoulders.
            patch=np.s_[r:r+512,c:c+512]
            verge=smooth(9.,4.,np.abs(x[patch]-spine(z[patch])))
            verge*=smooth(-310.,-294.,z[patch])*smooth(-126.,-153.,z[patch])
            litter=np.maximum(field[:,:,0]*.88,field[:,:,1])
            occlusion[patch]=np.maximum(occlusion[patch],verge*litter)
    # At height, a bank is a patchwork of clumps and gaps. Preserve the density
    # ramp across each fringe but break up the solid cores into leaf-sized mottling.
    rows=np.s_[1248:1680,781:1057]
    bank=carmine[rows]
    mid=gaussian_filter(bank,3.4)
    far=gaussian_filter(bank,8.)
    fine=detail.standard_normal(mid.shape,dtype=np.float32)
    fleck=gaussian_filter(fine,(1.5,.84))*3.4
    fleck+=gaussian_filter(fine,(4.9,3.3))*10.2
    strand=np.clip(.77+.183*fleck+.19*lace[rows]+.052*fine,.22,1.12)
    trace=smooth(.34,2.18,np.abs(x[rows]-spine(z[rows]))+.315*fleck)
    carmine[rows]=(bank*.57+mid*.31+far*.385)*trace*strand
    moss[rows]*=.61+.392*trace
    moss*=np.clip(.982+lace*.425,.335,1.174)
    canopy=np.dstack((occlusion,moss,carmine,height/166.))
    colors=np.rint(np.clip(canopy,0.,1.)*255.).astype(np.uint8)
    Image.fromarray(colors).save(target/'Understory.png',compress_level=7)
    (target/'Understory.xml').write_text(
        '<texture>\n    <srgb enable="false"/>\n    <mipmap enable="true"/>\n'
        '    <filter mode="trilinear"/>\n    <address coord="u" mode="clamp"/>\n'
        '    <address coord="v" mode="clamp"/>\n</texture>\n',encoding='utf8')
    print('Understory',colors.shape,'red belt',np.count_nonzero(carmine>.4),'trees and slopes',np.count_nonzero(occlusion>.22))

if __name__=='__main__':
    import sys
    if '--cover-only' not in sys.argv:
        aquatic()
        coast()
        littoral()
        tidegrass()
        cuticle()
        panicle()
    understory()
