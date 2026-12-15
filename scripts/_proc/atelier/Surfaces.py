"""Derive three UrhoX texture sets from the original 4096-square atlas.

Map pixel centres to the actual triangle, not just a bounding box on a UV
island. This keeps blue-green embroidery out of the emissive mask and lets a
pale porcelain highlight differ from a pale cheek. Normal.rg is tangent XY,
Normal.b is inverse hair coverage, Normal.a masks the ear piece. ORM.a holds
glaze on the armour and luminous inlay on the ear piece. On hair, ORM.r
stores fibre value instead of cavity AO.
This keeps unit 3 free for the skinning palette.
"""
from io import BytesIO
import json
import numpy as np
from numba import njit
from PIL import Image,ImageDraw
from scipy.ndimage import distance_transform_edt,gaussian_filter
from Scan import Scan, folder, textures, surfaces, ease, project

@njit
def atlas(uv,faces,n):
    triangle=np.full((n,n),-1,np.int32)
    weights=np.empty((n,n,2),np.float32)
    for i in range(len(faces)):
        a,b,c=faces[i]
        ax,ay=uv[a]*n
        bx,by=uv[b]*n
        cx,cy=uv[c]*n
        dx=bx-ax; dy=by-ay; ex=cx-ax; ey=cy-ay
        det=dx*ey-dy*ex
        if abs(det)<1.e-8: continue
        for y in range(max(0,int(min(ay,by,cy))),min(n,int(max(ay,by,cy))+1)):
            for x in range(max(0,int(min(ax,bx,cx))),min(n,int(max(ax,bx,cx))+1)):
                u=((x+.5-ax)*ey-(y+.5-ay)*ex)/det
                v=((y+.5-ay)*dx-(x+.5-ax)*dy)/det
                if u>=0 and v>=0 and u+v<=1:
                    triangle[y,x]=i
                    weights[y,x,0]=u
                    weights[y,x,1]=v
    return triangle,weights

def region(p,rgb):
    x,y,z=p.T
    X=np.abs(x)
    r,g,b=rgb.T
    temple=(x>.061)&(x<.102)&(z>.004)&(y>1.478)&(y<1.539)
    signal=temple*ease(52,147,g)*ease(.051,.208,(b+g-2*r)/510)
    strand=(X>.045)&(X<.116)&(y>1.155)&(y<1.437)&(z>.022)
    head=(y>1.401)|((y>1.285)&(z<-.075)&(X<.054))
    whorl=(y>1.584)|((y>1.415)&((z<.003)|(X>.057)))
    hair=(head|strand)&(np.maximum(r,g)<102)&(g<=r*1.18+6)
    hair|=whorl&(g<r+13)&(r<138)&(r-g<26)
    # A Tripo face is painted. Keep eyelid, lip, brow and the soft shadows
    # along the nose on the skin response, including the darkest texels.
    face=(y>1.404)&(y<1.586)&(z>.045)&(X<.061)
    face&=~(((X>.051)|(y>1.56)|(y<1.439))&(r<100)&(r-g<24))
    skin=face|((y>1.398)&(y<1.59)&(r>1.085*g)&(g>.972*b)&(r>94)&(r-g>26)&(z>.005))
    skin|=(X>.38)&(y<.966)&(r>138)&(r>g*1.095)&(b>.50*g)&(g>87)
    hair&=~skin
    focus=signal>.10
    skin&=~focus
    dx=(X-.03315)/.0161
    dy=(y-1.518-(X-.03315)*.149)/.00565
    eyes=face*ease(1.45,.56,dx*dx+dy*dy)
    # Ceramic pauldrons, bracers and kneepads. Restrict the neutral-value
    # search to their anatomical envelopes. Leave the straps as hide.
    plate=((X>.13)&(y>1.195)&(y<1.411))|((X>.271)&(y>.904)&(y<1.167))|((X<.157)&(y>.41)&(y<.555)&(z>.02))
    glaze=plate*ease(87,153,g)*ease(.249,.116,np.abs(r-b)/np.maximum(40.,r))*ease(-16,0,r-g)
    porcelain=glaze>.38
    brass=((strand&(y>1.195)&(y<1.259))|((X>.28)&(y>1.)&(y<1.14))|((X>.113)&(y>.845)&(y<1.025))|(y>1.60))
    brass&=(r>1.17*g)&(g>1.186*b)&(g>69)&(r>126)&(~skin)&(~porcelain)
    hide=(y<.214)|((y>.965)&(y<1.114)&(X<.159)&(z>-.073)&(r>g))|((y>.84)&(y<1.022)&(X>.12)&(X<.194)&(z>-.022)&(r>g))
    hide|=((y>.875)&(y<1.162)&(X>.244)&(r>g))|((y>.42)&(y<.565)&(z>-.052)&(r>b*1.18))
    hide|=(y>1.16)&(y<1.28)&(X>.166)&(z>-.05)&(r>g)
    hide&=(z>-.08)&~(skin|porcelain|hair)
    slot=np.select([focus,skin,hair,porcelain,hide|brass],[5,0,1,3,4],default=2)
    rough=np.take(np.array([.532,.436,.835,.328,.627,.289],'f4'),slot)
    rough[brass]=.377
    # The subdued paired fronds at the pointed tip are in the original
    # dye. Use their green:red balance to find the aged metallic thread.
    border=(z<-.127)&(y<.623)&(X<.151)&(r>1.12*g)&(g>b)
    gilt=border*ease(39.,71.,g)*ease(-7.,23.,g*2.-r)*ease(6.,24.,g-b)
    rough-=.226*gilt
    spec=np.stack((signal,skin,hair,eyes),axis=1)
    return slot,rough,np.where(brass,.773,np.where(focus,.216,np.where(porcelain,.058,.006+.295*gilt))),glaze,spec

def save(name,pixels):
    path=textures/(name+'.png')
    data=BytesIO()
    Image.fromarray(np.round(255.*np.clip(pixels,0,1)).astype(np.uint8)).save(
        data,format='PNG',compress_level=5)
    path.write_bytes(data.getvalue())
    assert path.read_bytes()==data.getvalue()
    print('VH/PLATE',path.name,path.stat().st_size,flush=True)

@njit
def comb(rows,cols,angle,noise):
    # Integrate both ways along a line field. Reorient at each step so the
    # half-angle discontinuity never doubles back on itself at a parting.
    result=np.zeros_like(noise)
    for i in range(len(rows)):
        y,x=rows[i],cols[i]
        value=noise[y,x]
        for side in (-1,1):
            u,v=float(x),float(y)
            dx,dy=side*np.cos(angle[y,x]),side*np.sin(angle[y,x])
            for j in range(1,24):
                u+=dx
                v+=dy
                if u<0 or v<0 or u>=noise.shape[1]-1 or v>=noise.shape[0]-1: break
                a,b=int(u),int(v)
                fu,fv=u-a,v-b
                sample=(1-fv)*((1-fu)*noise[b,a]+fu*noise[b,a+1])+fv*((1-fu)*noise[b+1,a]+fu*noise[b+1,a+1])
                value+=sample*(1-j/24.)
                t=angle[round(v),round(u)]
                ex,ey=np.cos(t),np.sin(t)
                if dx*ex+dy*ey<0: ex,ey=-ex,-ey
                dx,dy=ex,ey
        result[y,x]=value
    return result

def flow(g):
    # Project the sweep towards the knot (or gravity on the hanging locks)
    # onto each triangle. Signed UV area cancels in the doubled-angle field.
    a,b,c=g.pos[g.tri].transpose(1,0,2)
    u,v,w=g.uv[g.tri].transpose(1,0,2)
    centre=(a+b+c)/3.
    direction=np.array([-.002,1.62,-.063],dtype='f4')-centre
    x,y,z=centre.T
    direction[(y<1.46)|((y<1.564)&(z>.097)&(np.abs(x)>.032))]=[0,-1,0]
    cross=np.cross(np.cross(b-a,c-a),direction)
    duv=(v-u)*((c-a)*cross).sum(1,keepdims=True)-(w-u)*((b-a)*cross).sum(1,keepdims=True)
    return 2.*np.arctan2(duv[:,1],duv[:,0])

def groom(luma,locks,fringe,sweep,normal,orm):
    # The short locks beside the eyes picked up skin colour in the scan.
    # Suppress that baked light, not the skin or the brass tie on either side.
    painted=np.where(fringe,np.clip(luma,.099,.156),luma)
    gy,gx=np.gradient(gaussian_filter(painted,1.18))
    support=gaussian_filter(locks.astype('f4'),1.4)
    weight=ease(.61,.99,support)/(.001+gx*gx+gy*gy)
    # In flat paint the image tensor has no preferred orientation. Follow the
    # 3D guides there, rather than combing horizontally across the face.
    bias=locks*(.048+.29*fringe).astype('f4')
    sine=gaussian_filter(-2*gx*gy*weight+np.sin(sweep)*bias,3.6)
    cosine=gaussian_filter((gy*gy-gx*gx)*weight+np.cos(sweep)*bias,3.6)
    angle=.5*np.arctan2(sine,cosine)
    del sine,cosine,weight,gx,gy,bias
    noise=np.random.default_rng(735).standard_normal(luma.shape,dtype=np.float32)
    lines=comb(*np.where(support>.01),angle,noise)
    strand=lines/lines[locks].std()
    bundle=gaussian_filter(strand,1.81)
    crest=np.clip(.86*strand+.49*bundle,-2.1,2.45)
    dy,dx=np.gradient(crest)
    tone=np.clip(painted,.038,.35)
    value=.354+1.25*(tone-.129)+.108*crest
    # V runs down the image. Convert cross-fibre slopes back to tangent space.
    normal[locks,0]=np.clip(.5-.078*dx[locks],.28,.72)
    normal[locks,1]=np.clip(.5+.078*dy[locks],.28,.72)
    normal[:,:,2]=1.-gaussian_filter(locks.astype('f4'),.53)
    orm[locks,0]=np.clip(value[locks],.046,.961)
    orm[locks,1]=np.clip(.553-.052*crest[locks]-.13*(tone[locks]-.17),.407,.675)

def tidepin(p):
    # Local millimetres along the shell, independent of cuts in the UV atlas.
    along,up=((p*1000.-[81.37,1508.7,47.32]) @ np.array([
        [.239,-.164],[.412,.910],[-.880,.381]])).T
    u=along+4.
    v=up-.55-.035*along
    rim=np.hypot(u/27.,v/6.85)
    pearl=np.hypot(u-12.,v)
    wake=v-2.6*np.sin((u+25.)*.157)
    fillet=ease(.21,.064,np.abs(rim-.91))
    bezel=ease(1.46,.53,np.abs(pearl-4.97))
    wave=ease(1.31,.31,np.abs(wake))*ease(8.,3.,u)*ease(-24.,-17.,u)
    gold=np.maximum(fillet,bezel)
    light=ease(4.,1.13,pearl)+.71*wave+.49*ease(1.48,.32,np.hypot(u+16.,v+1.3))
    return .353-.067*gold-.158*light,.117+.805*gold,light

def mantaray():
    # The flat pattern is in millimetres, +Y down from the collar. Project it
    # once across both faces and all UV islands before raising the stitches.
    cloth=Image.new('RGB',(2560,3360))
    pen=ImageDraw.Draw(cloth)
    gold,sea,copper=(245,0,0),(0,240,0),(139,0,0)
    def box(x,y,r):return (4*(320+x-r),4*(y-r),4*(320+x+r),4*(y+r))
    def moon(x,y,r,c):pen.ellipse(box(x,y,r),c)
    def stroke(points,c,w=0):
        xy=[(round(4*(320+x)),round(4*y)) for x,y in points]
        if w:pen.line(xy,c,width=round(w*4),joint='curve')
        else:pen.polygon(xy,c)
    def curve(*points):
        t=np.linspace(0,1,64)[:,None]
        a,b,c,d=np.array(points)
        return list(a*(1-t)**3+3*b*t*(1-t)**2+3*c*t*t*(1-t)+d*t**3)
    # Two unequal moons and a broken ring, visible over the open wings.
    for radius,width,arc,thread in [(111,3,61,gold),(102,1.6,49,copper),(79,5,65,gold)]:
        pen.arc(box(0,354,radius),270-arc,270+arc,thread,width=round(4*width))
    moon(-8,311,26,gold);moon(1,302,22,(0,0,0));moon(28,309,9,gold)
    for i in range(-10,11):
        a=i*np.pi/31
        moon(92*np.sin(a),354-92*np.cos(a),2.9 if i%5==0 else 1.6,gold)
    for s in (-1,1):
        def half(seq,col=gold,w=0):stroke([(s*x,y) for x,y in seq],col,w)
        # Curves fan out like the gills of a ray. The trailing fins curl
        # back towards the swell, leaving a sliver of red between each pair.
        wing=curve((0,359),(49,319),(97,375),(182,279))
        half(wing+curve((182,279),(141,387),(51,361),(0,454)),sea)
        half(wing+curve((182,279),(118,384),(40,335),(0,380)))
        for i in range(3):
            y=386+19*i
            x=155-23*i
            half(curve((9,y),(53,y-42),(108-18*i,y-17),(x,333+30*i))+
                 curve((x,333+30*i),(120-18*i,y-6),(42,y-31),(7,y+11)),gold if i<2 else copper)
        half(curve((3,455),(48,382),(108,434),(165,360)),gold,3.4)
        half(curve((165,360),(126,442),(90,404),(76,460)),copper,2.7)
        half(curve((14,465),(25,433),(87,407),(56,477))+
             curve((56,477),(62,449),(53,441),(14,465)),gold)
        half(curve((9,479),(58,450),(39,522),(117,461)),copper,3.2)
        for i in range(4):moon(s*(99+13*i),452-8*i-i*i*1.9,4.3-.66*i,gold)
    stroke([(0,362),(12,389),(0,555),(-12,389)],gold)
    stroke([(0,382),(5,397),(0,444),(-5,397)],sea)
    for y,r in [(218,9),(569,6),(589,3),(605,2)]:moon(0,y,r,gold)
    motif=cloth.resize((2200,2888),Image.Resampling.LANCZOS)
    cloth.paste((0,0,0),(0,0,2560,3360))
    cloth.paste(motif,(180,84))
    # Each binding forks from a little eye below the shoulder seam, then
    # tapers into the two worn fronds already in the dye at the hem.
    for s in (-1,1):
        for inset,w,col in [(0,4,copper),(9,2.4,gold),(17,6,sea)]:
            edge=curve((282-inset,608),(252-inset,493),(192-inset,252),(163-inset,111))
            fork=curve(edge[-1],(159-inset,92),(140-inset*.4,97),(143,75))
            stroke([(s*x,y) for x,y in [(87,737-inset)]+edge+fork],col,w)
            stroke([(s*x,y) for x,y in [(88,737-inset-w*.56),(51,761-inset),(89,737-inset+w*.56)]],col)
        stroke([(s*x,y) for x,y in [(134,72),(140,53),(152,70),(144,86)]],gold)
        moon(s*143,70,5.5,sea)
        moon(s*139,46,2.8,gold)
        stroke([(s*x,y) for x,y in curve((143,82),(126,107),(153,121),(144,150))],copper,2.)
        for j in range(3):moon(s*(142-3*j),157+j*8,2.6-.62*j,gold)
    return np.asarray(cloth.resize((1280,1680),Image.Resampling.LANCZOS))[:,:,:2]/np.float32(255.)

def build():
    folder.mkdir(exist_ok=True,parents=True)
    textures.mkdir(exist_ok=True,parents=True)
    g=Scan()
    # Preserve the decoded scan colours; the RGB JPEG only gets level zero on Vulkan.
    Image.fromarray(g.rgb).convert('RGBA').save(textures/'BaseColor.png')
    n=g.rgb.shape[0]
    print('VH/PLATE Source JPEG',len(g.jpeg),flush=True)
    indices,w=atlas(g.uv,g.tri,n)
    covered=indices>=0
    # World-space creases give a restrained cavity term. Do not bake cast
    # shadows from the pose into a moving sleeve, lock of hair or mantle.
    lap=g.neighbours()
    curv=np.sum((lap@g.p-g.p)*g.normal[g.orig],axis=1)
    cavity=lap@np.clip(curv/.005,0,1)
    by_vert=np.column_stack((g.pos,cavity[g.mapping])).astype('f4')
    spec=np.zeros((n,n,4),'f4')
    orm=np.zeros_like(spec)
    label=np.zeros((n,n),'u1')
    x,y,z=g.p.T
    # Stop just before the two temple locks join the scalp in the welded scan.
    # The skin and the loose ends share colours, but not surface connectivity.
    temples=(np.abs(x)>.026)&(np.abs(x)<.083)&(z>.04)&(y>1.47)&(y<1.574)
    tips=g.island(temples,[-.057,1.512,.13])|g.island(temples,[.057,1.512,.13])
    assert np.all(z[tips]>.10) and np.min(y[tips])<1.49, 'Temple locks must be separate from the cheeks'
    # Include the narrow triangles joining the tip islands to the part. A
    # majority vote misses the inner edge where the scan picked up skin tone.
    lock_faces=tips[g.faces].any(axis=1)
    fringe=np.zeros_like(covered)
    locks=np.zeros_like(covered)
    g.anatomy()
    mantle=g.cape[g.faces].all(axis=1)
    silk=mantaray()
    embroidery=np.zeros_like(covered,dtype='f4')
    votes=np.zeros((len(g.tri),len(surfaces)),np.int64)
    for j in range(0,n,192):
        s=slice(j,j+192)
        mask=covered[s]
        ids=indices[s][mask]
        uv=w[s][mask]
        corners=g.tri[ids]
        wt=np.column_stack((1.-uv.sum(1),uv))
        xyz=np.einsum('ijk,ij->ik',by_vert[corners],wt)
        paint=g.rgb[s][mask].astype('f4')
        slots,rough,metal,coat,signal=region(xyz[:,:3],paint)
        inlay=slots==5
        rough[inlay],metal[inlay],coat[inlay]=tidepin(xyz[inlay,:3])
        cape=mantle[ids]
        u,v=np.rint((xyz[cape,:2]-[-.32,1.257])*[2000,-2000]).astype(int).T
        gold,sea=silk[v,u].T
        nap=.91+.063*np.sin(u*.82+v*1.92)+.074*np.cos(u*.051-v*.028)
        gold*=nap
        stitch=np.maximum(gold,sea)
        metal[cape]=np.maximum(metal[cape],.487*gold)
        coat[cape]=sea
        rough[cape]-=.354*gold+.149*sea
        row,col=np.nonzero(mask)
        embroidery[s][row[cape],col[cape]]=stitch
        label[s][mask]=slots
        fringe[s][mask]=lock_faces[ids]
        x,y,z=xyz[:,:3].T
        # Follow the slope of the temple, clear of the brows and the paint
        # beneath the jaw. The colour classifier supplies the hairline itself.
        scalp=(y>1.405)&((y+np.abs(x)*.67>1.58)|(np.abs(x)>.059)|(z<.033))
        # The plaits turn back over both shoulders before dropping down the chest.
        tails=(y>1.153)&(y<1.445)&(np.abs(x)<.121)&((z<-.072)|((np.abs(x)>.045)&(z>.022)))
        # The bend passes behind the front plane of the plait. Separate the
        # grey studio reflection there from the red collar beneath the lock.
        bend=(np.abs(x)>.071)&(np.abs(x)<.104)&(y>1.392)&(y<1.433)&(z>-.014)&(z<.044)
        red,green,blue=paint.T
        bend&=(red<139)&(red-green<17)&(green-blue<11)&(green-red<9)
        # The inner edge below the ear falls inside the face envelope. Only
        # neutral, near-black texels belong to the lock, not the jaw shadow.
        inner=(np.abs(x)>.045)&(np.abs(x)<.065)&(y>1.434)&(y<1.495)&(z>.021)&(z<.061)
        inner&=(paint.max(1)<41)&(red-green<14)
        locks[s][mask]=((slots==1)&(scalp|tails))|bend|inner
        orm[s][mask]=np.column_stack((1.-.133*xyz[:,3],rough,metal,coat))
        spec[s][mask]=signal
        votes+=np.bincount(ids*len(surfaces)+slots,minlength=votes.size).reshape(votes.shape)
    tri_slots=np.argmax(votes,axis=1)
    missing=votes.sum(axis=1)==0
    tri_slots[missing]=region(g.pos[g.tri[missing]].mean(1),g.color[g.faces[missing]].mean(1))[0]
    np.save(folder/'regions.npy',tri_slots)
    sweep=flow(g)[indices]
    del w, indices
    # Fill gutters with the nearest valid surface *before* differentiating,
    # then dilate the finished normals once more to avoid mip edge flashes.
    holes=np.where(~covered)
    near=distance_transform_edt(~covered,return_distances=False,return_indices=True)
    border=tuple(near[:,holes[0],holes[1]])
    del near
    def pad(buf):
        buf[holes]=buf[border]
        return buf
    rgb=g.rgb.astype('f4')
    luma=pad((rgb[:,:,0]*.27+rgb[:,:,1]*.607+rgb[:,:,2]*.123)/255.)
    pad(label)
    del rgb
    fine=gaussian_filter(luma,.67)
    mid=gaussian_filter(fine,1.92)
    broad=gaussian_filter(mid,5.25)
    fibre=fine-mid
    relief=(mid-broad)*.476+fibre
    variation=np.clip(relief*2.5,-.05,.05)
    orm[:,:,1]-=np.where(label==0,variation*.638,variation)
    orm[:,:,1]-=spec[:,:,3]*.263
    orm[:,:,0]*=1.+np.clip((fine-broad)*.286,-.112,0.)
    orm[:,:,0]=np.maximum(orm[:,:,0],.969*spec[:,:,1])
    for i in range(4):
        orm[:,:,i]=gaussian_filter(pad(orm[:,:,i]),.74)
        spec[:,:,i]=gaussian_filter(pad(spec[:,:,i]),.595)
    del mid,broad,fine
    # Detail stays in tangent space, including stitches, small leather
    # pores, and the sunken edge of a gold band. Sparse, smooth skin relief
    # avoids embossed brows, makeup and a dark line across the iris.
    normal=np.zeros((n,n,3),'f4')
    yarn=np.arange(n,dtype='f4')
    twill=(np.sin(1.313*yarn)[:,None]*np.cos(1.442*yarn)[None,:])
    relief+=twill*np.take(np.array([.00036,.00065,.0106,.000073,.003,.0001],'f4'),label)
    relief+=gaussian_filter(pad(embroidery),.79)*(.142+.043*twill)
    del embroidery
    inlay=label==5
    relief[inlay]=orm[inlay,2]*.42+orm[inlay,3]*.53
    gain=np.take(np.array([.177,1.136,1.627,.482,1.31,1.82],'f4'),label)
    gy,gx=np.gradient(relief)
    normal[:,:,0]=-gain*np.clip(gx,-.186,.186)
    normal[:,:,1]=gain*np.clip(gy,-.186,.186)
    normal[:,:,2]=1.
    normal/=np.linalg.norm(normal,axis=2)[:,:,None]
    normal=normal*.5+.5
    del gain,gx,gy,relief,twill,variation,fibre
    groom(luma,pad(locks|fringe),pad(fringe),pad(sweep),normal,orm)
    normal=pad(normal)
    stat={}
    for i,name in enumerate(surfaces):
        use=covered&(label==i)
        stat[name]=dict(pixels=int(use.sum()),triangles=int((tri_slots==i).sum()),
                        roughness_p05_p50_p95=np.round(np.percentile(orm[:,:,1][use],[5,50,95]),4).tolist(),
                        metallic_median=round(float(np.median(orm[:,:,2][use])),4))
    print(json.dumps(stat,indent=1),flush=True)
    (folder/'surface-summary.json').write_text(json.dumps(stat,indent=2)+'\n','utf8')
    save('Normal',np.dstack((normal,pad(spec[:,:,0]))))
    save('ORM',pad(orm))
    u,v=(g.uv*n).astype(int).clip(0,n-1).T
    np.save(folder/'response.npy',spec[v,u,1:3])

if __name__=='__main__':build()
